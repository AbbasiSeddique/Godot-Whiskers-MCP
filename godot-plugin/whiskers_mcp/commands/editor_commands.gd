@tool
extends RefCounted
class_name WhiskersEditorCommands

# Phase 2 editor-level reads: project info + editor errors.

const SELF_SCRIPT := preload("res://addons/whiskers_mcp/commands/editor_commands.gd")


static func register_all(router) -> void:
	router.register("get_project_info", Callable(SELF_SCRIPT, "cmd_get_project_info"))
	router.register("get_editor_errors", Callable(SELF_SCRIPT, "cmd_get_editor_errors"))


static func cmd_get_project_info(_params: Dictionary) -> Dictionary:
	var project_name: String = ProjectSettings.get_setting("application/config/name", "")
	var engine_version: Dictionary = Engine.get_version_info()
	var version_str: String = "%d.%d.%d-%s" % [
		engine_version.get("major", 0),
		engine_version.get("minor", 0),
		engine_version.get("patch", 0),
		engine_version.get("status", "stable"),
	]
	var open_scene_path: String = ""
	var edited_root: Node = EditorInterface.get_edited_scene_root()
	if edited_root != null and edited_root.scene_file_path != "":
		open_scene_path = edited_root.scene_file_path
	return {
		"result": {
			"project_name": project_name,
			"godot_version": version_str,
			"platform": OS.get_name(),
			"open_scene": open_scene_path,
			"project_path": ProjectSettings.globalize_path("res://"),
		}
	}


static func cmd_get_editor_errors(_params: Dictionary) -> Dictionary:
	# Godot 4 does not expose the editor error log directly. We walk all .gd
	# scripts under res:// and report ones that fail to load (catches parse errors).
	var errors: Array = []
	var scripts: Array = _collect_scripts("res://")
	for path in scripts:
		var res := ResourceLoader.load(path, "Script", ResourceLoader.CACHE_MODE_REUSE)
		if res == null:
			errors.append({"path": path, "message": "Failed to load script"})
	return {"result": {"errors": errors, "scripts_checked": scripts.size()}}


static func _collect_scripts(dir_path: String) -> Array:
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
			out.append_array(_collect_scripts(full))
		elif n.ends_with(".gd"):
			out.append(full)
	dir.list_dir_end()
	return out
