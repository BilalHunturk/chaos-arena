extends Node2D
## Ana oyun yöneticisi: Tek Kişilik Antrenman, Ev Sahibi (Host), İstemci (Join) ve
## Ekransız Sunucu (Dedicated: `-- --server --port=7777`) modlarının tamamını yönetir.

const MAPS := ["res://maps/arena_04.txt", "res://maps/arena_03.txt", "res://maps/arena_02.txt"]
const PLAYER_ID := 1
const PLAYER_TEAM := 0
const DUMMIES := {11: &"chain", 12: &"earth", 13: &"blade"}
const DEMO_START := 1.0
const DEMO_INTERVAL := 0.3
const CHAR_KEYS := {KEY_F1: &"chain", KEY_F2: &"earth", KEY_F3: &"blade"}
const DUMMY_PATROL_PERIOD := 3.0
const DUMMY_JUMP_EVERY := 2.2
const DUMMY_DASH_EVERY := 5.0
const BOT_MODE_NAMES := ["Kuklalar duruyor", "Kuklalar yürüyor", "Savaşçı botlar aktif!"]

var world: World
var interp := RenderInterp.new()
var keyboard := KeyboardInput.new()
var net: NetSession
var background: Background
var view: WorldView
var hud: Hud
var tuning_panel: TuningPanel
var loadout_panel: LoadoutPanel
var menu_ui: MenuUi
var lobby_ui: LobbyUi
var touch_controls: TouchControls
var ferman_ui: FermanUi
var sfx: Sfx
var camera: Camera2D
var player_char: StringName = &"chain"
var local_id := PLAYER_ID
var map_index := 0
var mode_index := CtfRules.MODE_CTF
var dummy_mode := 0
var dedicated_mode := false
var demo_attacks := 0
var demo_special := false
var demo_aim := Vector2.RIGHT
var _demo_time := 0.0
var _demo_fired := 0


func _ready() -> void:
	Engine.physics_ticks_per_second = Tuning.TICK_RATE
	net = NetSession.new()
	net.room_updated.connect(_on_room_updated)
	net.world_rebuilt.connect(_on_net_world_rebuilt)
	net.status_message.connect(_on_net_status)
	net.disconnected.connect(_on_net_disconnected)
	add_child(net)

	var args := OS.get_cmdline_user_args()
	var cli_server := false
	var cli_host := false
	var cli_join := ""
	var cli_code := ""
	var cli_name := "Oyuncu"
	var cli_port := 7777
	var cli_solo := false
	for a in args:
		if a == "--server":
			cli_server = true
		elif a == "--host":
			cli_host = true
		elif a == "--solo":
			cli_solo = true
		elif a.begins_with("--join="):
			cli_join = a.substr(7)
		elif a.begins_with("--code="):
			cli_code = a.substr(7)
		elif a.begins_with("--name="):
			cli_name = a.substr(7)
		elif a.begins_with("--port="):
			cli_port = int(a.substr(7))
		elif a.begins_with("--char=") and CharacterDefs.IDS.has(StringName(a.substr(7))):
			player_char = StringName(a.substr(7))
		elif a == "--demo-special":
			demo_attacks = maxi(demo_attacks, 1)
			demo_special = true
		elif a == "--demo-attack":
			demo_attacks = 1
		elif a.begins_with("--demo-attack="):
			demo_attacks = int(a.substr(14))
		elif a.begins_with("--demo-aim="):
			demo_aim = {"left": Vector2.LEFT, "up": Vector2.UP, "down": Vector2.DOWN}.get(a.substr(11), Vector2.RIGHT)

	if cli_server:
		dedicated_mode = true
		var err := net.start_dedicated(cli_port, map_index, cli_code)
		if err != OK:
			push_error("Sunucu başlatılamadı (port %d): %d" % [cli_port, err])
			get_tree().quit(1)
			return
		print("KAOS_SERVER_READY port=%d code=%s" % [cli_port, net.room.code])
		return

	KeyboardInput.ensure_actions()
	RenderingServer.set_default_clear_color(Palette.BACKGROUND)
	camera = Camera2D.new()
	add_child(camera)
	background = Background.new()
	background.camera = camera
	add_child(background)
	view = WorldView.new()
	view.debug_hitboxes = args.has("--hitbox")
	add_child(view)
	hud = Hud.new()
	add_child(hud)
	sfx = Sfx.new()
	add_child(sfx)
	tuning_panel = TuningPanel.new()
	add_child(tuning_panel)
	tuning_panel.follow_character(player_char)
	loadout_panel = LoadoutPanel.new()
	loadout_panel.loadout_applied.connect(_on_loadout_applied)
	add_child(loadout_panel)
	loadout_panel.set_character(player_char)

	lobby_ui = LobbyUi.new()
	lobby_ui.team_picked.connect(func(t: int): net.request_team(t))
	lobby_ui.map_picked.connect(func(i: int): net.request_map(i))
	lobby_ui.mode_picked.connect(func(i: int): net.request_mode(i))
	lobby_ui.loadout_requested.connect(func(): loadout_panel.toggle())
	lobby_ui.start_requested.connect(func(): net.request_start_match())
	lobby_ui.rematch_requested.connect(func(): net.request_start_match())
	lobby_ui.shuffle_rematch_requested.connect(func(): net.request_shuffle_and_rematch())
	lobby_ui.return_lobby_requested.connect(func(): net.request_return_lobby())
	lobby_ui.leave_requested.connect(_return_to_menu)
	add_child(lobby_ui)

	menu_ui = MenuUi.new()
	menu_ui.solo_requested.connect(_start_solo)
	menu_ui.host_requested.connect(_start_host)
	menu_ui.join_requested.connect(_start_join)
	add_child(menu_ui)

	touch_controls = TouchControls.new()
	add_child(touch_controls)

	ferman_ui = FermanUi.new()
	ferman_ui.ferman_chosen.connect(_on_ferman_chosen)
	add_child(ferman_ui)

	_new_offline_match()
	if cli_host:
		_start_host(cli_name, cli_port, cli_code)
	elif cli_join != "":
		_start_join(cli_name, cli_join, cli_code)
	elif cli_solo or demo_attacks > 0:
		menu_ui.hide_menu()
	else:
		menu_ui.show_menu()


