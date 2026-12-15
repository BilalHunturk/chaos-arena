extends Node2D
## Ana oyun yöneticisi: Hızlı Maç (Botlarla), Serbest Antrenman, Ev Sahibi (Host), İstemci (Join),
## Açık Odalar (LAN/PWA) ve Ekransız Sunucu (Dedicated) modlarının tamamını yönetir.

const MAPS := ["res://maps/arena_04.txt", "res://maps/arena_03.txt", "res://maps/arena_02.txt"]
const PLAYER_ID := 1
const PLAYER_TEAM := 0
const DUMMIES := {11: &"chain", 12: &"earth", 13: &"blade"}
const SOLO_BOT_ID_BASE := 101
const DEMO_START := 1.0
const DEMO_INTERVAL := 0.3
const CHAR_KEYS := {KEY_F1: &"chain", KEY_F2: &"earth", KEY_F3: &"blade", KEY_F4: &"archer"}
const DUMMY_PATROL_PERIOD := 3.0
const DUMMY_JUMP_EVERY := 2.2
const DUMMY_DASH_EVERY := 5.0
const BOT_MODE_NAMES := ["Kuklalar duruyor", "Kuklalar yürüyor", "Savaşçı botlar aktif!"]

var world: World
var interp := RenderInterp.new()
var keyboard := KeyboardInput.new()
var net: NetSession
var lan_discovery := LanDiscovery.new()
var room_browser: RoomBrowser
var settings := SettingsStore.new()
var settings_ui: SettingsUi
var pause_ui: PauseUi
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
var solo_player_name := "Oyuncu"
var map_index := 0
var mode_index := CtfRules.MODE_CTF
var quick_team_size := 3
var training_mode := true
var dummy_mode := 0
var dedicated_mode := false
var demo_attacks := 0
var demo_special := false
var demo_aim := Vector2.RIGHT
var _demo_time := 0.0
var _demo_fired := 0
var _solo_bot_ids: Array[int] = []
var _solo_names := {}
var _pending_initial_loadout := false
var _cli_hitbox := false

var _web_health_http: HTTPRequest
var _web_health_in_flight := false
var _web_create_http: HTTPRequest
var _web_create_in_flight := false
var _web_create_pending_name := "Oyuncu"


