class_name TouchControls
extends CanvasLayer
## Çoklu dokunmatik mobil kontroller (InputEventScreenTouch / ScreenDrag; her parmak başladığı kontrole kilitli).
## Sol yarım: parmağın değdiği yerde beliren yüzen joystick (%12 yeniden ölçeklemeli ölü bölge).
## Sağ yarım: 5 buton (Saldırı, Zıpla, Dash, Özel 1, Özel 2) + Özel tuşlarda Brawl Stars sürükle-nişan!
## Masaüstünde test için F9 ile açılıp kapatılabilir.

const STICK_RADIUS := 68.0
const STICK_DEADZONE := 0.12
const DRAG_AIM_THRESHOLD := 15.0  ## bu mesafeden fazla sürüklenince elle nişan açılır
const CANCEL_RADIUS := 12.0       ## parmak merkeze geri çekilirse özel yetenek iptal olur
const HIT_PAD := 1.24             ## dokunma alanı görselden %24 büyük (Apple HIG / Android)
const IDLE_ALPHA := 0.44
const ACTIVE_ALPHA := 0.86

var enabled := false
var aim_assist_strength := 1.0  ## 0.0 kapalı, 0.5 düşük, 1.0 standart
var button_scale := 1.0
var _mode := 0  ## 0: Otomatik, 1: Açık, 2: Kapalı

var _canvas := Control.new()
var _font: Font = ThemeDB.fallback_font
var _world: World
var _player_id := 1

# Sol joystick durumu
var _stick_finger := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _stick_vec := Vector2.ZERO

# Sağ butonlar: id -> {center, radius, label, color, draggable}
var _buttons := {}
var _btn_fingers := {}  ## finger_idx -> {id, start, cur, dragging}

# Tek karelik tetiklenen basışlar (sample() sonrası temizlenir)
var _queued_jump := false
var _queued_dash := false
var _queued_attack := false
var _queued_s1 := false
var _queued_s2 := false
var _queued_aim := Vector2.ZERO
var _queued_manual := false


func _ready() -> void:
	layer = 14
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_controls)
	add_child(_canvas)
	apply_mode(_mode)


static func _auto_detect_touch() -> bool:
	return DisplayServer.is_touchscreen_available() or Palette.is_touch_device()


func apply_mode(mode: int) -> void:
	_mode = mode
	match mode:
		1:
			set_enabled(true)
		2:
			set_enabled(false)
		_:
			set_enabled(_auto_detect_touch())


func setup(world: World, player_id: int) -> void:
	_world = world
	_player_id = player_id


func set_enabled(v: bool) -> void:
	enabled = v
	_canvas.visible = v
	if not v:
		_reset_state()


func toggle() -> void:
	set_enabled(not enabled)


func _reset_state() -> void:
	_stick_finger = -1
	_stick_vec = Vector2.ZERO
	_btn_fingers.clear()
	_queued_jump = false
	_queued_dash = false
	_queued_attack = false
	_queued_s1 = false
	_queued_s2 = false


func _process(_delta: float) -> void:
	if not enabled:
		return
	_layout_buttons(_canvas.size)
	_canvas.queue_redraw()


## Sağ başparmak yayı: Saldırı merkezde, Zıpla/Dash/Özel 1/Özel 2 etrafında.
func _layout_buttons(vp: Vector2) -> void:
	var s := clampf(button_scale, 0.85, 1.15)
	var pad_x := maxf(34.0, vp.x * 0.03)
	var pad_y := maxf(30.0, vp.y * 0.05)
	var ax := vp.x - pad_x - 66.0 * s
	var ay := vp.y - pad_y - 68.0 * s
	_buttons = {
		"attack": {"center": Vector2(ax, ay), "radius": 40.0 * s, "label": "VUR", "color": Color("#f87171"), "draggable": false},
		"jump": {"center": Vector2(ax - 102.0 * s, ay + 14.0 * s), "radius": 34.0 * s, "label": "ZIPLA", "color": Color("#4ade80"), "draggable": false},
		"dash": {"center": Vector2(ax - 108.0 * s, ay - 76.0 * s), "radius": 30.0 * s, "label": "DASH", "color": Color("#facc15"), "draggable": false},
		"special": {"center": Vector2(ax - 34.0 * s, ay - 108.0 * s), "radius": 33.0 * s, "label": "ÖZEL 1", "color": Color("#a78bfa"), "draggable": true},
		"special2": {"center": Vector2(ax + 44.0 * s, ay - 96.0 * s), "radius": 33.0 * s, "label": "ÖZEL 2", "color": Color("#38bdf8"), "draggable": true},
	}