func _start_solo(_pname := "") -> void:
	net.leave()
	lobby_ui.hide_all()
	menu_ui.hide_menu()
	local_id = PLAYER_ID
	_new_offline_match()


func _start_host(pname: String, port: int, fixed_code := "") -> void:
	var err := net.host_room(port, pname, map_index, fixed_code)
	if err != OK:
		menu_ui.show_menu()
		menu_ui.set_status("Port %d açılamadı (hata %d). Başka port deneyin." % [port, err], true)
		return
	menu_ui.hide_menu()
	hud.notify("Oda açıldı! Kod: %s (Port %d)" % [net.room.code, port], Color("#fde047"))


func _start_join(pname: String, url: String, code: String) -> void:
	var err := net.join_room(url, code, pname)
	if err != OK:
		menu_ui.set_status("Bağlantı başlatılamadı (hata %d)" % err, true)
		return
	menu_ui.set_status("Sunucuya bağlanılıyor...")


func _return_to_menu() -> void:
	net.leave()
	lobby_ui.hide_all()
	local_id = PLAYER_ID
	_new_offline_match()
	menu_ui.show_menu()


func _on_room_updated(room: NetRoom) -> void:
	if dedicated_mode:
		return
	if menu_ui.is_open() and net.is_networked() and room.players.has(net.local_id):
		menu_ui.hide_menu()
	lobby_ui.sync(room, net.local_id, net.is_networked())
	var names := {}
	for id in room.players:
		names[id] = room.players[id].name
	if hud:
		hud.set_lobby_info(names, room.state == NetRoom.STATE_LOBBY)


func _on_net_world_rebuilt(w: World, my_id: int) -> void:
	if dedicated_mode:
		return
	world = w
	local_id = my_id
	interp = RenderInterp.new()
	interp.capture(world)
	view.setup(world, interp, local_id)
	var names := {}
	for id in net.room.players:
		names[id] = net.room.players[id].name
	hud.setup(world, local_id, names, net.room.state == NetRoom.STATE_LOBBY)
	if touch_controls:
		touch_controls.setup(world, local_id)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = world.map.width * Tuning.TILE
	camera.limit_bottom = world.map.height * Tuning.TILE
	if world.fighters.has(local_id):
		camera.position = world.fighters[local_id].center()
		camera.reset_smoothing()
	menu_ui.hide_menu()
	lobby_ui.sync(net.room, local_id, net.is_networked())


