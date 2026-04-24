@tool
extends RefCounted
class_name WhiskersNodeCommands

# Phase 3 + Phase 5 scene-writing: create_scene, save_scene, open_scene,
# add_nodes (recursive with mesh/material/environment handling).

const SELF_SCRIPT := preload("res://addons/whiskers_mcp/commands/node_commands.gd")


static func register_all(router) -> void:
	router.register("create_scene", Callable(SELF_SCRIPT, "cmd_create_scene"))
	router.register("save_scene", Callable(SELF_SCRIPT, "cmd_save_scene"))
	router.register("open_scene", Callable(SELF_SCRIPT, "cmd_open_scene"))
	router.register("add_nodes", Callable(SELF_SCRIPT, "cmd_add_nodes"))


# --- public commands --------------------------------------------------------


static func cmd_create_scene(params: Dictionary) -> Dictionary:
	var path: String = params.get("path", "")
	var root_type: String = params.get("root_type", "Node")
	var root_name: String = params.get("root_name", "Root")
	if path == "" or not path.begins_with("res://"):
		return _err(-32602, "path must start with res://")
	if not path.ends_with(".tscn"):
		return _err(-32602, "path must end with .tscn")

	_ensure_dir(path.get_base_dir())

	var root: Node = ClassDB.instantiate(root_type)
	if root == null:
		return _err(-32602, "Unknown root_type: %s" % root_type)
	root.name = root_name

	var packed := PackedScene.new()
	var pack_err := packed.pack(root)
	if pack_err != OK:
		root.free()
		return _err(-32603, "PackedScene.pack failed with error %d" % pack_err)
	var save_err := ResourceSaver.save(packed, path)
	root.free()
	if save_err != OK:
		return _err(-32603, "ResourceSaver.save failed with error %d" % save_err)

	_scan_fs()
	_open_scene(path)
	return {"result": {"path": path, "root_type": root_type, "root_name": root_name}}


static func cmd_save_scene(params: Dictionary) -> Dictionary:
	var root: Node = EditorInterface.get_edited_scene_root()
	if root == null:
		return _err(-32603, "No scene currently open")
	var explicit_path: String = params.get("path", "")
	var save_path: String = explicit_path if explicit_path != "" else root.scene_file_path
	if save_path == "":
		return _err(-32602, "Scene has no file path; pass 'path'")
	var packed := PackedScene.new()
	var pack_err := packed.pack(root)
	if pack_err != OK:
		return _err(-32603, "PackedScene.pack failed: %d" % pack_err)
	var save_err := ResourceSaver.save(packed, save_path)
	if save_err != OK:
		return _err(-32603, "ResourceSaver.save failed: %d" % save_err)
	_scan_fs()
	return {"result": {"path": save_path}}


static func cmd_open_scene(params: Dictionary) -> Dictionary:
	var path: String = params.get("path", "")
	if path == "" or not path.begins_with("res://"):
		return _err(-32602, "path must start with res://")
	if not FileAccess.file_exists(path):
		return _err(-32602, "Scene not found: %s" % path)
	_open_scene(path)
	return {"result": {"opened": path}}


static func cmd_add_nodes(params: Dictionary) -> Dictionary:
	var root: Node = EditorInterface.get_edited_scene_root()
	if root == null:
		return _err(-32603, "No scene currently open. Call create_scene first.")

	var parent_path: String = params.get("parent_path", ".")
	var parent: Node = _resolve_path(root, parent_path)
	if parent == null:
		return _err(-32602, "parent_path not found: %s" % parent_path)

	var nodes_raw: Variant = params.get("nodes", [])
	if typeof(nodes_raw) == TYPE_STRING:
		nodes_raw = JSON.parse_string(nodes_raw)
	if typeof(nodes_raw) != TYPE_ARRAY:
		return _err(-32602, "'nodes' must be an array (or JSON-array string)")
	var nodes_spec: Array = nodes_raw

	var created: Array = []
	var errors: Array = []
	for spec in nodes_spec:
		if typeof(spec) != TYPE_DICTIONARY:
			errors.append("node spec not a dict: %s" % str(spec))
			continue
		var r := _create_node_recursive(spec, parent, root)
		if r.has("error"):
			errors.append(r["error"])
		else:
			created.append(r["path"])

	# Auto-save on every add_nodes call so work isn't lost.
	if root.scene_file_path != "":
		var packed := PackedScene.new()
		if packed.pack(root) == OK:
			ResourceSaver.save(packed, root.scene_file_path)

	return {"result": {"created": created, "errors": errors}}


