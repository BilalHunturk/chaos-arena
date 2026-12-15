class_name PauseUi
extends CanvasLayer
## Oyun içi sağ-üst hızlı butonlar (Karakter + ☰ Menü) ve duraklatma modalı.
## Maç ve lobi sırasında menü kapalıyken görünür; dokunmatik cihazlarda da tek dokunuşla erişilir.

signal pause_requested()
signal resume_requested()
signal loadout_requested()
signal settings_requested()
signal restart_requested()
signal return_lobby_requested()
signal quit_to_menu_requested()

const COLOR_BACKDROP := Color(0.05, 0.04, 0.07, 0.72)
const COLOR_PANEL := Color("#1c1924")
const COLOR_GOLD := Color("#fde68a")
const COLOR_GOLD_BRIGHT := Color("#fde047")
const COLOR_GOLD_BORDER := Color("#d4a94e")
const COLOR_PENDING := Color("#7dd3fc")
const COLOR_DANGER := Color("#fca5a5")

const COLOR_BTN_IDLE := Color(0.12, 0.11, 0.16, 0.90)
const COLOR_BTN_HOVER := Color(0.19, 0.17, 0.25, 0.96)
const COLOR_BTN_PRESSED := Color(0.24, 0.21, 0.31, 1.0)

const COLOR_GOLD_BG := Color(0.29, 0.23, 0.09, 0.95)
const COLOR_GOLD_HOVER := Color(0.37, 0.29, 0.12, 0.98)
const COLOR_GOLD_PRESSED := Color(0.42, 0.33, 0.14, 1.0)

const COLOR_PENDING_BG := Color(0.10, 0.18, 0.28, 0.94)
const COLOR_PENDING_HOVER := Color(0.14, 0.25, 0.37, 0.98)
const COLOR_PENDING_PRESSED := Color(0.18, 0.30, 0.44, 1.0)

const COLOR_DANGER_BG := Color(0.26, 0.10, 0.12, 0.94)
const COLOR_DANGER_HOVER := Color(0.35, 0.13, 0.16, 0.98)
const COLOR_DANGER_PRESSED := Color(0.42, 0.15, 0.19, 1.0)

const _BADGE_DEFAULT := 0
const _BADGE_GOLD := 1
const _BADGE_PENDING := 2

var _built := false
var _hud_visible := true
var _is_networked := false
var _is_host := false
var _in_match := false

var _badge_state := -1
var _badge_text := ""
var _modal_loadout_text := ""

var _bar: HBoxContainer
var _char_btn: Button
var _menu_btn: Button

var _modal_root: Control
var _panel: PanelContainer
var _context_lbl: Label
var _resume_btn: Button
var _modal_loadout_btn: Button
var _settings_btn: Button
var _restart_btn: Button
var _lobby_btn: Button
var _quit_btn: Button

var _styles_default: Array[StyleBoxFlat] = []
var _styles_gold: Array[StyleBoxFlat] = []
var _styles_pending: Array[StyleBoxFlat] = []


func _init() -> void:
	layer = 19


func _ready() -> void:
	_ensure_built()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_layout):
		vp.size_changed.connect(_update_layout)
	_update_layout()


func set_hud_visible(v: bool) -> void:
	_hud_visible = v
	_ensure_built()
	_bar.visible = _hud_visible


func open_pause(is_networked: bool, is_host: bool, in_match: bool) -> void:
	_ensure_built()
	_is_networked = is_networked
	_is_host = is_host
	_in_match = in_match
	_restart_btn.visible = not is_networked
	_lobby_btn.visible = is_networked and is_host and in_match
	if not is_networked:
		_context_lbl.text = "Tek Kişilik — Oyun duraklatıldı"
	elif is_host:
		_context_lbl.text = "Çok Oyunculu (Ev Sahibi) — Maç arka planda sürer"
	else:
		_context_lbl.text = "Çok Oyunculu — Maç arka planda sürer"
	_modal_root.visible = true
	_update_layout()


func close_pause() -> void:
	if _modal_root == null or not _modal_root.visible:
		return
	_modal_root.visible = false


func is_pause_open() -> bool:
	return _modal_root != null and _modal_root.visible


