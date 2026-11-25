extends Node2D
## Yerel oynanabilir prototip: oyuncu (id 1, mavi) + üç eğitim kuklası / bot (id 11-13, kırmızı).
## Tab yetenek seçimi panelini açar/kapar, F1/F2/F3 karakter değiştirir, R maçı sıfırlar,
## F4 vuruş alanı katmanını açar/kapar, F5 ayar panelini açar/kapar,
## F6 kukla modunu değiştirir (Duruyor -> Devriye -> Savaşçı Botlar), M sesi kapatır/açar.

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
var background: Background
var view: WorldView
var hud: Hud
var tuning_panel: TuningPanel
var loadout_panel: LoadoutPanel
var sfx: Sfx
var camera: Camera2D
var player_char: StringName = &"chain"
var map_index := 0  ## F7 ile haritalar arasında geçiş (0: Hisar & Çarşı, 1: Surlar)
var dummy_mode := 0  ## 0: duruyor, 1: yürüyor, 2: savaşçı botlar
var demo_attacks := 0
var demo_special := false
var demo_aim := Vector2.RIGHT
var _demo_time := 0.0
var _demo_fired := 0


func _ready() -> void:
	Engine.physics_ticks_per_second = Tuning.TICK_RATE
	KeyboardInput.ensure_actions()
	RenderingServer.set_default_clear_color(Palette.BACKGROUND)
	camera = Camera2D.new()
	add_child(camera)
	background = Background.new()
	background.camera = camera
	add_child(background)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--char=") and CharacterDefs.IDS.has(StringName(a.substr(7))):
			player_char = StringName(a.substr(7))
	for a in OS.get_cmdline_user_args():
		if a == "--demo-special":
			demo_attacks = maxi(demo_attacks, 1)
			demo_special = true
		elif a == "--demo-attack":
			demo_attacks = 1
		elif a.begins_with("--demo-attack="):
			demo_attacks = int(a.substr(14))
		elif a.begins_with("--demo-aim="):
			demo_aim = {"left": Vector2.LEFT, "up": Vector2.UP, "down": Vector2.DOWN}.get(a.substr(11), Vector2.RIGHT)
	view = WorldView.new()
	view.debug_hitboxes = OS.get_cmdline_user_args().has("--hitbox")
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
	_new_match()


func _new_match() -> void:
	var map := MapData.load_file(MAPS[map_index % MAPS.size()])
	world = World.new(map)
	var lo: Array[StringName] = loadout_panel.loadout_for(player_char) if loadout_panel else CharacterDefs.default_loadout(player_char)
	world.add_fighter(PLAYER_ID, PLAYER_TEAM, player_char, lo)
	for id in DUMMIES:
		world.add_fighter(id, 1, DUMMIES[id])
	interp = RenderInterp.new()
	interp.capture(world)
	view.setup(world, interp, PLAYER_ID)
	hud.setup(world, PLAYER_ID)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = map.width * Tuning.TILE
	camera.limit_bottom = map.height * Tuning.TILE
	camera.position = world.fighters[PLAYER_ID].center()
	camera.reset_smoothing()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_TAB:
		loadout_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_ESCAPE and loadout_panel.is_open():
		loadout_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_R:
		_new_match()
	elif event.physical_keycode == KEY_F4:
		view.debug_hitboxes = not view.debug_hitboxes
	elif event.physical_keycode == KEY_M:
		var muted := not AudioServer.is_bus_mute(0)
		AudioServer.set_bus_mute(0, muted)
		hud.notify("Ses kapalı" if muted else "Ses açık")
	elif event.physical_keycode == KEY_F6:
		dummy_mode = (dummy_mode + 1) % BOT_MODE_NAMES.size()
		hud.notify(BOT_MODE_NAMES[dummy_mode])
	elif event.physical_keycode == KEY_F7:
		map_index = (map_index + 1) % MAPS.size()
		_new_match()
		var mname: String = world.map.map_name if world.map.map_name != "" else String(MAPS[map_index]).get_file().get_basename()
		hud.notify("Harita: %s" % mname, Color("#fde68a"))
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