# --- internal helpers -------------------------------------------------------


static func _create_node_recursive(spec: Dictionary, parent: Node, scene_root: Node) -> Dictionary:
	var type_name: String = spec.get("type", "")
	var node_name: String = spec.get("name", type_name)
	if type_name == "":
		return {"error": "node spec missing 'type'"}

	var node: Node = ClassDB.instantiate(type_name)
	if node == null:
		return {"error": "unknown node type: %s" % type_name}
	node.name = node_name
	parent.add_child(node)
	node.owner = scene_root

	# Apply simple properties.
	var properties: Dictionary = spec.get("properties", {})
	for key in properties.keys():
		_apply_property(node, String(key), properties[key])

	# MeshInstance3D: attach mesh + optional material.
	if node is MeshInstance3D:
		var mesh_spec: Variant = spec.get("mesh", null)
		if mesh_spec != null:
			var mesh := _build_mesh(mesh_spec)
			if mesh != null:
				(node as MeshInstance3D).mesh = mesh
		var mat_spec: Variant = spec.get("material", null)
		if mat_spec != null:
			var mat := _build_material(mat_spec)
			if mat != null:
				(node as MeshInstance3D).set_surface_override_material(0, mat)

	# WorldEnvironment: attach environment resource.
	if node is WorldEnvironment:
		var env_spec: Variant = spec.get("environment", null)
		if env_spec != null:
			(node as WorldEnvironment).environment = _build_environment(env_spec)

	# Camera3D helpers
	if node is Camera3D:
		var look_at_val: Variant = spec.get("look_at", null)
		if look_at_val != null:
			var target_vec: Variant = _parse_value(look_at_val)
			if target_vec is Vector3:
				(node as Camera3D).look_at(target_vec, Vector3.UP)
		var current_val: Variant = spec.get("current", null)
		if current_val != null:
			(node as Camera3D).current = _to_bool(current_val)

	# Recurse into children.
	var children: Array = spec.get("children", [])
	for child_spec in children:
		if typeof(child_spec) == TYPE_DICTIONARY:
			var r := _create_node_recursive(child_spec, node, scene_root)
			# errors bubble up via top-level caller collecting them; ignore here

	return {"path": scene_root.get_path_to(node)}


static func _apply_property(node: Node, key: String, raw_value) -> void:
	var val = _parse_value(raw_value)
	# Support dotted subpaths like "rotation.y" or "scale.x".
	if "." in key:
		var first := key.get_slice(".", 0)
		var rest := key.substr(first.length() + 1)
		var parent_val = node.get(first)
		# Simple case: parent_val is Vector3 / Vector2 / Color — replace one component
		if parent_val is Vector3 and rest in ["x", "y", "z"]:
			var v: Vector3 = parent_val
			if rest == "x": v.x = float(val)
			elif rest == "y": v.y = float(val)
			elif rest == "z": v.z = float(val)
			node.set(first, v)
			return
		if parent_val is Vector2 and rest in ["x", "y"]:
			var v2: Vector2 = parent_val
			if rest == "x": v2.x = float(val)
			elif rest == "y": v2.y = float(val)
			node.set(first, v2)
			return
	node.set(key, val)


static func _parse_value(raw):
	if typeof(raw) == TYPE_STRING:
		var s: String = raw
		# Try Godot's variant parser first — handles Vector2/Vector3/Color/etc.
		var parsed: Variant = str_to_var(s)
		if parsed != null:
			return parsed
		# Color hex shorthand.
		if s.begins_with("#"):
			return Color.html(s)
		return s
	return raw


static func _build_mesh(spec) -> Mesh:
	if typeof(spec) != TYPE_DICTIONARY:
		return null
	var t: String = spec.get("type", "")
	var mesh: Mesh = null
	match t:
		"BoxMesh":
			var m := BoxMesh.new()
			mesh = m
		"SphereMesh":
			var m := SphereMesh.new()
			mesh = m
		"CapsuleMesh":
			var m := CapsuleMesh.new()
			mesh = m
		"CylinderMesh":
			var m := CylinderMesh.new()
			mesh = m
		"PlaneMesh":
			var m := PlaneMesh.new()
			mesh = m
		"PrismMesh":
			var m := PrismMesh.new()
			mesh = m
		"TorusMesh":
			var m := TorusMesh.new()
			mesh = m
		"QuadMesh":
			var m := QuadMesh.new()
			mesh = m
		_:
			return null
	var props: Dictionary = spec.get("properties", {})
	for k in props.keys():
		mesh.set(String(k), _parse_value(props[k]))
	# Optional inline material on the mesh itself.
	var mat_spec: Variant = spec.get("material", null)
	if mat_spec != null:
		var mat := _build_material(mat_spec)
		if mat != null and mesh is PrimitiveMesh:
			(mesh as PrimitiveMesh).material = mat
	return mesh