func _on_net_status(text: String) -> void:
	if not dedicated_mode and menu_ui.is_open():
		menu_ui.set_status(text)


func _on_net_disconnected(reason: String) -> void:
	if dedicated_mode:
		return
	lobby_ui.hide_all()
	local_id = PLAYER_ID
	_new_offline_match()
	menu_ui.show_menu()
	menu_ui.set_status(reason, true)


func _new_offline_match() -> void:
	var map := MapData.load_file(MAPS[map_index % MAPS.size()])
	world = World.new(map, mode_index)
	if ferman_ui:
		ferman_ui.hide_offer()
	var lo: Array[StringName] = loadout_panel.loadout_for(player_char) if loadout_panel else CharacterDefs.default_loadout(player_char)
	world.add_fighter(PLAYER_ID, PLAYER_TEAM, player_char, lo)
	for id in DUMMIES:
		world.add_fighter(id, 1, DUMMIES[id])
	interp = RenderInterp.new()
	interp.capture(world)
	view.setup(world, interp, PLAYER_ID)
	hud.setup(world, PLAYER_ID)
	if touch_controls:
		touch_controls.setup(world, PLAYER_ID)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = map.width * Tuning.TILE
	camera.limit_bottom = map.height * Tuning.TILE
	camera.position = world.fighters[PLAYER_ID].center()
	camera.reset_smoothing()


func _unhandled_input(event: InputEvent) -> void:
	if dedicated_mode or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if menu_ui.is_open():
		return
	if event.physical_keycode == KEY_TAB:
		loadout_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_ESCAPE:
		if loadout_panel.is_open():
			loadout_panel.toggle()
		elif not net.is_networked():
			menu_ui.show_menu()
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_F4:
		view.debug_hitboxes = not view.debug_hitboxes
	elif event.physical_keycode == KEY_F9:
		touch_controls.toggle()
		hud.notify("Dokunmatik arayüz açık" if touch_controls.enabled else "Dokunmatik arayüz kapalı")
	elif event.physical_keycode == KEY_M:
		var muted := not AudioServer.is_bus_mute(0)
		AudioServer.set_bus_mute(0, muted)
		hud.notify("Ses kapalı" if muted else "Ses açık")
	elif not net.is_networked():
		if event.physical_keycode == KEY_R:
			_new_offline_match()
		elif event.physical_keycode == KEY_F6:
			dummy_mode = (dummy_mode + 1) % BOT_MODE_NAMES.size()
			hud.notify(BOT_MODE_NAMES[dummy_mode])
		elif event.physical_keycode == KEY_F7:
			map_index = (map_index + 1) % MAPS.size()
			_new_offline_match()
			var mname: String = world.map.map_name if world.map.map_name != "" else String(MAPS[map_index]).get_file().get_basename()
			hud.notify("Harita: %s" % mname, Color("#fde68a"))
		elif event.physical_keycode == KEY_F10:
			mode_index = (mode_index + 1) % CtfRules.MODE_NAMES.size()
			_new_offline_match()
			hud.notify("Mod: %s" % CtfRules.MODE_NAMES[mode_index], Color("#fde047"))
		elif event.physical_keycode == KEY_F11:
			_offer_ferman_to_local()
		elif event.physical_keycode == KEY_F8:
			if world.ctf.halftime_enabled and not world.ctf.sides_swapped:
				world.ctf.time_left = minf(world.ctf.time_left, Tuning.MATCH_TIME * 0.5)
				world.ctf.trigger_halftime(world)
				hud.consume_events()
				sfx.consume_events(world)
				interp.capture(world)
				view.consume_events()
				camera.position = world.fighters[PLAYER_ID].center()
				camera.reset_smoothing()
			else:
				hud.notify("Bu haritada devre arası zaten geçti veya kapalı")
		elif CHAR_KEYS.has(event.physical_keycode):
			_switch_character(CHAR_KEYS[event.physical_keycode])
	elif CHAR_KEYS.has(event.physical_keycode) and net.room.state == NetRoom.STATE_LOBBY:
		var cid: StringName = CHAR_KEYS[event.physical_keycode]
		var lo := loadout_panel.loadout_for(cid)
		player_char = cid
		loadout_panel.set_character(cid)
		tuning_panel.follow_character(cid)
		net.request_loadout(cid, lo[0], lo[1])


