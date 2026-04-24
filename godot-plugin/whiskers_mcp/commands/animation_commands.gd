@tool
extends RefCounted
class_name WhiskersAnimationCommands

# Phase 7 animation tools: create_animation with tracks in a single call.
# AnimationPlayer itself is added via add_nodes (it's a regular node).

const SELF_SCRIPT := preload("res://addons/whiskers_mcp/commands/animation_commands.gd")


static func register_all(router) -> void:
	router.register("create_animation", Callable(SELF_SCRIPT, "cmd_create_animation"))


static func cmd_create_animation(params: Dictionary) -> Dictionary:
	var root: Node = EditorInterface.get_edited_scene_root()
	if root == null:
		return _err(-32603, "No scene open")

	var player_path: String = params.get("player_path", "")
	if player_path == "":
		return _err(-32602, "'player_path' required")
	var player_node: Node = root.get_node_or_null(NodePath(player_path))
	if player_node == null or not (player_node is AnimationPlayer):
		return _err(-32602, "AnimationPlayer not found at: %s" % player_path)
	var player: AnimationPlayer = player_node

	var anim_name: String = params.get("name", "")
	if anim_name == "":
		return _err(-32602, "'name' required")

	var length: float = float(params.get("length", 1.0))
	var loop: bool = _to_bool(params.get("loop", false))

	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE

	var tracks_raw: Variant = params.get("tracks", [])
	if typeof(tracks_raw) == TYPE_STRING:
		tracks_raw = JSON.parse_string(tracks_raw)
	if typeof(tracks_raw) != TYPE_ARRAY:
		return _err(-32602, "'tracks' must be an array (or JSON-array string)")
	var tracks: Array = tracks_raw

	var applied: Array = []
	var errors: Array = []
	for t in tracks:
		if typeof(t) != TYPE_DICTIONARY:
			errors.append("track not a dict")
			continue
		var r := _add_track(anim, t)
		if r.has("error"):
			errors.append(r["error"])
		else:
			applied.append(r["summary"])

	# Ensure player has default library and (re)add the animation.
	var lib: AnimationLibrary = null
	if player.has_animation_library(""):
		lib = player.get_animation_library("")
	else:
		lib = AnimationLibrary.new()
		player.add_animation_library("", lib)
	if lib.has_animation(anim_name):
		lib.remove_animation(anim_name)
	lib.add_animation(anim_name, anim)

	# Optional: make this animation autoplay on scene load (useful for scene
	# timelines and for Movie Writer export to pick up the clip automatically).
	if _to_bool(params.get("autoplay", false)):
		player.autoplay = anim_name

	# Auto-save.
	if root.scene_file_path != "":
		var packed := PackedScene.new()
		if packed.pack(root) == OK:
			ResourceSaver.save(packed, root.scene_file_path)

	return {"result": {"animation": anim_name, "length": length, "loop": loop, "tracks": applied, "errors": errors}}


# --- internals --------------------------------------------------------------


static func _add_track(anim: Animation, spec: Dictionary) -> Dictionary:
	var t_type: String = spec.get("type", "value")
	var path_str: String = spec.get("path", "")
	if path_str == "":
		return {"error": "track missing 'path'"}
	var keys: Array = spec.get("keys", [])
	if typeof(keys) != TYPE_ARRAY:
		return {"error": "track 'keys' must be an array"}

	var track_idx: int = -1
	match t_type:
		"value":
			track_idx = anim.add_track(Animation.TYPE_VALUE)
		"method":
			track_idx = anim.add_track(Animation.TYPE_METHOD)
		_:
			return {"error": "unknown track type: %s" % t_type}

	anim.track_set_path(track_idx, NodePath(path_str))

	# Interpolation (value tracks only)
	if t_type == "value":
		var interp: String = spec.get("interpolation", "linear")
		match interp:
			"nearest":
				anim.track_set_interpolation_type(track_idx, Animation.INTERPOLATION_NEAREST)
			"cubic":
				anim.track_set_interpolation_type(track_idx, Animation.INTERPOLATION_CUBIC)
			_:
				anim.track_set_interpolation_type(track_idx, Animation.INTERPOLATION_LINEAR)

	for k in keys:
		if typeof(k) != TYPE_DICTIONARY:
			continue
		var time: float = float(k.get("time", 0.0))
		if t_type == "value":
			var val = _parse_value(k.get("value", 0))
			anim.track_insert_key(track_idx, time, val)
		else:  # method
			var method_name: String = k.get("method", "")
			var args: Array = k.get("args", [])
			var parsed_args: Array = []
			for a in args:
				parsed_args.append(_parse_value(a))
			anim.track_insert_key(track_idx, time, {
				"method": method_name,
				"args": parsed_args,
			})

	return {"summary": {"type": t_type, "path": path_str, "keys": keys.size()}}


static func _parse_value(raw):
	if typeof(raw) == TYPE_STRING:
		var s: String = raw
		var parsed: Variant = str_to_var(s)
		if parsed != null:
			return parsed
		if s.begins_with("#"):
			return Color.html(s)
		return s
	return raw


static func _err(code: int, msg: String) -> Dictionary:
	return {"error": {"code": code, "message": msg}}


static func _to_bool(v) -> bool:
	match typeof(v):
		TYPE_BOOL:
			return v
		TYPE_INT:
			return int(v) != 0
		TYPE_FLOAT:
			return float(v) != 0.0
		TYPE_STRING:
			var s: String = String(v).to_lower()
			return s == "true" or s == "1" or s == "yes"
	return false
