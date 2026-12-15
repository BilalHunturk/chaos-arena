class_name LanDiscovery
extends RefCounted
## UDP 7778 yerel ağ (LAN) oda yayını ve otomatik keşif katmanı.
## Web/PWA ortamında tüm UDP işlemleri güvenli biçimde pasif (no-op) kalır.
## Özel odalar ("private": true) beacon gönderir ancak açık listeye asla sızmaz;
## yalnızca 4 harfli kodla çözümleme (resolve_private_code) ve serve_pwa.mjs proxy'si için kullanılır.

const PROTO := "kaos_room_v1"
const BROADCAST_PORT := 7778
const BEACON_INTERVAL := 1.0
const ROOM_TTL := 4.5

var _tx: PacketPeerUDP = null
var _rx: PacketPeerUDP = null
var _advertising := false
var _adv_timer := 0.0
var _listening := false
var _rooms := {}  ## code (String) -> {"room": Dictionary, "seen_at": float}


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if _tx != null:
			_tx.close()
			_tx = null
		if _rx != null:
			_rx.close()
			_rx = null


static func build_beacon(room: NetRoom, port: int) -> Dictionary:
	if room == null:
		return {}
	var code := NetRoom.normalize_code(room.code)
	var host_name := ""
	if room.host_id != -1 and room.players.has(room.host_id):
		host_name = room.player_name_of(room.host_id)
	elif not room.players.is_empty():
		var ids := room.players.keys()
		ids.sort()
		host_name = room.player_name_of(int(ids[0]))
	var display_name := room.room_name.strip_edges()
	if display_name == "":
		display_name = ("%s Odası" % host_name) if host_name != "" else ("Oda %s" % code)
	return {
		"proto": PROTO,
		"code": code,
		"name": display_name,
		"host": host_name if host_name != "" else "Sunucu",
		"port": port,
		"players": room.players.size(),
		"max_players": NetRoom.MAX_PLAYERS,
		"map_index": room.map_index,
		"mode_index": room.mode_index,
		"state": room.state,
		"private": room.is_private,
	}


static func _as_str(v: Variant, fallback := "") -> String:
	return v if v is String else fallback


static func _as_int(v: Variant, fallback := 0) -> int:
	if v is int:
		return v
	if v is float and is_finite(v):
		return int(v)
	return fallback


static func _as_bool(v: Variant, fallback := false) -> bool:
	return v if v is bool else fallback


static func parse_beacon(raw: String, sender_ip: String) -> Dictionary:
	var ip := sender_ip.strip_edges()
	if ip.to_lower().begins_with("::ffff:"):
		ip = ip.substr(7)
	if ip == "" or raw.strip_edges() == "":
		return {}
	var json := JSON.new()
	if json.parse(raw) != OK or not (json.data is Dictionary):
		return {}
	var d: Dictionary = json.data
	if _as_str(d.get("proto")) != PROTO:
		return {}
	if d.has("private") and not (d.get("private") is bool):
		return {}
	var code := NetRoom.normalize_code(_as_str(d.get("code")))
	if code == "":
		return {}
	var port := _as_int(d.get("port"), 0)
	if port <= 0 or port > 65535:
		return {}
	var rname := _as_str(d.get("name")).strip_edges().left(48)
	if rname == "":
		rname = "Oda %s" % code
	var url_host := ip
	if url_host.contains(":") and not (url_host.begins_with("[") and url_host.ends_with("]")):
		url_host = "[%s]" % url_host
	return {
		"code": code,
		"name": rname,
		"host": _as_str(d.get("host")).strip_edges().left(24),
		"ip": ip,
		"port": port,
		"url": "ws://%s:%d" % [url_host, port],
		"players": maxi(0, _as_int(d.get("players"), 0)),
		"max_players": maxi(1, _as_int(d.get("max_players"), NetRoom.MAX_PLAYERS)),
		"map_index": _as_int(d.get("map_index"), 0),
		"mode_index": _as_int(d.get("mode_index"), 0),
		"state": _as_int(d.get("state"), NetRoom.STATE_LOBBY),
		"private": _as_bool(d.get("private"), false),
		"source": "Wi-Fi",
	}


func start_advertising() -> void:
	if OS.has_feature("web"):
		return
	if _advertising and _tx != null:
		return
	stop_advertising()
	_tx = PacketPeerUDP.new()
	_tx.set_broadcast_enabled(true)
	_advertising = true
	_adv_timer = 0.0


func stop_advertising() -> void:
	_advertising = false
	_adv_timer = 0.0
	if _tx != null:
		_tx.close()
		_tx = null


func tick_advertise(dt: float, room: NetRoom, port: int) -> void:
	if OS.has_feature("web"):
		return
	if not _advertising or _tx == null or room == null or port <= 0 or port > 65535:
		return
	_adv_timer -= maxf(dt, 0.0)
	if _adv_timer > 0.0:
		return
	_adv_timer = BEACON_INTERVAL
	var beacon := build_beacon(room, port)
	if beacon.is_empty():
		return
	var payload := JSON.stringify(beacon).to_utf8_buffer()
	if _tx.set_dest_address("255.255.255.255", BROADCAST_PORT) == OK:
		_tx.put_packet(payload)
	if _tx.set_dest_address("127.0.0.1", BROADCAST_PORT) == OK:
		_tx.put_packet(payload)


func start_listening() -> bool:
	if OS.has_feature("web"):
		return false
	if _listening and _rx != null:
		return true
	stop_listening()
	var sock := PacketPeerUDP.new()
	var err := sock.bind(BROADCAST_PORT)
	if err != OK:
		sock.close()
		return false
	_rx = sock
	_listening = true
	return true


func stop_listening() -> void:
	_listening = false
	if _rx != null:
		_rx.close()
		_rx = null


func poll(now_sec: float) -> void:
	_prune(now_sec)
	if OS.has_feature("web") or not _listening or _rx == null:
		return
	while _rx.get_available_packet_count() > 0:
		var bytes := _rx.get_packet()
		var sender_ip := _rx.get_packet_ip()
		var raw := bytes.get_string_from_utf8()
		ingest_packet(raw, sender_ip, now_sec)


func ingest_packet(raw: String, sender_ip: String, now_sec: float) -> void:
	var parsed := parse_beacon(raw, sender_ip)
	if parsed.is_empty():
		return
	var code := String(parsed.code)
	_rooms[code] = {"room": parsed, "seen_at": now_sec}


func get_public_rooms(now_sec: float) -> Array[Dictionary]:
	_prune(now_sec)
	var codes := _rooms.keys()
	codes.sort()
	var out: Array[Dictionary] = []
	for code in codes:
		var room_dict: Dictionary = _rooms[code].room
		if bool(room_dict.get("private", false)):
			continue
		out.append(room_dict.duplicate())
	return out


func resolve_private_code(code: String, now_sec: float) -> Dictionary:
	_prune(now_sec)
	var norm := NetRoom.normalize_code(code)
	if norm == "" or not _rooms.has(norm):
		return {}
	return (_rooms[norm].room as Dictionary).duplicate()


func _prune(now_sec: float) -> void:
	var expired: Array = []
	for code in _rooms:
		var seen_at := float(_rooms[code].seen_at)
		if now_sec - seen_at > ROOM_TTL:
			expired.append(code)
	for code in expired:
		_rooms.erase(code)
