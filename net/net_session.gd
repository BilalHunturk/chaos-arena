class_name NetSession
extends Node
## Çok oyunculu oturum yöneticisi: Sunucu yetkili 60 Hz simülasyon, 30 Hz durum yayını,
## istemci tarafı anında tahmin (client prediction) ve uzlaştırma (reconciliation).

signal room_updated(room: NetRoom)
signal world_rebuilt(world: World, local_id: int)
signal status_message(text: String)
signal disconnected(reason: String)
signal loadout_feedback(applied: bool, queued: bool, char_id: StringName)
signal idle_timeout_reached()

const MODE_OFFLINE := 0
const MODE_HOST := 1
const MODE_CLIENT := 2
const MODE_DEDICATED := 3
const PORT_MIN := 7777
const PORT_MAX := 7790
const BOT_ID_BASE := 101
const BOT_ID_MAX := 106
const SNAPSHOT_EVERY := 1  ## 60 Hz sim / 1 = 60 Hz snapshot (LAN; rakipler daha az geride çizilebilsin)
const MAX_PENDING := 48
const REDUNDANT_INPUTS := 4
const INPUT_TRIM_WINDOW := 60  ## sunucu bu kadar tick boyunca bir oyuncunun kuyruğunda hep >= 2 girdi gördüyse birini atar
const INPUT_QUEUE_CAP := 12  ## kesin üst sınır (bundan fazlası hemen birleştirilir)
const MAPS := ["res://maps/arena_04.txt", "res://maps/arena_03.txt", "res://maps/arena_02.txt"]

var mode := MODE_OFFLINE
var transport := NetTransport.new()
var room := NetRoom.new()
var world: World
var local_id := 1
var local_name := "Oyuncu"
var join_code := ""
var active_port := 0
var idle_exit_sec := 0.0
var idle_elapsed := 0.0
var _idle_notified := false
var net_bot_ids: Array[int] = []

# Sunucu tarafı girdi kuyrukları: peer_id -> {seq -> InputFrame} ve son onaylanan seq
var _srv_inputs := {}
var _srv_acks := {}
var _srv_events_acc: Array[Dictionary] = []
var _srv_qmin := {}  ## peer_id -> pencere içindeki en küçük kuyruk boyu
var _srv_last := {}  ## peer_id -> son uygulanan InputFrame (girdi geç kalınca tutulan yön tekrarlanır)

# İstemci tarafı tahmin tamponu: [{seq: int, input: InputFrame}]
var _cli_seq := 0
var _cli_pending: Array = []
var _cli_recent: Array = []  ## yedekli gönderim için son 4 paketlenmiş girdi
var _cli_events: Array[Dictionary] = []
var _cli_snaps: Array = []  ## bu adımda gelen sunucu paketleri (adım başında topluca işlenir)

## İstemcide çizim konumları (rakipler geçmişten, yerel tahminden); ev sahibi/çevrimdışıda null.
var render_interp: NetInterp = null
## Ölçüm: her uzlaştırmada yerel dövüşçünün tahminden sapması (px).
var debug_corrections: Array[float] = []


func _ready() -> void:
	transport.peer_connected.connect(_on_peer_connected)
	transport.peer_disconnected.connect(_on_peer_disconnected)
	transport.packet_received.connect(_on_packet)
	transport.connected_to_server.connect(_on_connected_to_server)
	transport.connection_failed.connect(_on_connection_failed)


func is_networked() -> bool:
	return mode != MODE_OFFLINE


func is_host() -> bool:
	return mode == MODE_HOST or mode == MODE_DEDICATED


func _start_server_with_fallback(port: int) -> Error:
	var candidates: Array[int] = []
	if port <= 0:
		for p in range(PORT_MIN, PORT_MAX + 1):
			candidates.append(p)
	elif port >= PORT_MIN and port <= PORT_MAX:
		for p in range(port, PORT_MAX + 1):
			candidates.append(p)
		for p in range(PORT_MIN, port):
			candidates.append(p)
	else:
		for offset in range(0, PORT_MAX - PORT_MIN + 1):
			if port + offset <= 65535:
				candidates.append(port + offset)
	var last_err: Error = ERR_CANT_CREATE
	for p in candidates:
		var err := transport.start_server(p)
		if err == OK:
			active_port = p
			return OK
		last_err = err
	active_port = 0
	return last_err