func _offer_ferman_to_local() -> void:
	if ferman_ui == null or world == null or not world.fighters.has(local_id):
		return
	var me: Fighter = world.fighters[local_id]
	var choices := FermanDefs.draw_choices(me.fermans, world.tick + local_id * 97, 3)
	if not choices.is_empty():
		ferman_ui.offer(choices)


func _on_ferman_chosen(ferman_id: StringName) -> void:
	var info := FermanDefs.get_info(ferman_id)
	if net.is_networked():
		net.request_pick_ferman(ferman_id)
	elif world != null and world.fighters.has(local_id):
		(world.fighters[local_id] as Fighter).add_ferman(ferman_id)
	hud.notify("Ferman alındı: %s!" % info.name, Color(String(info.color)))


func _on_loadout_applied(char_id: StringName, slot1: StringName, slot2: StringName) -> void:
	player_char = char_id
	if tuning_panel:
		tuning_panel.follow_character(char_id)
	if net.is_networked():
		net.request_loadout(char_id, slot1, slot2)
		return
	var me: Fighter = world.fighters.get(PLAYER_ID)
	if me != null and me.char_id == char_id:
		me.set_loadout(slot1, slot2)
		me.special_cd = 0.0
		me.special2_cd = 0.0
		hud.notify("%s · %s + %s" % [me.def.name, CharacterDefs.ability_info(slot1).name, CharacterDefs.ability_info(slot2).name])
	else:
		_switch_character(char_id, [slot1, slot2])


func _switch_character(char_id: StringName, custom_loadout: Array = []) -> void:
	player_char = char_id
	var old: Fighter = world.fighters[PLAYER_ID]
	if old.carrying != -1:
		world.ctf.on_fighter_died(world, old)
	world.fighters.erase(PLAYER_ID)
	var lo: Array = custom_loadout if not custom_loadout.is_empty() else (loadout_panel.loadout_for(char_id) if loadout_panel else CharacterDefs.default_loadout(char_id))
	world.add_fighter(PLAYER_ID, PLAYER_TEAM, char_id, lo)
	if tuning_panel:
		tuning_panel.follow_character(char_id)
	if loadout_panel:
		loadout_panel.set_character(char_id)


func _physics_process(_delta: float) -> void:
	if dedicated_mode:
		net.step_network(InputFrame.empty())
		return
	var ui_blocking := menu_ui.is_open() or loadout_panel.is_open()
	var me: Fighter = world.fighters.get(local_id) if world != null else null
	var frame := InputFrame.empty()
	if not ui_blocking and me != null:
		if touch_controls != null and touch_controls.enabled and touch_controls.is_active_input():
			frame = touch_controls.sample(world, me)
		else:
			frame = keyboard.sample(get_global_mouse_position(), me.center())
			if touch_controls != null and touch_controls.enabled:
				var tf := touch_controls.sample(world, me)
				frame.jump = frame.jump or tf.jump
				frame.dash = frame.dash or tf.dash
				frame.attack = frame.attack or tf.attack
				frame.special = frame.special or tf.special
				frame.special2 = frame.special2 or tf.special2
				if tf.move.length() > 0.1:
					frame.move = tf.move
	if get_viewport().gui_get_hovered_control() != null:
		frame.attack = false
		frame.special = false
		frame.special2 = false
	if demo_attacks > 0 and not net.is_networked():
		_demo_time += 1.0 / Tuning.TICK_RATE
		if _demo_fired < demo_attacks and _demo_time >= DEMO_START + _demo_fired * DEMO_INTERVAL:
			frame.attack = not demo_special
			frame.special = demo_special
			frame.aim = demo_aim
			_demo_fired += 1

	var events: Array[Dictionary] = []
	if net.is_networked():
		events = net.step_network(frame)
		if world == null:
			return
		world.events = events
	else:
		var inputs := {PLAYER_ID: frame}
		if not menu_ui.is_open():
			if dummy_mode == 1:
				for id in DUMMIES:
					inputs[id] = _dummy_input(id)
			elif dummy_mode == 2:
				for id in DUMMIES:
					inputs[id] = _combat_bot_input(id)
		world.step(inputs)
		events = world.events

	var swapped := false
	for ev in events:
		if ev.type == "halftime":
			swapped = true
		elif ev.type == "ferman_offer":
			_offer_ferman_to_local()
	hud.consume_events()
	sfx.consume_events(world)
	interp.capture(world)
	view.consume_events()
	if swapped and world.fighters.has(local_id):
		camera.position = world.fighters[local_id].center()
		camera.reset_smoothing()