func _ready() -> void:
	Engine.physics_ticks_per_second = Tuning.TICK_RATE
	net = NetSession.new()
	net.room_updated.connect(_on_room_updated)
	net.world_rebuilt.connect(_on_net_world_rebuilt)
	net.status_message.connect(_on_net_status)
	net.disconnected.connect(_on_net_disconnected)
	net.loadout_feedback.connect(_on_net_loadout_feedback)
	net.idle_timeout_reached.connect(_on_idle_timeout)
	add_child(net)

	var args := OS.get_cmdline_user_args()
	var cli_server := false
	var cli_host := false
	var cli_join := ""
	var cli_code := ""
	var cli_name := "Oyuncu"
	var cli_port := 7777
	var cli_room_name := ""
	var cli_private := false
	var cli_idle_exit := 0.0
	var cli_solo := false
	for a in args:
		if a == "--server":
			cli_server = true
		elif a == "--host":
			cli_host = true
		elif a == "--solo":
			cli_solo = true
		elif a == "--private":
			cli_private = true
		elif a.begins_with("--join="):
			cli_join = a.substr(7)
		elif a.begins_with("--code="):
			cli_code = a.substr(7)
		elif a.begins_with("--name="):
			cli_name = a.substr(7)
		elif a.begins_with("--port="):
			cli_port = int(a.substr(7))
		elif a.begins_with("--room-name="):
			cli_room_name = a.substr(12)
		elif a.begins_with("--map="):
			map_index = clampi(int(a.substr(6)), 0, MAPS.size() - 1)
		elif a.begins_with("--mode="):
			mode_index = clampi(int(a.substr(7)), CtfRules.MODE_CTF, CtfRules.MODE_KOTH)
		elif a.begins_with("--idle-exit="):
			cli_idle_exit = maxf(float(a.substr(12)), 0.0)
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
		var err := net.start_dedicated(cli_port, map_index, cli_code, cli_room_name, mode_index, cli_private, cli_idle_exit)
		if err != OK:
			push_error("Sunucu başlatılamadı (port %d): %d" % [cli_port, err])
			get_tree().quit(1)
			return
		lan_discovery.start_advertising()
		print("KAOS_SERVER_READY port=%d code=%s" % [net.active_port, net.room.code])
		return

	settings.load_from()
	settings.changed.connect(_apply_settings)

	KeyboardInput.ensure_actions()
	RenderingServer.set_default_clear_color(Palette.BACKGROUND)
	camera = Camera2D.new()
	add_child(camera)
	background = Background.new()
	background.camera = camera
	add_child(background)
	view = WorldView.new()
	_cli_hitbox = args.has("--hitbox")
	view.debug_hitboxes = _cli_hitbox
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
	lobby_ui.fill_bots_toggled.connect(func(enabled: bool): net.request_fill_bots(enabled))
	lobby_ui.loadout_requested.connect(_toggle_loadout_panel)
	lobby_ui.start_requested.connect(func(): net.request_start_match())
	lobby_ui.rematch_requested.connect(func(): net.request_start_match())
	lobby_ui.shuffle_rematch_requested.connect(func(): net.request_shuffle_and_rematch())
	lobby_ui.return_lobby_requested.connect(func(): net.request_return_lobby())
	lobby_ui.leave_requested.connect(_return_to_menu)
	lobby_ui.solo_rematch_requested.connect(_restart_offline_match)
	lobby_ui.solo_next_mode_requested.connect(func():
		mode_index = (mode_index + 1) % CtfRules.MODE_NAMES.size()
		_restart_offline_match()
		hud.notify("Mod: %s" % CtfRules.MODE_NAMES[mode_index], Color("#fde047"))
	)
	add_child(lobby_ui)

	ferman_ui = FermanUi.new()
	ferman_ui.ferman_chosen.connect(_on_ferman_chosen)
	add_child(ferman_ui)

	room_browser = RoomBrowser.new()
	room_browser.rooms_changed.connect(func(rooms: Array):
		if menu_ui != null:
			menu_ui.set_rooms(rooms)
	)
	add_child(room_browser)

	menu_ui = MenuUi.new()
	menu_ui.quick_match_requested.connect(_start_quick_match)
	menu_ui.training_requested.connect(_start_training)
	menu_ui.host_requested.connect(_start_host)
	menu_ui.web_create_room_requested.connect(_start_web_create_room)
	menu_ui.join_requested.connect(_start_join)
	menu_ui.refresh_rooms_requested.connect(func(): room_browser.refresh_now())
	menu_ui.settings_requested.connect(_open_settings_ui)
	menu_ui.loadout_requested.connect(_toggle_loadout_panel)
	add_child(menu_ui)
	menu_ui.set_selected_char(player_char)

	pause_ui = PauseUi.new()
	pause_ui.pause_requested.connect(_open_pause_menu)
	pause_ui.resume_requested.connect(_sync_ferman_pause_state)
	pause_ui.loadout_requested.connect(_toggle_loadout_panel)
	pause_ui.settings_requested.connect(_open_settings_ui)
	pause_ui.restart_requested.connect(_restart_offline_match)
	pause_ui.return_lobby_requested.connect(func(): net.request_return_lobby())
	pause_ui.quit_to_menu_requested.connect(_return_to_menu)
	add_child(pause_ui)

	settings_ui = SettingsUi.new()
	settings_ui.bind_store(settings)
	settings_ui.closed.connect(_sync_ferman_pause_state)
	add_child(settings_ui)

	touch_controls = TouchControls.new()
	add_child(touch_controls)

	_apply_settings()
	solo_player_name = cli_name
	training_mode = true
	dummy_mode = 0
	_build_offline_world(false)

	if cli_host:
		_start_host(cli_name, cli_room_name, map_index, mode_index, cli_private, cli_port, cli_code)
	elif cli_join != "":
		_start_join(cli_name, cli_join, cli_code)
	elif cli_solo or demo_attacks > 0:
		_hide_menu()
	else:
		_show_menu()


func _exit_tree() -> void:
	_cancel_web_create()
	if lan_discovery != null:
		lan_discovery.stop_advertising()
	if room_browser != null:
		room_browser.stop_browsing()


func _apply_settings() -> void:
	settings.apply_audio_and_display()
	if view != null:
		view.shake_scale = settings.screen_shake
		if not settings.dev_mode and not _cli_hitbox:
			view.debug_hitboxes = false
	if hud != null:
		hud.show_minimap = settings.show_minimap
		hud.dev_mode = settings.dev_mode
	if tuning_panel != null:
		tuning_panel.dev_enabled = settings.dev_mode
	if touch_controls != null:
		touch_controls.button_scale = settings.touch_scale
		touch_controls.aim_assist_strength = settings.aim_assist
		touch_controls.apply_mode(settings.touch_mode)