func host_room(port: int, player_name: String, map_idx := 0, fixed_code := "", room_name := "", mode_idx := 0, is_private := false) -> Error:
	leave()
	var err := _start_server_with_fallback(port)
	if err != OK:
		return err
	mode = MODE_HOST
	local_id = 1
	local_name = player_name
	room = NetRoom.new(fixed_code)
	room.map_index = clampi(map_idx, 0, MAPS.size() - 1)
	room.mode_index = clampi(mode_idx, CtfRules.MODE_CTF, CtfRules.MODE_KOTH)
	room.room_name = room_name.strip_edges().left(32)
	room.is_private = is_private
	room.add_player(1, player_name)
	_build_server_world(true)
	room_updated.emit(room)
	return OK


func start_dedicated(port: int, map_idx := 0, fixed_code := "", room_name := "", mode_idx := 0, is_private := false, p_idle_exit := 0.0) -> Error:
	leave()
	var err := _start_server_with_fallback(port)
	if err != OK:
		return err
	mode = MODE_DEDICATED
	local_id = 0
	idle_exit_sec = maxf(p_idle_exit, 0.0)
	idle_elapsed = 0.0
	_idle_notified = false
	room = NetRoom.new(fixed_code)
	room.map_index = clampi(map_idx, 0, MAPS.size() - 1)
	room.mode_index = clampi(mode_idx, CtfRules.MODE_CTF, CtfRules.MODE_KOTH)
	room.room_name = room_name.strip_edges().left(32)
	room.is_private = is_private
	_build_server_world(true)
	return OK


func join_room(url: String, code: String, player_name: String) -> Error:
	leave()
	var err := transport.connect_to(url)
	if err != OK:
		return err
	mode = MODE_CLIENT
	local_name = player_name
	join_code = NetRoom.normalize_code(code)
	room = NetRoom.new(join_code)
	status_message.emit("Bağlanılıyor...")
	return OK


func leave() -> void:
	transport.close()
	mode = MODE_OFFLINE
	active_port = 0
	idle_exit_sec = 0.0
	idle_elapsed = 0.0
	_idle_notified = false
	net_bot_ids.clear()
	room.bot_names.clear()
	_srv_inputs.clear()
	_srv_acks.clear()
	_srv_events_acc.clear()
	_srv_last.clear()
	_srv_qmin.clear()
	_cli_snaps.clear()
	render_interp = null
	_cli_pending.clear()
	_cli_recent.clear()
	_cli_events.clear()
	_cli_seq = 0


func all_fighter_names() -> Dictionary:
	var out := {}
	for id in room.players:
		out[int(id)] = String(room.players[id].name)
	for bid in room.bot_names:
		out[int(bid)] = String(room.bot_names[bid])
	return out


# --- Lobi & Maç Komutları (İstemci veya Ev Sahibi çağırır) ---------------

func request_team(team: int) -> void:
	if room.state != NetRoom.STATE_LOBBY:
		return
	if is_host():
		if room.set_team(local_id, team):
			_respawn_player_in_lobby(local_id)
			_broadcast_room()
	elif transport.is_connected_client():
		transport.send_to(1, {"t": "team", "team": team})


func request_loadout(char_id: StringName, slot1: StringName, slot2: StringName) -> void:
	if is_host():
		_apply_loadout_on_server(local_id, char_id, slot1, slot2)
	elif transport.is_connected_client():
		transport.send_to(1, {"t": "loadout", "c": String(char_id), "s1": String(slot1), "s2": String(slot2)})


func request_fill_bots(enabled: bool) -> void:
	if not is_host() and room.host_id != local_id:
		return
	if is_host():
		room.fill_bots = enabled
		_broadcast_room()
	elif transport.is_connected_client():
		transport.send_to(1, {"t": "fill_bots", "v": enabled})