## Ölü bölge yeniden ölçekleme: [DEADZONE..1] -> [0..1] (ani sıçrama olmadan).
static func rescale_stick(delta: Vector2, radius := STICK_RADIUS, deadzone := STICK_DEADZONE) -> Vector2:
	var mag := delta.length() / maxf(radius, 1.0)
	if mag <= deadzone:
		return Vector2.ZERO
	var scaled := clampf((mag - deadzone) / (1.0 - deadzone), 0.0, 1.0)
	return delta.normalized() * scaled


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		_on_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_on_drag(event as InputEventScreenDrag)


func _on_touch(ev: InputEventScreenTouch) -> void:
	var vp := _canvas.size
	if _buttons.is_empty():
		_layout_buttons(vp)
	var idx := ev.index
	var pos := ev.position
	if ev.pressed:
		# Sağ taraftaki butonları kontrol et (her parmak ilk değdiği butona kilitlenir)
		var hit_id := _hit_button(pos)
		if hit_id != "":
			var btn: Dictionary = _buttons[hit_id]
			_btn_fingers[idx] = {"id": hit_id, "start": btn.center, "cur": pos, "dragging": false}
			if not btn.draggable:
				_trigger_button(hit_id, Vector2.ZERO, false)
			return
		# Sol yarımda boş alana dokunma: yüzen joystick!
		if pos.x < vp.x * 0.52 and _stick_finger == -1:
			_stick_finger = idx
			_stick_origin = pos
			_stick_pos = pos
			_stick_vec = Vector2.ZERO
	else:
		if idx == _stick_finger:
			_stick_finger = -1
			_stick_vec = Vector2.ZERO
		elif _btn_fingers.has(idx):
			var info: Dictionary = _btn_fingers[idx]
			_btn_fingers.erase(idx)
			var btn: Dictionary = _buttons[info.id]
			if btn.draggable:
				var d: Vector2 = info.cur - info.start
				if info.dragging:
					# Merkeze geri çekilmediyse sürüklenen yöne fırlat; merkeze çekildiyse iptal!
					if d.length() >= CANCEL_RADIUS:
						_trigger_button(info.id, d.normalized(), true)
				else:
					_trigger_button(info.id, Vector2.ZERO, false)


func _on_drag(ev: InputEventScreenDrag) -> void:
	var idx := ev.index
	if idx == _stick_finger:
		var d := ev.position - _stick_origin
		if d.length() > STICK_RADIUS:
			d = d.normalized() * STICK_RADIUS
		_stick_pos = _stick_origin + d
		_stick_vec = rescale_stick(d)
	elif _btn_fingers.has(idx):
		var info: Dictionary = _btn_fingers[idx]
		info.cur = ev.position
		if (_buttons[info.id] as Dictionary).draggable and (info.cur - info.start).length() >= DRAG_AIM_THRESHOLD:
			info.dragging = true


