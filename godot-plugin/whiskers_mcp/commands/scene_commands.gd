@tool
extends RefCounted
class_name WhiskersSceneCommands

# Phase 2 scene reads: current scene tree + list of all scene files.

const SELF_SCRIPT := preload("res://addons/whiskers_mcp/commands/scene_commands.gd")


static func register_all(router) -> void:
	router.register("get_scene_tree", Callable(SELF_SCRIPT, "cmd_get_scene_tree"))
	router.register("list_scenes", Callable(SELF_SCRIPT, "cmd_list_scenes"))


static func cmd_get_scene_tree(_params: Dictionary) -> Dictionary:
	var root: Node = EditorInterface.get_edited_scene_root()
	if root == null:
		return {"result": {"scene_path": "", "tree": null, "note": "No scene currently open in editor."}}
	return {
		"result": {
			"scene_path": root.scene_file_path,
			"tree": _node_to_dict(root),
		}
	}


static func cmd_list_scenes(_params: Dictionary) -> Dictionary:
	var scenes: Array = _collect_files("res://", ".tscn")
	return {"result": {"scenes": scenes, "count": scenes.size()}}


static func _node_to_dict(node: Node) -> Dictionary:
	var children: Array = []
	for c in node.get_children():
		children.append(_node_to_dict(c))
	var d: Dictionary = {
		"name": node.name,
		"type": node.get_class(),
		"children": children,
	}
	if node is Node2D:
		var n2: Node2D = node
		d["position"] = "Vector2(%s, %s)" % [n2.position.x, n2.position.y]
	elif node is Node3D:
		var n3: Node3D = node
		d["position"] = "Vector3(%s, %s, %s)" % [n3.position.x, n3.position.y, n3.position.z]
	return d


static func _collect_files(dir_path: String, extension: String) -> Array:
	var out: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	dir.list_dir_begin()
	while true:
		var n := dir.get_next()
		if n == "":
			break
		if n.begins_with("."):
			continue
		var full := dir_path.path_join(n)
		if dir.current_is_dir():
			out.append_array(_collect_files(full, extension))
		elif n.ends_with(extension):
			out.append(full)
	dir.list_dir_end()
	return out