func _on_loadout_applied(char_id: StringName, slot1: StringName, slot2: StringName) -> void:
	if char_id != player_char:
		_switch_character(char_id, [slot1, slot2])
	else:
		var me: Fighter = world.fighters.get(PLAYER_ID)
		if me != null:
			me.set_loadout(slot1, slot2)
			me.special_cd = 0.0
			me.special2_cd = 0.0
			hud.notify("%s · %s + %s" % [me.def.name, CharacterDefs.ability_info(slot1).name, CharacterDefs.ability_info(slot2).name])


## Oyuncuyu yeni karakterle değiştirir; seçili yetenek dizilimi korunur.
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
	var me: Fighter = world.fighters[PLAYER_ID]
	var frame := InputFrame.empty() if (loadout_panel != null and loadout_panel.is_open()) else keyboard.sample(get_global_mouse_position(), me.center())
	if get_viewport().gui_get_hovered_control() != null:
		frame.attack = false
		frame.special = false
		frame.special2 = false
	if demo_attacks > 0:
		_demo_time += 1.0 / Tuning.TICK_RATE
		if _demo_fired < demo_attacks and _demo_time >= DEMO_START + _demo_fired * DEMO_INTERVAL:
			frame.attack = not demo_special
			frame.special = demo_special
			frame.aim = demo_aim
			_demo_fired += 1
	var inputs := {PLAYER_ID: frame}
	if dummy_mode == 1:
		for id in DUMMIES:
			inputs[id] = _dummy_input(id)
	elif dummy_mode == 2:
		for id in DUMMIES:
			inputs[id] = _combat_bot_input(id)
	world.step(inputs)
	var swapped := false
	for ev in world.events:
		if ev.type == "halftime":
			swapped = true
	hud.consume_events()
	sfx.consume_events(world)
	interp.capture(world)
	view.consume_events()
	if swapped:
		camera.position = world.fighters[PLAYER_ID].center()
		camera.reset_smoothing()


## Devriye kukla girdisi (mod 1): sabit gidip gelme, zıplama ve ara sıra dash.
func _dummy_input(id: int) -> InputFrame:
	var fr := InputFrame.new()
	var t := world.tick / float(Tuning.TICK_RATE) + id * 0.73
	fr.move = Vector2(1.0 if fmod(t, DUMMY_PATROL_PERIOD * 2.0) < DUMMY_PATROL_PERIOD else -1.0, 0.0)
	var tick := world.tick + id * 17
	fr.jump = tick % roundi(DUMMY_JUMP_EVERY * Tuning.TICK_RATE) == 0
	fr.dash = tick % roundi(DUMMY_DASH_EVERY * Tuning.TICK_RATE) == 0
	fr.aim = Vector2(fr.move.x, 0.0)
	return fr


## Savaşçı test botu (mod 2): oyuncuyu kovalar, mesafeye göre temel saldırı, Özel 1, Özel 2 ve dash kullanır.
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

	# Hedef yukarıdaysa veya periyodik olarak zıpla
	if (diff.y < -95.0 and tick % 28 == 0) or (tick % 95 == 0 and dist < 420.0):
		fr.jump = true
	# Kaçış veya yaklaşma dash'i
	if bot.dash_ready:
		if target.attack_phase == Combat.PHASE_WINDUP and dist < 210.0 and tick % 18 == 0:
			fr.dash = true
			fr.move = Vector2(-signf(diff.x), -0.4).normalized()
		elif dist > 320.0 and dist < 540.0 and tick % 90 == 0:
			fr.dash = true
			fr.move = dir
	# Temel saldırı ve 2 özel yetenek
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
	var alpha := Engine.get_physics_interpolation_fraction()
	view.alpha = alpha
	view.advance(delta)
	var feet := interp.pos_of("f%d" % PLAYER_ID, alpha)
	camera.position = feet - Vector2(0, world.fighters[PLAYER_ID].size().y * 0.5) + view.shake_offset