func _show_menu(msg := "", is_error := false) -> void:
	if pause_ui != null:
		pause_ui.close_pause()
		pause_ui.set_hud_visible(false)
	if loadout_panel != null and loadout_panel.is_open():
		loadout_panel.toggle()
	if menu_ui != null:
		menu_ui.show_menu()
		if msg != "":
			menu_ui.set_status(msg, is_error)
	if room_browser != null:
		room_browser.start_browsing()
	if OS.has_feature("web"):
		_check_web_health()
	_sync_swap_ui()
	_sync_ferman_pause_state()


func _hide_menu() -> void:
	if menu_ui != null:
		menu_ui.hide_menu()
	if pause_ui != null:
		pause_ui.set_hud_visible(true)
	if room_browser != null:
		room_browser.stop_browsing()
	_sync_swap_ui()
	_sync_ferman_pause_state()


func _open_settings_ui() -> void:
	if settings_ui != null:
		settings_ui.open()
	_sync_ferman_pause_state()


func _open_pause_menu() -> void:
	if menu_ui.is_open() or settings_ui.is_open():
		return
	if loadout_panel.is_open():
		loadout_panel.toggle()
	var is_net := net.is_networked()
	var is_host_user := net.is_host() or (is_net and net.room.host_id == local_id)
	var in_match := is_net and net.room.state == NetRoom.STATE_MATCH
	pause_ui.open_pause(is_net, is_host_user, in_match)
	_sync_ferman_pause_state()


func _toggle_loadout_panel() -> void:
	if pause_ui != null and pause_ui.is_pause_open():
		pause_ui.close_pause()
	loadout_panel.toggle()
	_sync_swap_ui()
	_sync_ferman_pause_state()


func _start_quick_match(pname: String, map_idx: int, mode_idx: int, team_size: int) -> void:
	_cancel_web_create()
	net.leave()
	lan_discovery.stop_advertising()
	_pending_initial_loadout = false
	lobby_ui.hide_all()
	pause_ui.close_pause()
	_hide_menu()
	local_id = PLAYER_ID
	solo_player_name = pname.strip_edges() if pname.strip_edges() != "" else "Oyuncu"
	map_index = clampi(map_idx, 0, MAPS.size() - 1)
	mode_index = clampi(mode_idx, CtfRules.MODE_CTF, CtfRules.MODE_KOTH)
	quick_team_size = clampi(team_size, 1, 3)
	training_mode = false
	dummy_mode = 2
	_build_offline_world(true)


func _start_training(pname: String) -> void:
	_cancel_web_create()
	net.leave()
	lan_discovery.stop_advertising()
	_pending_initial_loadout = false
	lobby_ui.hide_all()
	pause_ui.close_pause()
	_hide_menu()
	local_id = PLAYER_ID
	solo_player_name = pname.strip_edges() if pname.strip_edges() != "" else "Oyuncu"
	training_mode = true
	dummy_mode = 0
	_build_offline_world(false)


func _start_host(
	pname: String,
	room_name := "",
	map_idx := -1,
	mode_idx := -1,
	is_private := false,
	port := 7777,
	fixed_code := ""
) -> void:
	_cancel_web_create()
	if map_idx >= 0:
		map_index = clampi(map_idx, 0, MAPS.size() - 1)
	if mode_idx >= 0:
		mode_index = clampi(mode_idx, CtfRules.MODE_CTF, CtfRules.MODE_KOTH)
	_pending_initial_loadout = true
	var err := net.host_room(port, pname, map_index, fixed_code, room_name, mode_index, is_private)
	if err != OK:
		_pending_initial_loadout = false
		_show_menu("Port %d açılamadı (hata %d). Başka port deneyin." % [port, err], true)
		return
	lan_discovery.start_advertising()
	_hide_menu()
	hud.notify("Oda açıldı! Kod: %s (Port %d)" % [net.room.code, net.active_port], Color("#fde047"))


