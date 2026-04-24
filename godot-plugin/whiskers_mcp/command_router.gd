@tool
extends Node

const EditorCommandsScript := preload("res://addons/whiskers_mcp/commands/editor_commands.gd")
const SceneCommandsScript := preload("res://addons/whiskers_mcp/commands/scene_commands.gd")
const FileCommandsScript := preload("res://addons/whiskers_mcp/commands/file_commands.gd")
const NodeCommandsScript := preload("res://addons/whiskers_mcp/commands/node_commands.gd")
const AnimationCommandsScript := preload("res://addons/whiskers_mcp/commands/animation_commands.gd")
const ExportCommandsScript := preload("res://addons/whiskers_mcp/commands/export_commands.gd")

# Maps method name -> Callable(params: Dictionary) -> Dictionary
# Each handler returns either:
#   {"result": <any>}
#   {"error": {"code": <int>, "message": <string>}}
var _handlers: Dictionary = {}


func _ready() -> void:
	_register_core_commands()
	EditorCommandsScript.register_all(self)
	SceneCommandsScript.register_all(self)
	FileCommandsScript.register_all(self)
	NodeCommandsScript.register_all(self)
	AnimationCommandsScript.register_all(self)
	ExportCommandsScript.register_all(self)
	print("[MCP] command router registered %d commands" % _handlers.size())


func register(method: String, handler: Callable) -> void:
	_handlers[method] = handler


func dispatch(method: String, params: Dictionary) -> Dictionary:
	if not _handlers.has(method):
		return {"error": {"code": -32601, "message": "Method not found: %s" % method}}
	var handler: Callable = _handlers[method]
	var out: Variant = handler.call(params)
	if typeof(out) != TYPE_DICTIONARY:
		return {"error": {"code": -32603, "message": "Handler for '%s' returned non-dictionary" % method}}
	return out


func _register_core_commands() -> void:
	register("ping", Callable(self, "_cmd_ping"))


func _cmd_ping(_params: Dictionary) -> Dictionary:
	return {"result": "pong from Godot"}
