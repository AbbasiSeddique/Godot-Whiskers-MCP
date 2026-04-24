@tool
extends Node

const PORT: int = 6500
const BIND_ADDRESS: String = "127.0.0.1"

var _tcp_server: TCPServer = TCPServer.new()
var _pending_peers: Array[WebSocketPeer] = []
var _peers: Array[WebSocketPeer] = []
var _router: Node = null


func set_router(router: Node) -> void:
	_router = router


func start() -> int:
	var err: int = _tcp_server.listen(PORT, BIND_ADDRESS)
	if err != OK:
		push_error("[MCP] WebSocket server failed to listen on %s:%d — error %d" % [BIND_ADDRESS, PORT, err])
		return err
	print("[MCP] WebSocket listening on ws://%s:%d" % [BIND_ADDRESS, PORT])
	return OK


func stop() -> void:
	for peer in _peers:
		peer.close()
	_peers.clear()
	for peer in _pending_peers:
		peer.close()
	_pending_peers.clear()
	if _tcp_server.is_listening():
		_tcp_server.stop()
	print("[MCP] WebSocket server stopped")


func poll() -> void:
	# Accept new connections
	while _tcp_server.is_connection_available():
		var tcp: StreamPeerTCP = _tcp_server.take_connection()
		var peer := WebSocketPeer.new()
		var err: int = peer.accept_stream(tcp)
		if err != OK:
			push_error("[MCP] Failed to accept WebSocket stream — error %d" % err)
			continue
		_pending_peers.append(peer)
		print("[MCP] Client connecting...")

	# Promote handshaking peers to open
	for peer in _pending_peers.duplicate():
		peer.poll()
		var state: int = peer.get_ready_state()
		if state == WebSocketPeer.STATE_OPEN:
			_pending_peers.erase(peer)
			_peers.append(peer)
			print("[MCP] Client connected")
		elif state == WebSocketPeer.STATE_CLOSED:
			_pending_peers.erase(peer)
			print("[MCP] Client handshake failed")

	# Poll existing peers, read messages
	for peer in _peers.duplicate():
		peer.poll()
		var state: int = peer.get_ready_state()
		if state == WebSocketPeer.STATE_OPEN:
			while peer.get_available_packet_count() > 0:
				var packet: PackedByteArray = peer.get_packet()
				var text: String = packet.get_string_from_utf8()
				_handle_message(peer, text)
		elif state == WebSocketPeer.STATE_CLOSED:
			_peers.erase(peer)
			print("[MCP] Client disconnected (code %d)" % peer.get_close_code())


func _handle_message(peer: WebSocketPeer, text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_send_error(peer, null, -32700, "Parse error: request is not valid JSON")
		return

	var req: Dictionary = parsed
	var id: Variant = req.get("id", null)
	var method: Variant = req.get("method", null)
	var params: Variant = req.get("params", {})

	if typeof(method) != TYPE_STRING or (method as String).is_empty():
		_send_error(peer, id, -32600, "Invalid request: missing 'method'")
		return

	if _router == null:
		_send_error(peer, id, -32603, "Internal error: router not wired")
		return

	if typeof(params) != TYPE_DICTIONARY:
		params = {}

	print("[MCP] ← %s %s" % [method, JSON.stringify(params)])

	var result: Variant = null
	var error_info: Dictionary = {}
	if _router.has_method("dispatch"):
		var out: Dictionary = _router.call("dispatch", method as String, params as Dictionary)
		if out.has("error"):
			error_info = out["error"] as Dictionary
		else:
			result = out.get("result", null)
	else:
		error_info = {"code": -32603, "message": "Router has no dispatch() method"}

	if not error_info.is_empty():
		_send_error(peer, id, error_info.get("code", -32603), String(error_info.get("message", "Unknown error")))
	else:
		_send_result(peer, id, result)


func _send_result(peer: WebSocketPeer, id: Variant, result: Variant) -> void:
	var payload: Dictionary = {
		"jsonrpc": "2.0",
		"id": id,
		"result": result,
	}
	var text: String = JSON.stringify(payload)
	peer.send_text(text)
	print("[MCP] → result (id=%s)" % str(id))


func _send_error(peer: WebSocketPeer, id: Variant, code: int, message: String) -> void:
	var payload: Dictionary = {
		"jsonrpc": "2.0",
		"id": id,
		"error": {"code": code, "message": message},
	}
	var text: String = JSON.stringify(payload)
	peer.send_text(text)
	print("[MCP] → error %d: %s (id=%s)" % [code, message, str(id)])