func _start_join(pname: String, url: String, code: String) -> void:
	_cancel_web_create()
	var norm_code := NetRoom.normalize_code(code)
	var target_url := url.strip_edges()
	if OS.has_feature("web"):
		target_url = _resolve_web_join_url(target_url, norm_code)
	else:
		if norm_code != "" and (target_url == "" or target_url == MenuUi.DEFAULT_DESKTOP_URL):
			var lan_url := room_browser.resolve_lan_code(norm_code) if room_browser != null else ""
			if lan_url != "":
				target_url = lan_url
	if target_url == "":
		menu_ui.set_status("Sunucu adresi veya yerel ağda aktif oda kodu gerekli.", true)
		return
	lan_discovery.stop_advertising()
	_pending_initial_loadout = true
	var err := net.join_room(target_url, norm_code, pname)
	if err != OK:
		_pending_initial_loadout = false
		menu_ui.set_status("Bağlantı başlatılamadı (hata %d)" % err, true)
		return
	menu_ui.set_status("Sunucuya bağlanılıyor...")


func _return_to_menu() -> void:
	_cancel_web_create()
	net.leave()
	lan_discovery.stop_advertising()
	_pending_initial_loadout = false
	lobby_ui.hide_all()
	local_id = PLAYER_ID
	training_mode = true
	dummy_mode = 0
	_build_offline_world(false)
	_show_menu()


func _on_idle_timeout() -> void:
	lan_discovery.stop_advertising()
	net.leave()
	get_tree().quit(0)


func _on_room_updated(room: NetRoom) -> void:
	if dedicated_mode:
		return
	if menu_ui.is_open() and net.is_networked() and room.players.has(net.local_id):
		_hide_menu()
	lobby_ui.sync(room, net.local_id, net.is_networked())
	if hud:
		hud.set_lobby_info(net.all_fighter_names(), room.state == NetRoom.STATE_LOBBY)
	_sync_swap_ui()


func _on_net_world_rebuilt(w: World, my_id: int) -> void:
	if dedicated_mode:
		return
	world = w
	local_id = my_id
	# istemcide rakipler sunucu geçmişinden yumuşatılarak çizilir (NetInterp); ev sahibi kendi dünyasını çizer
	interp = net.render_interp if net.render_interp != null else RenderInterp.new()
	interp.capture(world)
	view.setup(world, interp, local_id)
	hud.training_mode = false
	hud.setup(world, local_id, net.all_fighter_names(), net.room.state == NetRoom.STATE_LOBBY)
	if ferman_ui:
		ferman_ui.hide_offer()
	if touch_controls:
		touch_controls.setup(world, local_id)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = world.map.width * Tuning.TILE
	camera.limit_bottom = world.map.height * Tuning.TILE
	if world.fighters.has(local_id):
		camera.position = world.fighters[local_id].center()
		camera.reset_smoothing()
	_hide_menu()
	lobby_ui.sync(net.room, local_id, net.is_networked())
	if _pending_initial_loadout:
		_pending_initial_loadout = false
		if net.room.state == NetRoom.STATE_LOBBY and net.room.players.has(local_id):
			var p: Dictionary = net.room.players[local_id]
			var lo := loadout_panel.loadout_for(player_char)
			if p.char_id != player_char or p.slot1 != lo[0] or p.slot2 != lo[1]:
				net.request_loadout(player_char, lo[0], lo[1])
	_sync_swap_ui()


func _on_net_status(text: String) -> void:
	if not dedicated_mode and menu_ui.is_open():
		menu_ui.set_status(text)


func _on_net_disconnected(reason: String) -> void:
	if dedicated_mode:
		return
	lan_discovery.stop_advertising()
	_pending_initial_loadout = false
	lobby_ui.hide_all()
	local_id = PLAYER_ID
	training_mode = true
	dummy_mode = 0
	_build_offline_world(false)
	_show_menu(reason, true)


func _on_net_loadout_feedback(applied: bool, queued: bool, char_id: StringName) -> void:
	if dedicated_mode:
		return
	_notify_loadout_result(applied, queued, char_id)
	_sync_swap_ui()


func _restart_offline_match() -> void:
	if training_mode:
		_build_offline_world(false)
	else:
		dummy_mode = 2
		_build_offline_world(true)