func sync_swap_badge(swap_window: float, pending_char: StringName, allow_anytime: bool) -> void:
	_ensure_built()
	var sw := swap_window if is_finite(swap_window) and swap_window > 0.0 else 0.0
	var next_state := _BADGE_DEFAULT
	var next_text := "Karakter"
	var next_modal_text := "Karakter / Yetenek"
	if sw > 0.0 and not allow_anytime:
		next_state = _BADGE_GOLD
		next_text = "Karakter (%.1fs)" % sw
		next_modal_text = "Karakter / Yetenek (%.1fs)" % sw
	elif not allow_anytime and pending_char != &"":
		var cname := _char_display_name(pending_char)
		next_state = _BADGE_PENDING
		next_text = "Sonraki: %s" % cname
		next_modal_text = "Karakter / Yetenek (Sonraki: %s)" % cname

	if next_text != _badge_text:
		_badge_text = next_text
		_char_btn.text = next_text
	if next_modal_text != _modal_loadout_text:
		_modal_loadout_text = next_modal_text
		_modal_loadout_btn.text = next_modal_text
	if next_state != _badge_state:
		_badge_state = next_state
		match next_state:
			_BADGE_GOLD:
				_apply_button_styles(_char_btn, _styles_gold, COLOR_GOLD_BRIGHT)
				_set_button_font_color(_modal_loadout_btn, COLOR_GOLD_BRIGHT)
			_BADGE_PENDING:
				_apply_button_styles(_char_btn, _styles_pending, COLOR_PENDING)
				_set_button_font_color(_modal_loadout_btn, COLOR_PENDING)
			_:
				_apply_button_styles(_char_btn, _styles_default, Palette.HUD_TEXT)
				_set_button_font_color(_modal_loadout_btn, Palette.HUD_TEXT)


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_build()


func _build() -> void:
	_styles_default = _make_button_styles(COLOR_BTN_IDLE, COLOR_BTN_HOVER, COLOR_BTN_PRESSED, COLOR_GOLD_BORDER, 1, 9, 12, 6)
	_styles_gold = _make_button_styles(COLOR_GOLD_BG, COLOR_GOLD_HOVER, COLOR_GOLD_PRESSED, COLOR_GOLD_BRIGHT, 2, 9, 12, 6)
	_styles_pending = _make_button_styles(COLOR_PENDING_BG, COLOR_PENDING_HOVER, COLOR_PENDING_PRESSED, COLOR_PENDING, 2, 9, 12, 6)

	# Sağ-üst kompakt hızlı çubuk (dokunmatik dostu, klavye odağı çalmaz)
	_bar = HBoxContainer.new()
	_bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_bar.offset_left = -224.0
	_bar.offset_right = -12.0
	_bar.offset_top = 10.0
	_bar.offset_bottom = 48.0
	_bar.alignment = BoxContainer.ALIGNMENT_END
	_bar.add_theme_constant_override("separation", 8)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.visible = _hud_visible
	add_child(_bar)

	_char_btn = Button.new()
	_char_btn.text = "Karakter"
	_char_btn.focus_mode = Control.FOCUS_NONE
	_char_btn.custom_minimum_size = Vector2(98, 38)
	_char_btn.add_theme_font_size_override("font_size", 14)
	_apply_button_styles(_char_btn, _styles_default, Palette.HUD_TEXT)
	_char_btn.pressed.connect(func(): loadout_requested.emit())
	_bar.add_child(_char_btn)

	_menu_btn = Button.new()
	_menu_btn.text = "☰ Menü"
	_menu_btn.focus_mode = Control.FOCUS_NONE
	_menu_btn.custom_minimum_size = Vector2(92, 38)
	_menu_btn.add_theme_font_size_override("font_size", 14)
	_apply_button_styles(_menu_btn, _styles_default, COLOR_GOLD)
	_menu_btn.pressed.connect(_on_menu_btn_pressed)
	_bar.add_child(_menu_btn)

	# Duraklatma modalı
	_modal_root = Control.new()
	_modal_root.visible = false
	_modal_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_modal_root)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = COLOR_BACKDROP
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_root.add_child(center)

	_panel = PanelContainer.new()
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(COLOR_PANEL, 0.97)
	panel_style.border_color = COLOR_GOLD_BORDER
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel_style.content_margin_left = 20
	panel_style.content_margin_right = 20
	panel_style.content_margin_top = 16
	panel_style.content_margin_bottom = 16
	_panel.add_theme_stylebox_override("panel", panel_style)
	_panel.custom_minimum_size = Vector2(340, 0)
	center.add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)

	var title := Label.new()
	title.text = "DURAKLATILDI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	v.add_child(title)

	_context_lbl = Label.new()
	_context_lbl.text = "Tek Kişilik — Oyun duraklatıldı"
	_context_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_context_lbl.add_theme_font_size_override("font_size", 12)
	_context_lbl.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
	v.add_child(_context_lbl)

	v.add_child(HSeparator.new())

	var modal_normal_styles := _make_button_styles(COLOR_BTN_IDLE, COLOR_BTN_HOVER, COLOR_BTN_PRESSED, Palette.PANEL_EDGE, 1, 9, 14, 8)
	var modal_primary_styles := _make_button_styles(COLOR_GOLD_BG, COLOR_GOLD_HOVER, COLOR_GOLD_PRESSED, COLOR_GOLD_BORDER, 2, 9, 14, 8)
	var modal_danger_styles := _make_button_styles(COLOR_DANGER_BG, COLOR_DANGER_HOVER, COLOR_DANGER_PRESSED, Color("#ef4444", 0.65), 1, 9, 14, 8)

	_resume_btn = _make_modal_button("Devam Et", modal_primary_styles, COLOR_GOLD, func():
		close_pause()
		resume_requested.emit()
	)
	v.add_child(_resume_btn)

	_modal_loadout_btn = _make_modal_button("Karakter / Yetenek", modal_normal_styles, Palette.HUD_TEXT, func():
		close_pause()
		loadout_requested.emit()
	)
	v.add_child(_modal_loadout_btn)

	_settings_btn = _make_modal_button("Ayarlar", modal_normal_styles, Palette.HUD_TEXT, func():
		settings_requested.emit()
	)
	v.add_child(_settings_btn)

	_restart_btn = _make_modal_button("Maçı Yeniden Başlat", modal_normal_styles, Palette.HUD_TEXT, func():
		close_pause()
		restart_requested.emit()
	)
	v.add_child(_restart_btn)

	_lobby_btn = _make_modal_button("Lobiye Dön", modal_normal_styles, COLOR_PENDING, func():
		close_pause()
		return_lobby_requested.emit()
	)
	_lobby_btn.visible = false
	v.add_child(_lobby_btn)

	_quit_btn = _make_modal_button("Ana Menüye Çık", modal_danger_styles, COLOR_DANGER, func():
		close_pause()
		quit_to_menu_requested.emit()
	)
	v.add_child(_quit_btn)

	_badge_state = _BADGE_DEFAULT
	_badge_text = "Karakter"
	_modal_loadout_text = "Karakter / Yetenek"