func _hit_button(pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for id in _buttons:
		var b: Dictionary = _buttons[id]
		var d := pos.distance_to(b.center)
		if d <= float(b.radius) * HIT_PAD and d < best_d:
			best_d = d
			best = id
	return best


func _trigger_button(id: String, drag_dir: Vector2, manual: bool) -> void:
	match id:
		"jump": _queued_jump = true
		"dash": _queued_dash = true
		"attack":
			_queued_attack = true
			_queued_aim = Vector2.ZERO
			_queued_manual = false
		"special":
			_queued_s1 = true
			_queued_aim = drag_dir
			_queued_manual = manual
		"special2":
			_queued_s2 = true
			_queued_aim = drag_dir
			_queued_manual = manual


func is_active_input() -> bool:
	return _stick_finger != -1 or not _btn_fingers.is_empty() or _queued_jump or _queued_dash or _queued_attack or _queued_s1 or _queued_s2


## Dokunmatik girdileri InputFrame'e çevirir ve saldırı/özel yeteneklere nişan yardımı uygular.
func sample(world: World, me: Fighter) -> InputFrame:
	var f := InputFrame.new()
	f.move = _stick_vec
	f.jump = _queued_jump
	f.dash = _queued_dash
	f.attack = _queued_attack
	f.special = _queued_s1
	f.special2 = _queued_s2

	var raw_aim := _queued_aim if _queued_manual else (_stick_vec if _stick_vec.length() > 0.1 else Vector2(me.facing if me != null else 1, 0))
	if me != null and (f.attack or f.special or f.special2):
		var reach := _assist_range(me, f)
		f.aim = AimAssist.adjust(world, me, raw_aim, _stick_vec.length() > 0.1, reach, _queued_manual, aim_assist_strength)
	else:
		f.aim = raw_aim.normalized() if raw_aim.length() > 0.1 else Vector2.ZERO

	_queued_jump = false
	_queued_dash = false
	_queued_attack = false
	_queued_s1 = false
	_queued_s2 = false
	_queued_aim = Vector2.ZERO
	_queued_manual = false
	return f


static func _assist_range(me: Fighter, f: InputFrame) -> float:
	if f.attack:
		if me.char_id == &"earth":
			return float(me.def.get("rock_range", 800.0))
		if me.char_id == &"chain":
			return float(me.def.get("swing_range", 210.0))
		return float(me.def.get("combo_range", 130.0)) + me.size().x * 0.5
	return 520.0


func _draw_controls() -> void:
	if not enabled:
		return
	var vp := _canvas.size
	if _buttons.is_empty():
		_layout_buttons(vp)

	# Sol joystick (aktifken parmağın altında, değilken sol altta soluk ipucu)
	var base := _stick_origin if _stick_finger != -1 else Vector2(110.0, vp.y - 110.0)
	var knob := _stick_pos if _stick_finger != -1 else base
	var sa := ACTIVE_ALPHA if _stick_finger != -1 else IDLE_ALPHA * 0.7
	_canvas.draw_circle(base, STICK_RADIUS, Color(0.08, 0.08, 0.12, sa * 0.55))
	_canvas.draw_arc(base, STICK_RADIUS, 0.0, TAU, 32, Color(1, 1, 1, sa), 2.5)
	_canvas.draw_circle(knob, 26.0, Color(1, 1, 1, sa * 0.85))

	# Sağ 5 buton + bekleme halkaları + sürükle-nişan önizleme çizgisi
	var me: Fighter = _world.fighters.get(_player_id) if _world != null else null
	for id in _buttons:
		var b: Dictionary = _buttons[id]
		var c: Vector2 = b.center
		var r: float = float(b.radius)
		var col: Color = b.color
		var pressed := false
		var drag_info := {}
		for fidx in _btn_fingers:
			if _btn_fingers[fidx].id == id:
				pressed = true
				drag_info = _btn_fingers[fidx]
				break
		var a := ACTIVE_ALPHA if pressed else IDLE_ALPHA
		_canvas.draw_circle(c, r, Color(0.08, 0.08, 0.12, a * 0.78))
		_canvas.draw_circle(c, r * 0.88, Color(col, a * 0.35))
		_canvas.draw_arc(c, r, 0.0, TAU, 28, Color(col, a), 3.0 if pressed else 2.0)

		var lbl: String = b.label
		if me != null:
			if id == "special":
				lbl = String(CharacterDefs.ability_info(me.special1_id).name).left(8)
				var mx := maxf(CharacterDefs.ability_cooldown(me.def, me.special1_id), 0.01)
				if me.special_cd > 0.0:
					_draw_cd_arc(c, r, 1.0 - me.special_cd / mx, col)
			elif id == "special2":
				lbl = String(CharacterDefs.ability_info(me.special2_id).name).left(8)
				var mx := maxf(CharacterDefs.ability_cooldown(me.def, me.special2_id), 0.01)
				if me.special2_cd > 0.0:
					_draw_cd_arc(c, r, 1.0 - me.special2_cd / mx, col)
			elif id == "dash" and not me.dash_ready:
				var mx := maxf(Tuning.DASH_COOLDOWN, 0.01)
				_draw_cd_arc(c, r, 1.0 - me.dash_cd / mx, col)
		_canvas.draw_string(_font, c + Vector2(-r, 5.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 12, Color(1, 1, 1, minf(a + 0.25, 1.0)))

		# Brawl Stars sürükle-nişan önizleme çizgisi (merkeze çekilince kırmızı "İPTAL")
		if pressed and drag_info.get("dragging", false):
			var d: Vector2 = drag_info.cur - drag_info.start
			var canceled := d.length() < CANCEL_RADIUS
			var line_col := Color("#ef4444") if canceled else Color("#fde047")
			if not canceled:
				_canvas.draw_line(c, c + d.normalized() * 90.0, line_col, 3.5)
				_canvas.draw_circle(c + d.normalized() * 90.0, 6.0, line_col)
			else:
				_canvas.draw_string(_font, c + Vector2(-36, -r - 10), "İPTAL", HORIZONTAL_ALIGNMENT_CENTER, 72.0, 13, line_col)


func _draw_cd_arc(c: Vector2, r: float, ratio: float, col: Color) -> void:
	_canvas.draw_arc(c, r - 4.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(ratio, 0.0, 1.0), 24, Color(col, 0.9), 4.0)