func _build_offline_world(start_countdown: bool) -> void:
	var map := MapData.load_file(MAPS[map_index % MAPS.size()])
	world = World.new(map, mode_index)
	if ferman_ui:
		ferman_ui.hide_offer()
	if lobby_ui:
		lobby_ui.hide_all()
	_solo_bot_ids.clear()
	_solo_names.clear()
	var lo: Array[StringName] = loadout_panel.loadout_for(player_char) if loadout_panel else CharacterDefs.default_loadout(player_char)
	world.add_fighter(PLAYER_ID, PLAYER_TEAM, player_char, lo)
	_solo_names[PLAYER_ID] = solo_player_name

	if training_mode:
		for id in DUMMIES:
			world.add_fighter(id, 1, DUMMIES[id])
			_solo_bot_ids.append(id)
			_solo_names[id] = "Kukla"
	else:
		var next_bot_id := SOLO_BOT_ID_BASE
		var ally_used := {player_char: true}
		for _i in range(quick_team_size - 1):
			var cid := _pick_solo_bot_char(ally_used, next_bot_id)
			ally_used[cid] = true
			world.add_fighter(next_bot_id, PLAYER_TEAM, cid)
			_solo_bot_ids.append(next_bot_id)
			_solo_names[next_bot_id] = "Bot %d" % (next_bot_id - SOLO_BOT_ID_BASE + 1)
			next_bot_id += 1
		var enemy_used := {}
		for _i in range(quick_team_size):
			var cid := _pick_solo_bot_char(enemy_used, next_bot_id)
			enemy_used[cid] = true
			world.add_fighter(next_bot_id, 1 - PLAYER_TEAM, cid)
			_solo_bot_ids.append(next_bot_id)
			_solo_names[next_bot_id] = "Bot %d" % (next_bot_id - SOLO_BOT_ID_BASE + 1)
			next_bot_id += 1
		if start_countdown:
			world.start_countdown()

	interp = RenderInterp.new()
	interp.capture(world)
	view.setup(world, interp, PLAYER_ID)
	hud.training_mode = training_mode
	hud.setup(world, PLAYER_ID, _solo_names, false)
	if touch_controls:
		touch_controls.setup(world, PLAYER_ID)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = map.width * Tuning.TILE
	camera.limit_bottom = map.height * Tuning.TILE
	camera.position = world.fighters[PLAYER_ID].center()
	camera.reset_smoothing()
	_sync_swap_ui()


static func _pick_solo_bot_char(used: Dictionary, seed_idx: int) -> StringName:
	for i in CharacterDefs.IDS.size():
		var cid := CharacterDefs.IDS[(seed_idx + i) % CharacterDefs.IDS.size()]
		if not used.has(cid):
			return cid
	return CharacterDefs.IDS[seed_idx % CharacterDefs.IDS.size()]


func _sync_swap_ui() -> void:
	if dedicated_mode or pause_ui == null or loadout_panel == null:
		return
	if menu_ui != null and menu_ui.is_open():
		pause_ui.sync_swap_badge(0.0, &"", true)
		loadout_panel.set_match_status(0.0, &"", true)
		return
	var allow_anytime := (net.room.state != NetRoom.STATE_MATCH) if net.is_networked() else training_mode
	var me: Fighter = world.fighters.get(local_id) if world != null else null
	var sw := me.swap_window if (me != null and me.alive and me.carrying == -1) else 0.0
	var pending: StringName = me.pending_char_id if me != null else &""
	pause_ui.sync_swap_badge(sw, pending, allow_anytime)
	loadout_panel.set_match_status(sw, pending, allow_anytime)


func _sync_ferman_pause_state() -> void:
	if dedicated_mode or ferman_ui == null:
		return
	var pause_open := pause_ui != null and pause_ui.is_pause_open()
	var settings_open := settings_ui != null and settings_ui.is_open()
	var menu_open := menu_ui != null and menu_ui.is_open()
	var loadout_open := loadout_panel != null and loadout_panel.is_open()
	var solo_paused := (not net.is_networked()) and (pause_open or settings_open)
	var ui_blocking := menu_open or loadout_open or pause_open or settings_open
	ferman_ui.set_process(not solo_paused)
	ferman_ui.set_process_unhandled_input(not solo_paused and not ui_blocking)


