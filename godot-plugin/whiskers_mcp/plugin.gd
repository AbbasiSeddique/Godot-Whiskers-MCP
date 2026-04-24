@tool
extends EditorPlugin

const WebSocketServerScript := preload("res://addons/whiskers_mcp/websocket_server.gd")
const CommandRouterScript := preload("res://addons/whiskers_mcp/command_router.gd")

var _server: Node = null
var _router: Node = null


func _enter_tree() -> void:
	print("[Whiskers MCP] loaded")
	# EditorInterface is a global singleton in Godot 4.2+ so handlers can reach
	# it directly; no need to stash it.

	_router = CommandRouterScript.new()
	_router.name = "WhiskersCommandRouter"
	add_child(_router)

	_server = WebSocketServerScript.new()
	_server.name = "WhiskersWebSocketServer"
	add_child(_server)
	_server.set_router(_router)
	_server.start()


func _exit_tree() -> void:
	if _server != null:
		_server.stop()
		_server.queue_free()
		_server = null
	if _router != null:
		_router.queue_free()
		_router = null
	print("[Whiskers MCP] unloaded")


func _process(_delta: float) -> void:
	if _server != null:
		_server.poll()