func _on_menu_btn_pressed() -> void:
	if is_pause_open():
		close_pause()
		resume_requested.emit()
		return
	if pause_requested.get_connections().is_empty():
		open_pause(_is_networked, _is_host, _in_match)
	else:
		pause_requested.emit()


func _update_layout() -> void:
	if not _built or _panel == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var sz := vp.get_visible_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	_panel.custom_minimum_size = Vector2(clampf(sz.x - 32.0, 280.0, 360.0), 0.0)


func _make_modal_button(label: String, styles: Array[StyleBoxFlat], text_col: Color, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 38)
	b.add_theme_font_size_override("font_size", 15)
	_apply_button_styles(b, styles, text_col)
	b.pressed.connect(on_press)
	return b


static func _make_button_styles(
	bg_normal: Color,
	bg_hover: Color,
	bg_pressed: Color,
	border_col: Color,
	border_w: int,
	radius: int,
	pad_x: int,
	pad_y: int
) -> Array[StyleBoxFlat]:
	var out: Array[StyleBoxFlat] = []
	for bg in [bg_normal, bg_hover, bg_pressed]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = border_col
		sb.set_border_width_all(border_w)
		sb.set_corner_radius_all(radius)
		sb.content_margin_left = pad_x
		sb.content_margin_right = pad_x
		sb.content_margin_top = pad_y
		sb.content_margin_bottom = pad_y
		out.append(sb)
	return out


static func _apply_button_styles(btn: Button, styles: Array[StyleBoxFlat], text_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", styles[0])
	btn.add_theme_stylebox_override("hover", styles[1])
	btn.add_theme_stylebox_override("pressed", styles[2])
	_set_button_font_color(btn, text_col)


static func _set_button_font_color(btn: Button, text_col: Color) -> void:
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)


static func _char_display_name(char_id: StringName) -> String:
	if CharacterDefs.IDS.has(char_id):
		return str(CharacterDefs.get_def(char_id).get("name", String(char_id)))
	return String(char_id)