func _unhandled_input(event: InputEvent) -> void:
	if dedicated_mode or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if settings_ui.is_open():
		return
	if menu_ui.is_open():
		if loadout_panel.is_open() and (event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_TAB):
			loadout_panel.toggle()
			_sync_ferman_pause_state()
			get_viewport().set_input_as_handled()
		return
	if event.physical_keycode == KEY_ESCAPE:
		if loadout_panel.is_open():
			loadout_panel.toggle()
			_sync_ferman_pause_state()
		elif pause_ui.is_pause_open():
			pause_ui.close_pause()
			_sync_ferman_pause_state()
		else:
			_open_pause_menu()
		get_viewport().set_input_as_handled()
		return
	if event.physical_keycode == KEY_TAB:
		_toggle_loadout_panel()
		get_viewport().set_input_as_handled()
		return
	if pause_ui.is_pause_open():
		return
	if event.physical_keycode == KEY_M:
		settings.muted = not settings.muted
		settings.save_to()
		settings.changed.emit()
		hud.notify("Ses kapalı" if settings.muted else "Ses açık")
	elif event.physical_keycode == KEY_F8:
		if settings.dev_mode:
			view.debug_hitboxes = not view.debug_hitboxes
			hud.notify("Vuruş alanları açık" if view.debug_hitboxes else "Vuruş alanları kapalı")
	elif CHAR_KEYS.has(event.physical_keycode):
		_switch_character(CHAR_KEYS[event.physical_keycode])
	elif not net.is_networked():
		if event.physical_keycode == KEY_R:
			_restart_offline_match()
		elif training_mode or settings.dev_mode:
			if event.physical_keycode == KEY_F6:
				dummy_mode = (dummy_mode + 1) % BOT_MODE_NAMES.size()
				hud.notify(BOT_MODE_NAMES[dummy_mode])
			elif event.physical_keycode == KEY_F7:
				map_index = (map_index + 1) % MAPS.size()
				_restart_offline_match()
				var mname: String = world.map.map_name if world.map.map_name != "" else String(MAPS[map_index]).get_file().get_basename()
				hud.notify("Harita: %s" % mname, Color("#fde68a"))
			elif event.physical_keycode == KEY_F9:
				if world.ctf.halftime_enabled and not world.ctf.sides_swapped:
					world.ctf.time_left = minf(world.ctf.time_left, Tuning.MATCH_TIME * 0.5)
					world.ctf.trigger_halftime(world)
					hud.consume_events()
					sfx.consume_events(world)
					interp.capture(world)
					view.consume_events()
					if world.fighters.has(PLAYER_ID):
						camera.position = world.fighters[PLAYER_ID].center()
						camera.reset_smoothing()
				else:
					hud.notify("Bu haritada devre arası zaten geçti veya kapalı")
			elif event.physical_keycode == KEY_F10:
				mode_index = (mode_index + 1) % CtfRules.MODE_NAMES.size()
				_restart_offline_match()
				hud.notify("Mod: %s" % CtfRules.MODE_NAMES[mode_index], Color("#fde047"))
			elif event.physical_keycode == KEY_F11:
				_offer_ferman_to_local()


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
	if sfx:
		sfx.play_ferman_pick()
	hud.notify("Ferman alındı: %s!" % info.name, Color(String(info.color)))


func _on_loadout_applied(char_id: StringName, slot1: StringName, slot2: StringName) -> void:
	player_char = char_id
	if menu_ui:
		menu_ui.set_selected_char(char_id)
	if tuning_panel:
		tuning_panel.follow_character(char_id)
	if menu_ui != null and menu_ui.is_open():
		if world != null and not net.is_networked():
			world.request_fighter_loadout(PLAYER_ID, char_id, slot1, slot2, true)
		return
	if net.is_networked():
		net.request_loadout(char_id, slot1, slot2)
		return
	if world != null:
		var res := world.request_fighter_loadout(PLAYER_ID, char_id, slot1, slot2, training_mode)
		_notify_loadout_result(bool(res.get("applied", false)), bool(res.get("queued", false)), char_id)
		_sync_swap_ui()


func _switch_character(char_id: StringName, custom_loadout: Array = []) -> void:
	player_char = char_id
	if menu_ui:
		menu_ui.set_selected_char(char_id)
	if tuning_panel:
		tuning_panel.follow_character(char_id)
	if loadout_panel:
		loadout_panel.set_character(char_id)
	var lo: Array = custom_loadout if not custom_loadout.is_empty() else (loadout_panel.loadout_for(char_id) if loadout_panel else CharacterDefs.default_loadout(char_id))
	if net.is_networked():
		net.request_loadout(char_id, lo[0], lo[1])
		return
	if world != null:
		var res := world.request_fighter_loadout(PLAYER_ID, char_id, lo[0], lo[1], training_mode)
		_notify_loadout_result(bool(res.get("applied", false)), bool(res.get("queued", false)), char_id)
		_sync_swap_ui()


