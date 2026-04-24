@tool
extends RefCounted
class_name WhiskersFileCommands

# Phase 2 filesystem reads: list + read, scoped to res://.

const SELF_SCRIPT := preload("res://addons/whiskers_mcp/commands/file_commands.gd")
const MAX_READ_BYTES := 200_000  # safety cap — ~200 KB per read


static func register_all(router) -> void:
	router.register("list_files", Callable(SELF_SCRIPT, "cmd_list_files"))
	router.register("read_file", Callable(SELF_SCRIPT, "cmd_read_file"))


static func cmd_list_files(params: Dictionary) -> Dictionary:
	var dir_path: String = params.get("path", "res://")
	if not dir_path.begins_with("res://"):
		return _err(-32602, "path must start with res://")
	var recursive_raw: Variant = params.get("recursive", false)
	var recursive: bool = false
	match typeof(recursive_raw):
		TYPE_BOOL: recursive = recursive_raw
		TYPE_STRING: recursive = String(recursive_raw).to_lower() == "true"
		TYPE_INT: recursive = int(recursive_raw) != 0
	var extension: String = String(params.get("extension", ""))  # e.g. ".tscn"
	var files: Array = []
	var dirs: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return _err(-32602, "Cannot open directory: %s" % dir_path)
	_walk(dir_path, recursive, extension, files, dirs)
	return {"result": {"path": dir_path, "files": files, "directories": dirs}}


static func cmd_read_file(params: Dictionary) -> Dictionary:
	var path: String = params.get("path", "")
	if path == "" or not path.begins_with("res://"):
		return _err(-32602, "path must start with res://")
	if not FileAccess.file_exists(path):
		return _err(-32602, "File not found: %s" % path)
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return _err(-32603, "Failed to open file: %s" % path)
	var size: int = f.get_length()
	var truncated: bool = false
	var to_read: int = size
	if size > MAX_READ_BYTES:
		to_read = MAX_READ_BYTES
		truncated = true
	var bytes: PackedByteArray = f.get_buffer(to_read)
	f.close()
	var text: String = bytes.get_string_from_utf8()
	return {
		"result": {
			"path": path,
			"size_bytes": size,
			"truncated": truncated,
			"content": text,
		}
	}


static func _walk(dir_path: String, recursive: bool, extension: String, files: Array, dirs: Array) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	while true:
		var n := dir.get_next()
		if n == "":
			break
		if n.begins_with("."):
			continue
		var full := dir_path.path_join(n)
		if dir.current_is_dir():
			dirs.append(full)
			if recursive:
				_walk(full, true, extension, files, dirs)
		else:
			if extension == "" or n.ends_with(extension):
				files.append(full)
	dir.list_dir_end()


static func _err(code: int, msg: String) -> Dictionary:
	return {"error": {"code": code, "message": msg}}
