extends Node2D
## Yerel oynanabilir prototip: oyuncu (id 1, mavi) + üç eğitim kuklası (id 11-13, kırmızı).
## F1/F2/F3 karakter değiştirir, R maçı sıfırlar, F4 vuruş alanı katmanını açar/kapar
## (komut satırı: `-- --hitbox` ile açık başlar; `-- --char=blade` oyuncu karakteriyle başlar).

const MAP_PATH := "res://maps/arena_02.txt"
const PLAYER_ID := 1
const PLAYER_TEAM := 0
const DUMMIES := {11: &"chain", 12: &"earth", 13: &"blade"}
const DEMO_START := 1.0  ## --demo-attack: ilk saldırı zamanı (sn)
const DEMO_INTERVAL := 0.3  ## --demo-attack: saldırılar arası (sn)
const CHAR_KEYS := {KEY_F1: &"chain", KEY_F2: &"earth", KEY_F3: &"blade"}

var world: World
var interp := RenderInterp.new()
var keyboard := KeyboardInput.new()
var background: Background
var view: WorldView
var hud: Hud
var camera: Camera2D
var player_char: StringName = &"chain"
var demo_attacks := 0  ## `--demo-attack[=N]`: oyuncu ~1 sn sonra N kez (varsayılan 1) saldırır (ekran görüntüsü için)
var demo_special := false  ## `--demo-special`: demo saldırısı yerine özel yetenek (atılma vb.)
var demo_aim := Vector2.RIGHT  ## `--demo-aim=left|right|up|down`
var _demo_time := 0.0
var _demo_fired := 0


func _ready() -> void:
	Engine.physics_ticks_per_second = Tuning.TICK_RATE  # sim adımı ile fizik tiki aynı kalsın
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
	_new_match()


func _new_match() -> void:
	var map := MapData.load_file(MAP_PATH)
	world = World.new(map)
	world.add_fighter(PLAYER_ID, PLAYER_TEAM, player_char)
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
	if event.physical_keycode == KEY_R:
		_new_match()
	elif event.physical_keycode == KEY_F4:
		view.debug_hitboxes = not view.debug_hitboxes
	elif CHAR_KEYS.has(event.physical_keycode):
		_switch_character(CHAR_KEYS[event.physical_keycode])


## Oyuncuyu yeni karakterle değiştirir; yeni dövüşçü bir doğma noktasında yeniden doğar.
func _switch_character(char_id: StringName) -> void:
	player_char = char_id
	var old: Fighter = world.fighters[PLAYER_ID]
	if old.carrying != -1:
		world.ctf.on_fighter_died(world, old)  # taşıdığı bayrak düşsün
	world.fighters.erase(PLAYER_ID)
	world.add_fighter(PLAYER_ID, PLAYER_TEAM, char_id)


func _physics_process(_delta: float) -> void:
	var me: Fighter = world.fighters[PLAYER_ID]
	var frame := keyboard.sample(get_global_mouse_position(), me.center())
	if demo_attacks > 0:
		_demo_time += 1.0 / Tuning.TICK_RATE
		if _demo_fired < demo_attacks and _demo_time >= DEMO_START + _demo_fired * DEMO_INTERVAL:
			frame.attack = not demo_special
			frame.special = demo_special
			frame.aim = demo_aim
			_demo_fired += 1
	world.step({PLAYER_ID: frame})
	interp.capture(world)
	view.consume_events()


func _process(delta: float) -> void:
	var alpha := Engine.get_physics_interpolation_fraction()
	view.alpha = alpha
	view.advance(delta)
	var feet := interp.pos_of("f%d" % PLAYER_ID, alpha)
	camera.position = feet - Vector2(0, world.fighters[PLAYER_ID].size().y * 0.5) + view.shake_offset