func request_map(map_idx: int) -> void:
	if not is_host() and room.host_id != local_id:
		return
	var idx := clampi(map_idx, 0, MAPS.size() - 1)
	if is_host():
		room.map_index = idx
		if room.state == NetRoom.STATE_LOBBY:
			_build_server_world(true)
		_broadcast_room()
	else:
		transport.send_to(1, {"t": "map", "i": idx})


func request_mode(mode_idx: int) -> void:
	if not is_host() and room.host_id != local_id:
		return
	var idx := clampi(mode_idx, CtfRules.MODE_CTF, CtfRules.MODE_KOTH)
	if is_host():
		room.mode_index = idx
		if room.state == NetRoom.STATE_LOBBY:
			_build_server_world(true)
		_broadcast_room()
	else:
		transport.send_to(1, {"t": "mode", "i": idx})


func request_pick_ferman(ferman_id: StringName) -> void:
	if is_host():
		var me: Fighter = world.fighters.get(local_id) if world != null else null
		if me != null:
			me.add_ferman(ferman_id)
	elif transport.is_connected_client():
		transport.send_to(1, {"t": "ferman", "f": String(ferman_id)})


func request_start_match() -> void:
	if is_host():
		_start_match_on_server()
	elif room.host_id == local_id:
		transport.send_to(1, {"t": "start"})


func request_shuffle_and_rematch() -> void:
	if is_host():
		room.shuffle_teams()
		_start_match_on_server()
	elif room.host_id == local_id:
		transport.send_to(1, {"t": "shuffle_rematch"})


func request_return_lobby() -> void:
	if is_host():
		room.state = NetRoom.STATE_LOBBY
		_build_server_world(true)
		_broadcast_room()
	elif room.host_id == local_id:
		transport.send_to(1, {"t": "to_lobby"})


# --- 60 Hz Fizik Adımı -------------------------------------------------

func step_network(local_input: InputFrame) -> Array[Dictionary]:
	transport.poll()
	if world == null:
		return []
	if is_host():
		return _step_server(local_input)
	if mode == MODE_CLIENT:
		return _step_client(local_input)
	return []


func _step_server(host_input: InputFrame) -> Array[Dictionary]:
	var inputs := {}
	if mode == MODE_HOST and world.fighters.has(1):
		inputs[1] = host_input
	for pid in _srv_inputs.keys():
		var q: Array = _srv_inputs[pid]
		# Titrek hat girdileri öbek öbek getirir; kuyruk anlık dolunca dokunulmaz. Ama bütün pencere boyunca hiç
		# boşalmadıysa fazladan gecikme birikmiştir: en eski girdinin basışları sonrakine aktarılıp kendisi atılır.
		var qmin: int = mini(int(_srv_qmin.get(pid, 99)), q.size())
		var trim := q.size() > INPUT_QUEUE_CAP or (world.tick % INPUT_TRIM_WINDOW == 0 and qmin >= 2)
		while q.size() > 1 and trim:
			var dropped: Dictionary = q.pop_front()
			_merge_presses(dropped.input, q[0].input)
			trim = q.size() > INPUT_QUEUE_CAP
		_srv_qmin[pid] = 99 if world.tick % INPUT_TRIM_WINDOW == 0 else qmin
		if q.is_empty():
			# girdi yetişmedi: tutulan yön/nişan sürer, tek seferlik basışlar tekrarlanmaz
			var last: InputFrame = _srv_last.get(pid)
			if last != null:
				inputs[pid] = _held_only(last)
		else:
			var item: Dictionary = q.pop_front()
			inputs[pid] = item.input
			_srv_acks[pid] = int(item.seq)
			_srv_last[pid] = item.input
	for bid in net_bot_ids:
		if world.fighters.has(bid):
			inputs[bid] = BotAi.compute_input(world, bid)
	var prev_winner := world.ctf.winner
	world.step(inputs)
	for ev in world.events:
		if ev.get("type", "") == "ferman_offer":
			var offer_all := bool(ev.get("all", false))
			var offer_team := int(ev.get("team", -1))
			for bid in net_bot_ids:
				var bf: Fighter = world.fighters.get(bid)
				if bf != null and (offer_all or bf.team == offer_team):
					var pick := BotAi.pick_ferman_for_bot(bf, world.tick + bid * 71)
					if pick != &"":
						bf.add_ferman(pick)
	# Lobi antrenman modunda maç bitmez, ölen 1 sn'de hemen doğar!
	if room.state == NetRoom.STATE_LOBBY:
		world.ctf.time_left = Tuning.MATCH_TIME
		world.ctf.winner = -1
		world.ctf.score = [0, 0]
		for id in world.fighters:
			var f: Fighter = world.fighters[id]
			if not f.alive and f.respawn_timer > 1.0:
				f.respawn_timer = 1.0
	elif prev_winner == -1 and world.ctf.winner != -1:
		room.state = NetRoom.STATE_POST
		room.record_winner(world.ctf.winner)
		_broadcast_room()

	if mode == MODE_DEDICATED and idle_exit_sec > 0.0:
		if room.players.is_empty():
			idle_elapsed += 1.0 / Tuning.TICK_RATE
			if idle_elapsed >= idle_exit_sec and not _idle_notified:
				_idle_notified = true
				idle_timeout_reached.emit()
		else:
			idle_elapsed = 0.0
			_idle_notified = false

	_srv_events_acc.append_array(world.events)
	if world.tick % SNAPSHOT_EVERY == 0:
		_send_snapshots()
	return world.events


