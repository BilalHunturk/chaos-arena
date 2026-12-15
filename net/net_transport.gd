class_name NetTransport
extends RefCounted
## WebSocketMultiplayerPeer üzerinde ince taşıma katmanı.
## Hem masaüstü hem tarayıcı (Web / iPhone Safari / Cloudflare Tunnel WSS) ile çalışır.

signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)
signal packet_received(peer_id: int, data: Dictionary)
signal connected_to_server()
signal connection_failed(reason: String)

var peer: WebSocketMultiplayerPeer
var is_server := false
var my_id := 0
var _was_connected := false
var _connected_peers := {}


func start_server(port: int) -> Error:
	close()
	peer = WebSocketMultiplayerPeer.new()
	var err := peer.create_server(port)
	if err != OK:
		peer = null
		return err
	is_server = true
	my_id = 1
	peer.peer_connected.connect(func(id: int):
		_connected_peers[id] = true
		peer_connected.emit(id)
	)
	peer.peer_disconnected.connect(func(id: int):
		_connected_peers.erase(id)
		peer_disconnected.emit(id)
	)
	return OK


func connect_to(url: String) -> Error:
	close()
	var clean := url.strip_edges()
	if not clean.begins_with("ws://") and not clean.begins_with("wss://"):
		clean = "ws://" + clean
	peer = WebSocketMultiplayerPeer.new()
	var err := peer.create_client(clean)
	if err != OK:
		peer = null
		return err
	is_server = false
	my_id = 0
	_was_connected = false
	return OK


func is_active() -> bool:
	return peer != null


func is_connected_client() -> bool:
	return peer != null and not is_server and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


## Sunucuda bağlı istemci kimlikleri.
func peer_ids() -> Array:
	return _connected_peers.keys()


func poll() -> void:
	if peer == null:
		return
	peer.poll()
	if not is_server:
		var st := peer.get_connection_status()
		if st == MultiplayerPeer.CONNECTION_CONNECTED and not _was_connected:
			_was_connected = true
			my_id = peer.get_unique_id()
			connected_to_server.emit()
		elif st == MultiplayerPeer.CONNECTION_DISCONNECTED:
			var reason := "Bağlantı koptu" if _was_connected else "Sunucuya bağlanılamadı"
			close()
			connection_failed.emit(reason)
			return
	while peer != null and peer.get_available_packet_count() > 0:
		var from_id := peer.get_packet_peer()
		var bytes := peer.get_packet()
		var msg := NetCodec.decode(bytes)
		if not msg.is_empty():
			packet_received.emit(from_id, msg)


func send_to(target_id: int, msg: Dictionary) -> void:
	if peer == null:
		return
	if is_server:
		if target_id > 0 and not _connected_peers.has(target_id):
			return
		var wsp := peer.get_peer(target_id) if target_id > 0 else null
		if wsp != null and wsp.get_ready_state() != WebSocketPeer.STATE_OPEN:
			return
	elif not is_connected_client():
		return
	peer.set_target_peer(target_id)
	peer.put_packet(NetCodec.encode(msg))


func broadcast(msg: Dictionary) -> void:
	if peer == null:
		return
	if is_server:
		for id in _connected_peers.keys():
			send_to(int(id), msg)
	else:
		send_to(0, msg)


func close() -> void:
	if peer != null:
		peer.close()
		peer = null
	is_server = false
	my_id = 0
	_was_connected = false
	_connected_peers.clear()
