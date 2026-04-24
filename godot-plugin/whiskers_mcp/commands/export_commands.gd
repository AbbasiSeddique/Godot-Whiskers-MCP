@tool
extends RefCounted
class_name WhiskersExportCommands

# Phase 9 export: render a scene to video via Godot Movie Writer mode.

const SELF_SCRIPT := preload("res://addons/whiskers_mcp/commands/export_commands.gd")


static func register_all(router) -> void:
	router.register("render_scene_to_mp4", Callable(SELF_SCRIPT, "cmd_render_scene_to_mp4"))
	router.register("open_renders_folder", Callable(SELF_SCRIPT, "cmd_open_renders_folder"))


static func cmd_render_scene_to_mp4(params: Dictionary) -> Dictionary:
	var scene_path: String = params.get("scene_path", "")
	if scene_path == "" or not scene_path.begins_with("res://"):
		return _err(-32602, "scene_path must start with res://")
	if not FileAccess.file_exists(scene_path):
		return _err(-32602, "Scene not found: %s" % scene_path)

	var output_rel: String = params.get("output_path", "res://renders/output.avi")
	if not output_rel.begins_with("res://"):
		return _err(-32602, "output_path must start with res://")
	var fps: int = int(params.get("fps", 60))

	var output_abs: String = ProjectSettings.globalize_path(output_rel)
	var output_dir_abs: String = output_abs.get_base_dir()
	DirAccess.make_dir_recursive_absolute(output_dir_abs)

	var godot_exe: String = OS.get_executable_path()
	var project_abs: String = ProjectSettings.globalize_path("res://")

	# Launch a headless Godot process in movie-writer mode.
	# Using --path <project> + the scene resource path. The scene's root
	# AnimationPlayer "SceneTimeline" determines duration.
	var args: PackedStringArray = [
		"--path", project_abs,
		"--write-movie", output_abs,
		"--fixed-fps", str(fps),
		scene_path,
	]

	var pid: int = OS.create_process(godot_exe, args, false)
	if pid <= 0:
		return _err(-32603, "Failed to start render process")

	return {
		"result": {
			"started": true,
			"pid": pid,
			"scene_path": scene_path,
			"output_path_res": output_rel,
			"output_path_abs": output_abs,
			"fps": fps,
			"note": "Render runs in a background process. The file appears at output_path_abs when done. For a 5s clip expect ~1-2 minutes. After it finishes, use ffmpeg to convert .avi to .mp4 (see CLAUDE.md §27).",
		}
	}


static func cmd_open_renders_folder(_params: Dictionary) -> Dictionary:
	var folder: String = ProjectSettings.globalize_path("res://renders/")
	DirAccess.make_dir_recursive_absolute(folder)
	OS.shell_open(folder)
	return {"result": {"opened": folder}}


static func _err(code: int, msg: String) -> Dictionary:
	return {"error": {"code": code, "message": msg}}