## Ortak paket + her istemciye kendi dövüşçüsünün tam durumu (tahminin sunucuyla aynı yerden sürmesi için).
func _send_snapshots() -> void:
	var base := NetCodec.pack_world(world, _srv_events_acc, _srv_acks)
	_srv_events_acc.clear()
	for pid in transport.peer_ids():
		var f: Fighter = world.fighters.get(int(pid))
		if f == null:
			transport.send_to(int(pid), base)
			continue
		var msg := base.duplicate()
		msg["me"] = [f.id, NetCodec.full_state(f)]
		transport.send_to(int(pid), msg)


static func _merge_presses(from: InputFrame, into: InputFrame) -> void:
	into.jump = into.jump or from.jump
	into.dash = into.dash or from.dash
	into.attack = into.attack or from.attack
	into.special = into.special or from.special
	into.special2 = into.special2 or from.special2


static func _held_only(f: InputFrame) -> InputFrame:
	var out := InputFrame.new()
	out.move = f.move
	out.aim = f.aim
	return out


func _step_client(local_input: InputFrame) -> Array[Dictionary]:
	_process_snapshots()
	var out := _cli_events.duplicate()
	_cli_events.clear()
	if not transport.is_connected_client() or not world.fighters.has(local_id):
		return out
	_cli_seq += 1
	var packed := NetCodec.pack_input(_cli_seq, local_input)
	_cli_recent.append(packed)
	if _cli_recent.size() > REDUNDANT_INPUTS:
		_cli_recent.pop_front()
	transport.send_to(1, {"t": "in", "b": _cli_recent})

	# Yerel karakter için anında tahmin (client prediction): dash/zıplama/saldırı gecikmesiz!
	_cli_pending.append({"seq": _cli_seq, "input": local_input})
	if _cli_pending.size() > MAX_PENDING:
		_cli_pending.pop_front()
	world.predict_fighter(world.fighters.get(local_id), local_input)
	return out