func _notify_loadout_result(applied: bool, queued: bool, char_id: StringName) -> void:
	if hud == null:
		return
	var cname := String(LoadoutPanel.CHAR_NAMES.get(char_id, String(char_id)))
	if applied:
		var lo := loadout_panel.loadout_for(char_id) if loadout_panel != null else CharacterDefs.default_loadout(char_id)
		hud.notify("%s · %s + %s" % [cname, CharacterDefs.ability_info(lo[0]).name, CharacterDefs.ability_info(lo[1]).name], Color("#86efac"))
	elif queued:
		hud.notify("Bir sonraki doğuşta: %s" % cname, Color("#7dd3fc"))
	else:
		hud.notify("Şu anda karakter değiştirilemiyor.", Color("#fca5a5"))


func _physics_process(delta: float) -> void:
	if dedicated_mode:
		net.step_network(InputFrame.empty())
		lan_discovery.tick_advertise(delta, net.room, net.active_port)
		return
	if net.mode == NetSession.MODE_HOST:
		lan_discovery.tick_advertise(delta, net.room, net.active_port)

	_sync_ferman_pause_state()
	var solo_paused := (not net.is_networked()) and (pause_ui.is_pause_open() or settings_ui.is_open())
	var ui_blocking := menu_ui.is_open() or loadout_panel.is_open() or pause_ui.is_pause_open() or settings_ui.is_open()
	var me: Fighter = world.fighters.get(local_id) if world != null else null
	if (solo_paused or ui_blocking) and touch_controls != null and touch_controls.enabled:
		touch_controls.sample(world, me)
	if solo_paused:
		return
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
				for bid in _solo_bot_ids:
					inputs[bid] = _dummy_input(bid)
			elif dummy_mode == 2:
				for bid in _solo_bot_ids:
					inputs[bid] = BotAi.compute_input(world, bid)
		world.step(inputs)
		events = world.events

	var swapped := false
	for ev in events:
		if ev.type == "halftime":
			swapped = true
		elif ev.type == "ferman_offer":
			var offer_all := bool(ev.get("all", true))
			var offer_team := int(ev.get("team", -1))
			var cur_me: Fighter = world.fighters.get(local_id)
			if cur_me != null and (offer_all or offer_team == -1 or cur_me.team == offer_team):
				_offer_ferman_to_local()
			if not net.is_networked():
				for bid in _solo_bot_ids:
					var bf: Fighter = world.fighters.get(bid)
					if bf != null and (offer_all or offer_team == -1 or bf.team == offer_team):
						var pick := BotAi.pick_ferman_for_bot(bf, world.tick + bid * 71)
						if pick != &"":
							bf.add_ferman(pick)
		elif ev.type == "match_end" and not net.is_networked():
			lobby_ui.sync_solo_post(world, local_id)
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


func _process(delta: float) -> void:
	if dedicated_mode or world == null:
		return
	_sync_swap_ui()
	_sync_ferman_pause_state()
	var solo_paused := (not net.is_networked()) and (pause_ui.is_pause_open() or settings_ui.is_open())
	if solo_paused:
		return
	var alpha := Engine.get_physics_interpolation_fraction()
	view.alpha = alpha
	view.advance(delta)
	if world.fighters.has(local_id):
		var feet := interp.pos_of("f%d" % local_id, alpha)
		camera.position = feet - Vector2(0, world.fighters[local_id].size().y * 0.5) + view.shake_offset


# --- Web / PWA Sunucu API Yardımcıları -----------------------------------

func _web_http_origin() -> String:
	if not OS.has_feature("web"):
		return ""
	var raw: Variant = JavaScriptBridge.eval("window.location.origin || ''")
	return (raw as String).strip_edges().trim_suffix("/") if raw is String else ""


func _web_ws_origin() -> String:
	if not OS.has_feature("web"):
		return ""
	var proto_v: Variant = JavaScriptBridge.eval("window.location.protocol || ''")
	var host_v: Variant = JavaScriptBridge.eval("window.location.host || ''")
	var host := (host_v as String).strip_edges() if host_v is String else ""
	if host == "":
		return ""
	var proto := (proto_v as String).strip_edges() if proto_v is String else ""
	return ("ws://" if proto == "http:" else "wss://") + host