func _dummy_input(id: int) -> InputFrame:
	var fr := InputFrame.new()
	var t := world.tick / float(Tuning.TICK_RATE) + id * 0.73
	fr.move = Vector2(1.0 if fmod(t, DUMMY_PATROL_PERIOD * 2.0) < DUMMY_PATROL_PERIOD else -1.0, 0.0)
	var tick := world.tick + id * 17
	fr.jump = tick % roundi(DUMMY_JUMP_EVERY * Tuning.TICK_RATE) == 0
	fr.dash = tick % roundi(DUMMY_DASH_EVERY * Tuning.TICK_RATE) == 0
	fr.aim = Vector2(fr.move.x, 0.0)
	return fr


func _combat_bot_input(id: int) -> InputFrame:
	var fr := InputFrame.new()
	var bot: Fighter = world.fighters.get(id)
	var target: Fighter = world.fighters.get(PLAYER_ID)
	if bot == null or not bot.alive or target == null or not target.alive:
		return fr
	var diff := target.center() - bot.center()
	var dist := diff.length()
	var dir := diff.normalized() if dist > 1.0 else Vector2(-1, 0)
	var tick := world.tick + id * 23
	fr.aim = dir

	var ideal_dist := 110.0 if bot.char_id == &"blade" else (175.0 if bot.char_id == &"chain" else 360.0)
	if dist > ideal_dist + 30.0:
		fr.move.x = signf(diff.x)
	elif dist < ideal_dist - 60.0 and bot.char_id == &"earth":
		fr.move.x = -signf(diff.x)
	elif absf(diff.x) > 18.0:
		fr.move.x = signf(diff.x)

	if (diff.y < -95.0 and tick % 28 == 0) or (tick % 95 == 0 and dist < 420.0):
		fr.jump = true
	if bot.dash_ready:
		if target.attack_phase == Combat.PHASE_WINDUP and dist < 210.0 and tick % 18 == 0:
			fr.dash = true
			fr.move = Vector2(-signf(diff.x), -0.4).normalized()
		elif dist > 320.0 and dist < 540.0 and tick % 90 == 0:
			fr.dash = true
			fr.move = dir
	if bot.char_id == &"earth":
		if dist < 580.0 and bot.attack_cd <= 0.0 and tick % 24 == 0:
			fr.attack = true
		elif dist < 290.0 and bot.special2_cd <= 0.0 and tick % 40 == 0:
			fr.special2 = true
		elif dist < 230.0 and bot.special_cd <= 0.0 and tick % 55 == 0:
			fr.special = true
	else:
		var melee_r := 150.0 if bot.char_id == &"blade" else 210.0
		if dist <= melee_r and tick % 14 == 0:
			fr.attack = true
		elif dist <= 180.0 and bot.special2_cd <= 0.0 and tick % 35 == 0:
			fr.special2 = true
		elif dist > 150.0 and dist < 460.0 and bot.special_cd <= 0.0 and tick % 45 == 0:
			fr.special = true
	return fr


func _process(delta: float) -> void:
	if dedicated_mode or world == null:
		return
	var alpha := Engine.get_physics_interpolation_fraction()
	view.alpha = alpha
	view.advance(delta)
	if world.fighters.has(local_id):
		var feet := interp.pos_of("f%d" % local_id, alpha)
		camera.position = feet - Vector2(0, world.fighters[local_id].size().y * 0.5) + view.shake_offset