## Bu adımda gelen paketler: olayların hepsi toplanır, konumları çizim geçmişine girer; dünya yalnızca en yenisine
## uydurulur ve sunucunun henüz işlemediği yerel girdiler yeniden oynatılır (uzlaştırma).
func _process_snapshots() -> void:
	if _cli_snaps.is_empty() or world == null:
		return
	for msg in _cli_snaps:
		for ev in msg.get("ev", []):
			if ev is Dictionary:
				_cli_events.append(ev)
		if render_interp != null:
			render_interp.push_snapshot(int(msg.get("tick", 0)), NetCodec.snapshot_positions(msg))
	var latest: Dictionary = _cli_snaps[-1]
	_cli_snaps.clear()
	var me: Fighter = world.fighters.get(local_id)
	var had := me != null and me.alive
	var before: Vector2 = me.pos if me != null else Vector2.ZERO
	NetCodec.apply_snapshot(world, latest)
	var ack := int((latest.get("acks", {}) as Dictionary).get(local_id, 0))
	var kept: Array = []
	me = world.fighters.get(local_id)
	for item in _cli_pending:
		if int(item.seq) > ack:
			kept.append(item)
			world.predict_fighter(me, item.input)
	_cli_pending = kept
	if had and me != null and me.alive:
		var delta := before - me.pos
		if debug_corrections.size() < 20000:
			debug_corrections.append(delta.length())
		if render_interp != null:
			render_interp.add_correction(delta)


# --- Ağ Olayları -------------------------------------------------------

func _on_connected_to_server() -> void:
	local_id = transport.my_id
	transport.send_to(1, {"t": "join", "code": join_code, "name": local_name})


func _on_connection_failed(reason: String) -> void:
	leave()
	disconnected.emit(reason)


func _on_peer_connected(_peer_id: int) -> void:
	pass  # "join" mesajını bekler


func _on_peer_disconnected(peer_id: int) -> void:
	if not is_host():
		return
	var prev_team := -1
	if world != null and world.fighters.has(peer_id):
		prev_team = (world.fighters[peer_id] as Fighter).team
	elif room.players.has(peer_id):
		prev_team = int(room.players[peer_id].team)
	room.remove_player(peer_id)
	_srv_inputs.erase(peer_id)
	_srv_acks.erase(peer_id)
	_srv_last.erase(peer_id)
	_srv_qmin.erase(peer_id)
	if world != null and world.fighters.has(peer_id):
		var f: Fighter = world.fighters[peer_id]
		if f.carrying != -1:
			var ev_before := world.events.size()
			world.ctf.on_fighter_died(world, f)
			if world.events.size() > ev_before:
				_srv_events_acc.append_array(world.events.slice(ev_before))
		world.fighters.erase(peer_id)
	if prev_team != -1 and room.state == NetRoom.STATE_MATCH and room.fill_bots:
		_backfill_team_bot(prev_team)
	_broadcast_room()


func _on_packet(from_id: int, msg: Dictionary) -> void:
	var t := String(msg.get("t", ""))
	if is_host():
		_handle_server_packet(from_id, t, msg)
	else:
		_handle_client_packet(t, msg)