func _resolve_web_join_url(raw_url: String, norm_code: String) -> String:
	var target := raw_url.strip_edges()
	var ws_origin := _web_ws_origin()
	if target == "":
		return (ws_origin + "/ws/" + norm_code) if (norm_code != "" and ws_origin != "") else ""
	if norm_code != "" and not target.contains("/ws/"):
		var stripped := target
		if stripped.begins_with("wss://"):
			stripped = stripped.substr(6)
		elif stripped.begins_with("ws://"):
			stripped = stripped.substr(5)
		stripped = stripped.trim_suffix("/")
		if not stripped.contains("/"):
			return target.trim_suffix("/") + "/ws/" + norm_code
	return target


func _check_web_health() -> void:
	if not OS.has_feature("web") or _web_health_in_flight:
		return
	var origin := _web_http_origin()
	if origin == "":
		menu_ui.set_web_can_create(false)
		return
	if _web_health_http == null:
		_web_health_http = HTTPRequest.new()
		_web_health_http.timeout = 3.0
		add_child(_web_health_http)
		_web_health_http.request_completed.connect(_on_web_health_completed)
	var err := _web_health_http.request(origin + "/api/health")
	if err == OK:
		_web_health_in_flight = true
	else:
		menu_ui.set_web_can_create(false)


func _on_web_health_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_web_health_in_flight = false
	var can_create := false
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200:
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Dictionary:
			can_create = bool(parsed.get("can_create", false))
	if menu_ui != null:
		menu_ui.set_web_can_create(can_create)


func _start_web_create_room(pname: String, room_name: String, map_idx: int, mode_idx: int, is_private: bool) -> void:
	if not OS.has_feature("web"):
		return
	if _web_create_in_flight:
		menu_ui.set_status("Oda oluşturuluyor, lütfen bekleyin...")
		return
	var origin := _web_http_origin()
	if origin == "":
		menu_ui.set_status("Sunucu adresi belirlenemedi.", true)
		return
	if _web_create_http == null:
		_web_create_http = HTTPRequest.new()
		_web_create_http.timeout = 12.0
		add_child(_web_create_http)
		_web_create_http.request_completed.connect(_on_web_create_completed)
	_web_create_pending_name = pname
	var payload := JSON.stringify({
		"name": room_name,
		"host": pname,
		"map_index": clampi(map_idx, 0, MAPS.size() - 1),
		"mode_index": clampi(mode_idx, CtfRules.MODE_CTF, CtfRules.MODE_KOTH),
		"private": is_private,
	})
	var headers := PackedStringArray(["Content-Type: application/json"])
	var err := _web_create_http.request(origin + "/api/rooms/create", headers, HTTPClient.METHOD_POST, payload)
	if err != OK:
		menu_ui.set_status("Oda oluşturma isteği gönderilemedi (hata %d)." % err, true)
		return
	_web_create_in_flight = true
	menu_ui.set_status("Oda sunucusu başlatılıyor...")


func _cancel_web_create() -> void:
	if _web_create_http != null and _web_create_in_flight:
		_web_create_http.cancel_request()
	_web_create_in_flight = false


func _on_web_create_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_web_create_in_flight = false
	if menu_ui == null or not menu_ui.is_open() or net.is_networked():
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	var data: Dictionary = parsed if parsed is Dictionary else {}
	if result != HTTPRequest.RESULT_SUCCESS:
		menu_ui.set_status("Oda sunucusuna ulaşılamadı. Bağlantını kontrol et.", true)
		return
	if response_code != 201:
		var err_msg := String(data.get("error", ""))
		if err_msg == "":
			err_msg = "Oda oluşturulamadı (HTTP %d)." % response_code
		menu_ui.set_status(err_msg, true)
		return
	var code := NetRoom.normalize_code(String(data.get("code", "")))
	var ws_path := String(data.get("ws_path", "")).strip_edges()
	if ws_path == "" and code != "":
		ws_path = "/ws/" + code
	if ws_path != "" and not ws_path.begins_with("/"):
		ws_path = "/" + ws_path
	var ws_origin := _web_ws_origin()
	if code == "" or ws_origin == "":
		menu_ui.set_status("Sunucudan geçersiz oda yanıtı alındı.", true)
		return
	menu_ui.set_status("Oda hazır (%s)! Bağlanılıyor..." % code)
	_start_join(_web_create_pending_name, ws_origin + ws_path, code)