static func _build_material(spec) -> Material:
	if typeof(spec) != TYPE_DICTIONARY:
		return null
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.roughness = 0.8
	mat.metallic = 0.0
	for k in spec.keys():
		var key := String(k)
		var val = _parse_value(spec[k])
		match key:
			"albedo_color":
				mat.albedo_color = val
			"roughness":
				mat.roughness = float(val)
			"metallic":
				mat.metallic = float(val)
			"emission":
				mat.emission_enabled = true
				mat.emission = val
			"emission_energy":
				mat.emission_energy_multiplier = float(val)
			"unshaded":
				if _to_bool(val):
					mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			"transparent":
				if _to_bool(val):
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_:
				mat.set(key, val)
	return mat


static func _build_environment(spec) -> Environment:
	if typeof(spec) != TYPE_DICTIONARY:
		return null
	var env := Environment.new()

	var bg_mode: String = spec.get("background_mode", "BG_SKY")
	match bg_mode:
		"BG_SKY":
			env.background_mode = Environment.BG_SKY
		"BG_COLOR":
			env.background_mode = Environment.BG_COLOR
		"BG_CLEAR_COLOR":
			env.background_mode = Environment.BG_CLEAR_COLOR
		_:
			env.background_mode = Environment.BG_SKY

	var bg_color_raw: Variant = spec.get("background_color", null)
	if bg_color_raw != null:
		env.background_color = _parse_value(bg_color_raw)

	# Sky
	var sky_spec: Variant = spec.get("sky", null)
	if sky_spec != null and typeof(sky_spec) == TYPE_DICTIONARY:
		var sky := Sky.new()
		var sky_mat := ProceduralSkyMaterial.new()
		var top: Variant = sky_spec.get("top_color", null)
		var horizon: Variant = sky_spec.get("horizon_color", null)
		var ground: Variant = sky_spec.get("ground_color", null)
		if top != null:
			sky_mat.sky_top_color = _parse_value(top)
		if horizon != null:
			sky_mat.sky_horizon_color = _parse_value(horizon)
		if ground != null:
			sky_mat.ground_bottom_color = _parse_value(ground)
		sky.sky_material = sky_mat
		env.sky = sky

	# Ambient
	var ambient_source: Variant = spec.get("ambient_source", null)
	if ambient_source == "AMBIENT_SOURCE_SKY":
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	elif ambient_source == "AMBIENT_SOURCE_COLOR":
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var ambient_energy: Variant = spec.get("ambient_energy", null)
	if ambient_energy != null:
		env.ambient_light_energy = float(ambient_energy)
	var ambient_color: Variant = spec.get("ambient_color", null)
	if ambient_color != null:
		env.ambient_light_color = _parse_value(ambient_color)

	# Fog (useful for forest atmosphere)
	var fog_spec: Variant = spec.get("fog", null)
	if fog_spec != null and typeof(fog_spec) == TYPE_DICTIONARY:
		env.fog_enabled = true
		var fog_density: Variant = fog_spec.get("density", null)
		if fog_density != null:
			env.fog_density = float(fog_density)
		var fog_color: Variant = fog_spec.get("color", null)
		if fog_color != null:
			env.fog_light_color = _parse_value(fog_color)

	# Tonemap
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return env


static func _resolve_path(root: Node, path: String) -> Node:
	if path == "." or path == "" or path == "/root":
		return root
	if path.begins_with("/"):
		path = path.substr(1)
	# Treat paths as relative to the scene root.
	if path == root.name:
		return root
	return root.get_node_or_null(NodePath(path))


static func _open_scene(path: String) -> void:
	EditorInterface.open_scene_from_path(path)


static func _scan_fs() -> void:
	EditorInterface.get_resource_filesystem().scan()


static func _ensure_dir(dir_path: String) -> void:
	if dir_path == "" or dir_path == "res://":
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))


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