func _handle_server_packet(from_id: int, t: String, msg: Dictionary) -> void:
	match t:
		"join":
			var req_code := NetRoom.normalize_code(String(msg.get("code", "")))
			if req_code != "" and req_code != room.code:
				transport.send_to(from_id, {"t": "err", "m": "Oda kodu geçersiz: %s" % req_code})
				return
			var already := room.players.has(from_id)
			var rec := room.add_player(from_id, String(msg.get("name", "")))
			if rec.is_empty():
				transport.send_to(from_id, {"t": "err", "m": "Oda dolu (en fazla 6 kişi)."})
				return
			idle_elapsed = 0.0
			_idle_notified = false
			_srv_inputs[from_id] = []
			_srv_acks[from_id] = 0
			if not already and room.state == NetRoom.STATE_MATCH:
				_evict_team_bot(int(rec.team))
			_spawn_fighter_from_room(from_id)
			_broadcast_room()
			transport.send_to(from_id, {"t": "world_init", "map": room.map_index, "mode": room.mode_index, "state": room.state})
			transport.send_to(from_id, NetCodec.pack_world(world, [], _srv_acks))
		"team":
			if room.state == NetRoom.STATE_LOBBY and room.set_team(from_id, int(msg.get("team", 0))):
				_respawn_player_in_lobby(from_id)
				_broadcast_room()
		"loadout":
			_apply_loadout_on_server(
				from_id,
				StringName(msg.get("c", "chain")),
				StringName(msg.get("s1", "")),
				StringName(msg.get("s2", ""))
			)
		"fill_bots":
			if from_id == room.host_id:
				room.fill_bots = bool(msg.get("v", false))
				_broadcast_room()
		"map":
			if from_id == room.host_id:
				request_map(int(msg.get("i", 0)))
		"mode":
			if from_id == room.host_id:
				request_mode(int(msg.get("i", 0)))
		"ferman":
			var f: Fighter = world.fighters.get(from_id) if world != null else null
			if f != null:
				f.add_ferman(StringName(msg.get("f", "")))
		"start":
			if from_id == room.host_id:
				_start_match_on_server()
		"shuffle_rematch":
			if from_id == room.host_id:
				room.shuffle_teams()
				_start_match_on_server()
		"to_lobby":
			if from_id == room.host_id:
				request_return_lobby()
		"in":
			var ack: int = int(_srv_acks.get(from_id, 0))
			var q: Array = _srv_inputs.get(from_id, [])
			var last_q: int = int(q[-1].seq) if not q.is_empty() else ack
			for packed in msg.get("b", []):
				var seq := int(packed[0])
				if seq > last_q:
					q.append({"seq": seq, "input": NetCodec.unpack_input(packed)})
					last_q = seq
			_srv_inputs[from_id] = q


func _handle_client_packet(t: String, msg: Dictionary) -> void:
	match t:
		"err":
			var reason := String(msg.get("m", "Bağlantı reddedildi"))
			leave()
			disconnected.emit(reason)
		"room":
			room.apply_dict(msg.get("d", {}))
			room_updated.emit(room)
		"world_init":
			var map_idx := clampi(int(msg.get("map", 0)), 0, MAPS.size() - 1)
			var mode_idx := clampi(int(msg.get("mode", room.mode_index)), CtfRules.MODE_CTF, CtfRules.MODE_KOTH)
			room.map_index = map_idx
			room.mode_index = mode_idx
			room.state = int(msg.get("state", room.state))
			world = World.new(MapData.load_file(MAPS[map_idx]), mode_idx)
			_cli_pending.clear()
			_cli_snaps.clear()
			render_interp = NetInterp.new(local_id, SNAPSHOT_EVERY)
			world_rebuilt.emit(world, local_id)
			room_updated.emit(room)
		"loadout_ack":
			loadout_feedback.emit(
				bool(msg.get("a", false)),
				bool(msg.get("q", false)),
				StringName(msg.get("c", ""))
			)
		"snap":
			if world == null:
				world = World.new(MapData.load_file(MAPS[clampi(room.map_index, 0, MAPS.size() - 1)]))
				render_interp = NetInterp.new(local_id, SNAPSHOT_EVERY)
				world_rebuilt.emit(world, local_id)
			_cli_snaps.append(msg)


# --- Sunucu Yardımcıları -----------------------------------------------

func _build_server_world(lobby_mode: bool) -> void:
	var map := MapData.load_file(MAPS[clampi(room.map_index, 0, MAPS.size() - 1)])
	world = World.new(map, room.mode_index)
	room.state = NetRoom.STATE_LOBBY if lobby_mode else NetRoom.STATE_MATCH
	net_bot_ids.clear()
	room.bot_names.clear()
	var ids := room.players.keys()
	ids.sort()
	for id in ids:
		_spawn_fighter_from_room(id)
	if not lobby_mode:
		world.start_countdown()
		if room.fill_bots:
			for team in 2:
				while _world_team_count(team) < 3:
					if _add_team_bot(team) == -1:
						break
	_srv_events_acc.clear()
	transport.broadcast({"t": "world_init", "map": room.map_index, "mode": room.mode_index, "state": room.state})
	transport.broadcast(NetCodec.pack_world(world, [], _srv_acks))
	world_rebuilt.emit(world, local_id)


