class_name NetLoopback
extends NetTransport
## Soketsiz, bellek içi taşıma: aynı süreçteki sunucu ve istemci NetSession'larını gecikmeli/titrek bir hatla bağlar.
## Testler ve ağ ölçümü için. Gecikme simülasyon adımı (tick) cinsinden; hub.advance() her adımda bir kez çağrılır.
## TCP gibi davranır: paketler sırasıyla ve eksiksiz ulaşır (titreşim sırayı bozmaz, yalnızca bekletir).

class Hub:
	extends RefCounted
	var tick := 0
	var one_way := 1  ## tek yön gecikme (tick)
	var jitter := 0  ## ± titreşim (tick)
	var rng := RandomNumberGenerator.new()
	var server: NetLoopback
	var clients := {}  ## id -> NetLoopback
	var next_id := 2
	var _last_arrival := {}  ## "from>to" -> son teslim tick'i (sıra korunur)

	func _init(p_one_way := 1, p_jitter := 0, seed := 1) -> void:
		one_way = p_one_way
		jitter = p_jitter
		rng.seed = seed

	func advance() -> void:
		tick += 1

	func endpoint() -> NetLoopback:
		var e := NetLoopback.new()
		e.hub = self
		return e

	func deliver_at(from_id: int, to_id: int) -> int:
		var key := "%d>%d" % [from_id, to_id]
		var t := tick + maxi(one_way + rng.randi_range(-jitter, jitter), 0)
		t = maxi(t, int(_last_arrival.get(key, 0)))
		_last_arrival[key] = t
		return t


var hub: Hub
var _inbox: Array = []  ## [teslim tick'i, gönderen, mesaj]
var _connect_at := -1


func start_server(_port: int) -> Error:
	is_server = true
	my_id = 1
	hub.server = self
	return OK


func connect_to(_url: String) -> Error:
	is_server = false
	my_id = hub.next_id
	hub.next_id += 1
	hub.clients[my_id] = self
	_connect_at = hub.tick + hub.one_way
	return OK


func is_active() -> bool:
	return hub != null


func is_connected_client() -> bool:
	return not is_server and _was_connected


func peer_ids() -> Array:
	return _connected_peers.keys()


func poll() -> void:
	if not is_server and not _was_connected and _connect_at >= 0 and hub.tick >= _connect_at:
		_was_connected = true
		hub.server._connected_peers[my_id] = true
		hub.server.peer_connected.emit(my_id)
		connected_to_server.emit()
	var due: Array = []
	var keep: Array = []
	for m in _inbox:
		if int(m[0]) <= hub.tick:
			due.append(m)
		else:
			keep.append(m)
	_inbox = keep
	for m in due:
		packet_received.emit(int(m[1]), NetCodec.decode(m[2]))


func send_to(target_id: int, msg: Dictionary) -> void:
	var bytes := NetCodec.encode(msg)
	if is_server:
		var c: NetLoopback = hub.clients.get(target_id)
		if c != null and _connected_peers.has(target_id):
			c._inbox.append([hub.deliver_at(1, target_id), 1, bytes])
	elif _was_connected:
		hub.server._inbox.append([hub.deliver_at(my_id, 1), my_id, bytes])


func broadcast(msg: Dictionary) -> void:
	if is_server:
		for id in _connected_peers.keys():
			send_to(int(id), msg)
	else:
		send_to(1, msg)


func close() -> void:
	if not is_server and hub != null and hub.server != null and _was_connected:
		hub.server._connected_peers.erase(my_id)
		hub.server.peer_disconnected.emit(my_id)
	_inbox.clear()
	_was_connected = false
	_connect_at = -1
