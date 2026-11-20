class_name Hud
extends CanvasLayer
## Ekran üstü/altı göstergeler. Kendi Control'ünde _draw ile çizer.

const BLUE := Color("#3b82f6")
const RED := Color("#ef4444")
const SPECIAL_CD_KEYS := {&"chain": "hook_cd", &"earth": "wall_cd", &"blade": "lunge_cd"}

var _world: World
var _player_id := 0
var _canvas := Control.new()
const PANEL_RADIUS := 8
const PANEL_PAD := 12.0

var _panel_style := StyleBoxFlat.new()
var _font: Font = ThemeDB.fallback_font


func _ready() -> void:
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	_panel_style.bg_color = Palette.PANEL
	_panel_style.border_color = Palette.PANEL_EDGE
	_panel_style.set_border_width_all(1)
	_panel_style.set_corner_radius_all(PANEL_RADIUS)
	add_child(_canvas)


func setup(world: World, player_id: int) -> void:
	_world = world
	_player_id = player_id


func _process(_delta: float) -> void:
	_canvas.queue_redraw()


## Açık arka planda okunur olsun diye metin/çubukların arkasına koyu yarı saydam panel.
func _panel(rect: Rect2) -> void:
	_canvas.draw_style_box(_panel_style, rect)


func _text(pos: Vector2, text: String, font_size: int, color := Palette.HUD_TEXT, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_canvas.draw_string(_font, pos, text, align, width, font_size, color)


func _bar(pos: Vector2, bar_size: Vector2, ratio: float, color: Color, label: String) -> void:
	_canvas.draw_rect(Rect2(pos, bar_size), Color(0, 0, 0, 0.55))
	_canvas.draw_rect(Rect2(pos, Vector2(bar_size.x * clampf(ratio, 0.0, 1.0), bar_size.y)), color)
	_canvas.draw_rect(Rect2(pos, bar_size), Color(1, 1, 1, 0.5), false, 1.0)
	_text(pos + Vector2(6, bar_size.y - 3), label, int(bar_size.y) - 4, Palette.HUD_TEXT)


func _draw_hud() -> void:
	if _world == null:
		return
	var vp := _canvas.size
	var ctf := _world.ctf

	# üst: skor ve süre (koyu panel üzerinde)
	var top_h := 100.0 if ctf.overtime else 80.0
	_panel(Rect2(vp.x * 0.5 - 170.0, 8.0, 340.0, top_h))
	_text(Vector2(0, 40), "MAVİ %d – %d KIRMIZI" % [ctf.score[0], ctf.score[1]], 28, Palette.HUD_TEXT, vp.x, HORIZONTAL_ALIGNMENT_CENTER)
	var secs := ceili(maxf(ctf.time_left, 0.0))
	var clock := "%d:%02d" % [floori(secs / 60.0), secs % 60]
	_text(Vector2(0, 68), clock, 22, Palette.HUD_TEXT_DIM, vp.x, HORIZONTAL_ALIGNMENT_CENTER)
	if ctf.overtime:
		_text(Vector2(0, 92), "UZATMA", 18, Color("#fbbf24"), vp.x, HORIZONTAL_ALIGNMENT_CENTER)

	# alt: oyuncu durumu
	var me: Fighter = _world.fighters.get(_player_id)
	if me != null:
		var x := 24.0
		var y := 40.0  # sol üst köşe: oyuncuyu (zemin sırası) kapatmasın
		_panel(Rect2(x - PANEL_PAD, y - 30.0, 260.0 + PANEL_PAD * 2.0, 104.0))
		_bar(Vector2(x, y), Vector2(260, 20), float(me.hp) / float(me.def.hp), Color("#4ade80"), "CAN %d" % me.hp)
		var dash_max := Tuning.DASH_COOLDOWN * (Tuning.CARRIER_DASH_CD_MULT if me.carrying >= 0 else 1.0)
		var dash_ratio := 1.0 if me.dash_ready else 1.0 - me.dash_cd / dash_max
		_bar(Vector2(x, y + 28), Vector2(260, 16), dash_ratio, Color("#facc15"), "DASH")
		var cd_max: float = me.def[SPECIAL_CD_KEYS[me.char_id]]
		_bar(Vector2(x, y + 50), Vector2(260, 16), 1.0 - me.special_cd / cd_max, Color("#a78bfa"), "ÖZEL")
		_text(Vector2(x, y - 8), me.def.name, 16, Palette.HUD_TEXT_DIM)
		if not me.alive:
			_panel(Rect2(vp.x * 0.5 - 200.0, vp.y * 0.5 - 40.0, 400.0, 62.0))
			_text(Vector2(0, vp.y * 0.5 + 4.0), "Yeniden doğuluyor: %d" % ceili(me.respawn_timer), 32, Palette.HUD_TEXT, vp.x, HORIZONTAL_ALIGNMENT_CENTER)

	# maç sonu
	if ctf.winner != -1:
		var msg := "BERABERE"
		var col := Color.WHITE
		if ctf.winner == 0:
			msg = "MAVİ KAZANDI"
			col = BLUE
		elif ctf.winner == 1:
			msg = "KIRMIZI KAZANDI"
			col = RED
		_canvas.draw_rect(Rect2(0, vp.y * 0.5 - 70, vp.x, 130), Color(0, 0, 0, 0.55))
		_text(Vector2(0, vp.y * 0.5 - 10), msg, 56, col, vp.x, HORIZONTAL_ALIGNMENT_CENTER)
		_text(Vector2(0, vp.y * 0.5 + 34), "R: tekrar", 24, Color.WHITE, vp.x, HORIZONTAL_ALIGNMENT_CENTER)