func _world_team_count(team: int) -> int:
	if world == null:
		return 0
	var n := 0
	for id in world.fighters:
		if (world.fighters[id] as Fighter).team == team:
			n += 1
	return n


func _next_free_bot_id() -> int:
	for bid in range(BOT_ID_BASE, BOT_ID_MAX + 1):
		if not net_bot_ids.has(bid) and (world == null or not world.fighters.has(bid)):
			return bid
	return -1


func _pick_bot_char(team: int, bot_id: int) -> StringName:
	var used := {}
	if world != null:
		for id in world.fighters:
			var f: Fighter = world.fighters[id]
			if f.team == team:
				used[f.char_id] = true
	for i in CharacterDefs.IDS.size():
		var cid := CharacterDefs.IDS[(bot_id + i) % CharacterDefs.IDS.size()]
		if not used.has(cid):
			return cid
	return CharacterDefs.IDS[bot_id % CharacterDefs.IDS.size()]


func _add_team_bot(team: int) -> int:
	if world == null:
		return -1
	var bid := _next_free_bot_id()
	if bid == -1:
		return -1
	var cid := _pick_bot_char(team, bid)
	var lo := CharacterDefs.default_loadout(cid)
	world.add_fighter(bid, team, cid, lo)
	net_bot_ids.append(bid)
	room.bot_names[bid] = "Bot %s" % String(CharacterDefs.get_def(cid).name)
	return bid


func _evict_team_bot(team: int) -> bool:
	if world == null:
		return false
	var candidate_id := -1
	var carrier_id := -1
	for bid in net_bot_ids:
		var f: Fighter = world.fighters.get(bid)
		if f == null or f.team != team:
			continue
		if f.carrying == -1:
			candidate_id = bid
			break
		elif carrier_id == -1:
			carrier_id = bid
	var target_id := candidate_id if candidate_id != -1 else carrier_id
	if target_id == -1:
		return false
	var victim: Fighter = world.fighters.get(target_id)
	if victim != null and victim.carrying != -1:
		var ev_before := world.events.size()
		world.ctf.on_fighter_died(world, victim)
		if world.events.size() > ev_before:
			_srv_events_acc.append_array(world.events.slice(ev_before))
	world.fighters.erase(target_id)
	net_bot_ids.erase(target_id)
	room.bot_names.erase(target_id)
	return true


func _backfill_team_bot(team: int) -> void:
	if world == null or room.state != NetRoom.STATE_MATCH or not room.fill_bots:
		return
	if _world_team_count(team) >= 3:
		return
	_add_team_bot(team)


func _apply_loadout_on_server(pid: int, char_id: StringName, slot1: StringName, slot2: StringName) -> void:
	if not room.set_loadout(pid, char_id, slot1, slot2):
		return
	var p: Dictionary = room.players[pid]
	var res := {"applied": false, "queued": false}
	if world != null and world.fighters.has(pid):
		res = world.request_fighter_loadout(pid, p.char_id, p.slot1, p.slot2, room.state == NetRoom.STATE_LOBBY)
	_broadcast_room()
	var applied := bool(res.get("applied", false))
	var queued := bool(res.get("queued", false))
	if pid == local_id:
		loadout_feedback.emit(applied, queued, p.char_id)
	else:
		transport.send_to(pid, {
			"t": "loadout_ack", "a": applied, "q": queued, "c": String(p.char_id),
		})


func _start_match_on_server() -> void:
	_build_server_world(false)
	_broadcast_room()


func _spawn_fighter_from_room(peer_id: int) -> void:
	if world == null or not room.players.has(peer_id):
		return
	var p: Dictionary = room.players[peer_id]
	world.fighters.erase(peer_id)
	world.add_fighter(peer_id, int(p.team), p.char_id, [p.slot1, p.slot2])


func _respawn_player_in_lobby(peer_id: int) -> void:
	if room.state == NetRoom.STATE_LOBBY:
		_spawn_fighter_from_room(peer_id)


func _broadcast_room() -> void:
	transport.broadcast({"t": "room", "d": room.to_dict()})
	room_updated.emit(room)
