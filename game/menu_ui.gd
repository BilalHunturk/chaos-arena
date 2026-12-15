class_name MenuUi
extends CanvasLayer
## Yenilenmiş iki sütunlu Ana Menü:
## Üst şerit (başlık, oyuncu adı, karakter seçimi, ayarlar),
## Sol sütun (Açık Odalar listesi + açılır Kod/Adres ile Bağlan),
## Sağ sütun (Yeni Oda Aç, Hızlı Maç, Serbest Antrenman).

signal quick_match_requested(player_name: String, map_idx: int, mode_idx: int, team_size: int)
signal training_requested(player_name: String)
signal host_requested(player_name: String, room_name: String, map_idx: int, mode_idx: int, is_private: bool, port: int)
signal web_create_room_requested(player_name: String, room_name: String, map_idx: int, mode_idx: int, is_private: bool)
signal join_requested(player_name: String, url: String, code: String)
signal refresh_rooms_requested()
signal settings_requested()
signal loadout_requested()

const PREFS_PATH := "user://player.json"
const DEFAULT_PORT := 7777
const DEFAULT_DESKTOP_URL := "ws://127.0.0.1:7777"

const COLOR_BACKDROP := Color(0.05, 0.04, 0.07, 0.78)
const COLOR_PANEL := Color("#1c1924")
const COLOR_SECTION := Color(0.13, 0.11, 0.18, 0.94)
const COLOR_CARD := Color(0.16, 0.14, 0.22, 0.96)
const COLOR_GOLD := Color("#fde68a")
const COLOR_GOLD_BORDER := Color("#d4a94e")
const COLOR_GREEN := Color("#86efac")
const COLOR_ORANGE := Color("#fb923c")
const COLOR_BLUE := Color("#93c5fd")
const COLOR_ERROR := Color("#fca5a5")

const COLOR_BTN_IDLE := Color(0.16, 0.14, 0.22, 0.96)
const COLOR_BTN_HOVER := Color(0.22, 0.19, 0.30, 0.98)
const COLOR_BTN_PRESSED := Color(0.27, 0.24, 0.36, 1.0)
const COLOR_BTN_DISABLED := Color(0.12, 0.11, 0.16, 0.65)

const COLOR_GOLD_BG := Color(0.29, 0.23, 0.09, 0.96)
const COLOR_GOLD_HOVER := Color(0.37, 0.29, 0.12, 0.98)
const COLOR_GOLD_PRESSED := Color(0.43, 0.34, 0.15, 1.0)

const COLOR_GREEN_BG := Color(0.10, 0.25, 0.16, 0.96)
const COLOR_GREEN_HOVER := Color(0.14, 0.32, 0.20, 0.98)
const COLOR_GREEN_PRESSED := Color(0.18, 0.38, 0.24, 1.0)

const COLOR_BLUE_BG := Color(0.11, 0.19, 0.31, 0.96)
const COLOR_BLUE_HOVER := Color(0.15, 0.26, 0.41, 0.98)
const COLOR_BLUE_PRESSED := Color(0.19, 0.32, 0.49, 1.0)

const TEAM_SIZE_LABELS := ["1v1", "2v2", "3v3"]

var _built := false
var _selected_char: StringName = &"chain"
var _web_can_create := true
var _rooms: Array = []
var _quick_team_size := 3
var _direct_expanded := false
var _host_expanded := false
var _quick_expanded := true

var _root: Control
var _panel: PanelContainer
var _panel_style: StyleBoxFlat
var _title_lbl: Label
var _name_edit: LineEdit
var _char_btn: Button
var _settings_btn: Button
var _status: Label

# Sol sütun: Açık Odalar + Kod/Adres ile Bağlan
var _rooms_count_lbl: Label
var _refresh_btn: Button
var _rooms_box: VBoxContainer
var _direct_toggle_btn: Button
var _direct_body: VBoxContainer
var _url_edit: LineEdit
var _code_edit: LineEdit

# Sağ sütun: Yeni Oda Aç, Hızlı Maç, Serbest Antrenman
var _host_toggle_btn: Button
var _host_body: VBoxContainer
var _room_name_edit: LineEdit
var _host_mode_opt: OptionButton
var _host_map_opt: OptionButton
var _port_row: HBoxContainer
var _port_edit: LineEdit
var _private_check: CheckBox
var _web_create_warn: Label
var _host_start_btn: Button

var _quick_toggle_btn: Button
var _quick_body: VBoxContainer
var _quick_mode_opt: OptionButton
var _quick_map_opt: OptionButton
var _team_buttons: Array[Button] = []

# Paylaşımlı buton stilleri
var _styles_neutral: Array[StyleBoxFlat] = []
var _styles_gold: Array[StyleBoxFlat] = []
var _styles_green: Array[StyleBoxFlat] = []
var _styles_blue: Array[StyleBoxFlat] = []
var _styles_accordion_idle: Array[StyleBoxFlat] = []
var _styles_accordion_open: Array[StyleBoxFlat] = []


func _init() -> void:
	layer = 20


func _ready() -> void:
	_ensure_built()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_layout):
		vp.size_changed.connect(_update_layout)
	_load_prefs()
	_read_web_query()
	_refresh_char_button()
	_update_web_create_state()
	_rebuild_room_list()
	_update_layout()


func is_open() -> bool:
	return _root != null and _root.visible


func show_menu(msg := "") -> void:
	_ensure_built()
	_root.visible = true
	_update_layout()
	set_status(msg)


func hide_menu() -> void:
	if _root != null:
		_root.visible = false


func set_status(msg: String, is_error := false) -> void:
	_ensure_built()
	_status.text = msg
	_status.visible = (msg != "")
	_status.add_theme_color_override("font_color", COLOR_ERROR if is_error else COLOR_GOLD)


func player_name() -> String:
	if _name_edit == null:
		return "Oyuncu"
	var n := _name_edit.text.strip_edges()
	return n if n != "" else "Oyuncu"


func set_selected_char(char_id: StringName) -> void:
	_selected_char = char_id
	if _built:
		_refresh_char_button()


func set_web_can_create(can_create: bool) -> void:
	_web_can_create = can_create
	if _built:
		_update_web_create_state()


func set_rooms(rooms: Array) -> void:
	_rooms = rooms.duplicate(true)
	if _built:
		_rebuild_room_list()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_build()


func _build() -> void:
	_styles_neutral = _make_button_styles(COLOR_BTN_IDLE, COLOR_BTN_HOVER, COLOR_BTN_PRESSED, Palette.PANEL_EDGE, 1, 8, 12, 7)
	_styles_gold = _make_button_styles(COLOR_GOLD_BG, COLOR_GOLD_HOVER, COLOR_GOLD_PRESSED, COLOR_GOLD_BORDER, 2, 8, 12, 7)
	_styles_green = _make_button_styles(COLOR_GREEN_BG, COLOR_GREEN_HOVER, COLOR_GREEN_PRESSED, Color(COLOR_GREEN, 0.65), 2, 8, 12, 7)
	_styles_blue = _make_button_styles(COLOR_BLUE_BG, COLOR_BLUE_HOVER, COLOR_BLUE_PRESSED, Color(COLOR_BLUE, 0.65), 1, 8, 12, 7)
	_styles_accordion_idle = _make_button_styles(COLOR_CARD, COLOR_BTN_HOVER, COLOR_BTN_PRESSED, Palette.PANEL_EDGE, 1, 9, 12, 8)
	_styles_accordion_open = _make_button_styles(Color(0.21, 0.18, 0.26, 0.98), Color(0.25, 0.21, 0.31, 0.98), COLOR_BTN_PRESSED, COLOR_GOLD_BORDER, 1, 9, 12, 8)

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = COLOR_BACKDROP
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	_panel = PanelContainer.new()
	_panel_style = StyleBoxFlat.new()
	_panel_style.bg_color = Color(COLOR_PANEL, 0.97)
	_panel_style.border_color = COLOR_GOLD_BORDER
	_panel_style.set_border_width_all(2)
	_panel_style.set_corner_radius_all(14)
	_panel_style.set_content_margin_all(18)
	_panel.add_theme_stylebox_override("panel", _panel_style)
	_panel.custom_minimum_size = Vector2(940, 580)
	center.add_child(_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	_panel.add_child(outer)

	outer.add_child(_build_top_bar())
	outer.add_child(HSeparator.new())

	# İki sütunlu ana gövde: Sol (Açık Odalar) + Sağ (Oyna)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(columns)

	var left_col := _build_rooms_column()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.25
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(left_col)

	var right_col := _build_play_column()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.0
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(right_col)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 13)
	_status.visible = false
	outer.add_child(_status)

	_sync_accordion_state()
	_sync_direct_state()
	_refresh_team_size_buttons()
	_refresh_char_button()
	_update_web_create_state()
	_rebuild_room_list()


func _build_top_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)

	_title_lbl = Label.new()
	_title_lbl.text = "KAOS ARENA"
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 28)
	_title_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	bar.add_child(_title_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.custom_minimum_size.x = 8
	bar.add_child(spacer)

	var name_lbl := Label.new()
	name_lbl.text = "Adın:"
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
	bar.add_child(name_lbl)

	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Oyuncu"
	_name_edit.max_length = 16
	_name_edit.custom_minimum_size = Vector2(150, 36)
	_name_edit.focus_exited.connect(_save_prefs)
	_name_edit.text_submitted.connect(func(_t: String): _save_prefs())
	bar.add_child(_name_edit)

	_char_btn = Button.new()
	_char_btn.text = "Karakter: Zincirci"
	_char_btn.focus_mode = Control.FOCUS_NONE
	_char_btn.custom_minimum_size = Vector2(158, 36)
	_char_btn.add_theme_font_size_override("font_size", 14)
	_apply_button_styles(_char_btn, _styles_gold, COLOR_GOLD)
	_char_btn.pressed.connect(func():
		_save_prefs()
		loadout_requested.emit()
	)
	bar.add_child(_char_btn)

	_settings_btn = Button.new()
	_settings_btn.text = "⚙ Ayarlar"
	_settings_btn.focus_mode = Control.FOCUS_NONE
	_settings_btn.custom_minimum_size = Vector2(106, 36)
	_settings_btn.add_theme_font_size_override("font_size", 14)
	_apply_button_styles(_settings_btn, _styles_neutral, Palette.HUD_TEXT)
	_settings_btn.pressed.connect(func():
		_save_prefs()
		settings_requested.emit()
	)
	bar.add_child(_settings_btn)

	return bar


func _build_rooms_column() -> PanelContainer:
	var section := _make_section_panel()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	section.add_child(v)

	# Üst başlık + Yenile butonu
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)

	var h_lbl := Label.new()
	h_lbl.text = "AÇIK ODALAR"
	h_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h_lbl.add_theme_font_size_override("font_size", 16)
	h_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	head.add_child(h_lbl)

	_rooms_count_lbl = Label.new()
	_rooms_count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rooms_count_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rooms_count_lbl.add_theme_font_size_override("font_size", 12)
	_rooms_count_lbl.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
	head.add_child(_rooms_count_lbl)

	_refresh_btn = Button.new()
	_refresh_btn.text = "↻ Yenile"
	_refresh_btn.focus_mode = Control.FOCUS_NONE
	_refresh_btn.custom_minimum_size = Vector2(92, 32)
	_refresh_btn.add_theme_font_size_override("font_size", 13)
	_apply_button_styles(_refresh_btn, _styles_neutral, Palette.HUD_TEXT)
	_refresh_btn.pressed.connect(func(): refresh_rooms_requested.emit())
	head.add_child(_refresh_btn)

	# Açık oda listesi (kaydırılabilir)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)

	_rooms_box = VBoxContainer.new()
	_rooms_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rooms_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_rooms_box)

	v.add_child(HSeparator.new())

	# Açılır / kapanır Kod / Adres ile Bağlan bölümü
	_direct_toggle_btn = Button.new()
	_direct_toggle_btn.text = "▸ Kod / Adres ile Bağlan"
	_direct_toggle_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_direct_toggle_btn.focus_mode = Control.FOCUS_NONE
	_direct_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_direct_toggle_btn.custom_minimum_size.y = 34
	_direct_toggle_btn.add_theme_font_size_override("font_size", 13)
	_direct_toggle_btn.pressed.connect(func():
		_direct_expanded = not _direct_expanded
		_sync_direct_state()
	)
	v.add_child(_direct_toggle_btn)

	_direct_body = VBoxContainer.new()
	_direct_body.add_theme_constant_override("separation", 8)
	v.add_child(_direct_body)

	var url_row := HBoxContainer.new()
	url_row.add_theme_constant_override("separation", 8)
	var ul := Label.new()
	ul.text = "Sunucu:"
	ul.custom_minimum_size.x = 76
	ul.add_theme_font_size_override("font_size", 13)
	ul.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
	url_row.add_child(ul)
	_url_edit = LineEdit.new()
	_url_edit.text = DEFAULT_DESKTOP_URL
	_url_edit.placeholder_text = "ws://127.0.0.1:7777 veya wss://..."
	_url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	url_row.add_child(_url_edit)
	_direct_body.add_child(url_row)

	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 8)
	var cl := Label.new()
	cl.text = "Oda Kodu:"
	cl.custom_minimum_size.x = 76
	cl.add_theme_font_size_override("font_size", 13)
	cl.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
	code_row.add_child(cl)
	_code_edit = LineEdit.new()
	_code_edit.placeholder_text = "4 harf (ör. K7PR)"
	_code_edit.max_length = 6
	_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code_edit.text_submitted.connect(func(_t: String): _on_direct_join_pressed())
	code_row.add_child(_code_edit)

	var join_btn := Button.new()
	join_btn.text = "KATIL"
	join_btn.focus_mode = Control.FOCUS_NONE
	join_btn.custom_minimum_size = Vector2(88, 34)
	join_btn.add_theme_font_size_override("font_size", 14)
	_apply_button_styles(join_btn, _styles_blue, COLOR_BLUE)
	join_btn.pressed.connect(_on_direct_join_pressed)
	code_row.add_child(join_btn)
	_direct_body.add_child(code_row)

	return section


func _build_play_column() -> PanelContainer:
	var section := _make_section_panel()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	section.add_child(v)

	var h_lbl := Label.new()
	h_lbl.text = "OYNA"
	h_lbl.add_theme_font_size_override("font_size", 16)
	h_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	v.add_child(h_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)

	var cards := VBoxContainer.new()
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 10)
	scroll.add_child(cards)

	cards.add_child(_build_host_card())
	cards.add_child(_build_quick_match_card())

	var training_btn := Button.new()
	training_btn.text = "SERBEST ANTRENMAN"
	training_btn.focus_mode = Control.FOCUS_NONE
	training_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	training_btn.custom_minimum_size.y = 42
	training_btn.add_theme_font_size_override("font_size", 15)
	_apply_button_styles(training_btn, _styles_neutral, Palette.HUD_TEXT)
	training_btn.pressed.connect(func():
		_save_prefs()
		training_requested.emit(player_name())
	)
	cards.add_child(training_btn)

	return section


func _build_host_card() -> PanelContainer:
	var card := _make_card_panel()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	_host_toggle_btn = Button.new()
	_host_toggle_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_host_toggle_btn.focus_mode = Control.FOCUS_NONE
	_host_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_host_toggle_btn.custom_minimum_size.y = 38
	_host_toggle_btn.add_theme_font_size_override("font_size", 15)
	_host_toggle_btn.pressed.connect(func():
		_host_expanded = not _host_expanded
		if _host_expanded:
			_quick_expanded = false
		_sync_accordion_state()
	)
	v.add_child(_host_toggle_btn)

	_host_body = VBoxContainer.new()
	_host_body.add_theme_constant_override("separation", 8)
	v.add_child(_host_body)

	# Oda Adı
	var name_row := _make_form_row("Oda Adı:")
	_room_name_edit = LineEdit.new()
	_room_name_edit.placeholder_text = "ör. Akşam Arenası"
	_room_name_edit.max_length = 32
	_room_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_room_name_edit)
	_host_body.add_child(name_row)

	# Mod
	var mode_row := _make_form_row("Mod:")
	_host_mode_opt = _make_option_button(CtfRules.MODE_NAMES)
	mode_row.add_child(_host_mode_opt)
	_host_body.add_child(mode_row)

	# Harita
	var map_row := _make_form_row("Harita:")
	_host_map_opt = _make_option_button(LobbyUi.MAP_LABELS)
	map_row.add_child(_host_map_opt)
	_host_body.add_child(map_row)

	# Port (yalnızca masaüstü / APK; Web'de gizli)
	_port_row = _make_form_row("Port:")
	_port_edit = LineEdit.new()
	_port_edit.text = str(DEFAULT_PORT)
	_port_edit.max_length = 5
	_port_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_port_row.add_child(_port_edit)
	_port_row.visible = not OS.has_feature("web")
	_host_body.add_child(_port_row)

	# Özel Oda onay kutusu
	_private_check = CheckBox.new()
	_private_check.text = "Özel Oda (sadece 4 harfli kodla)"
	_private_check.focus_mode = Control.FOCUS_NONE
	_private_check.add_theme_font_size_override("font_size", 13)
	_host_body.add_child(_private_check)

	# Web oda açma kapalı uyarısı
	_web_create_warn = Label.new()
	_web_create_warn.text = "Bu sunucuda tarayıcıdan oda açma kapalı. Açık odalara katılabilir veya kodla bağlanabilirsin."
	_web_create_warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_web_create_warn.add_theme_font_size_override("font_size", 12)
	_web_create_warn.add_theme_color_override("font_color", COLOR_ERROR)
	_web_create_warn.visible = false
	_host_body.add_child(_web_create_warn)

	_host_start_btn = Button.new()
	_host_start_btn.text = "Odayı Başlat"
	_host_start_btn.focus_mode = Control.FOCUS_NONE
	_host_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_host_start_btn.custom_minimum_size.y = 38
	_host_start_btn.add_theme_font_size_override("font_size", 15)
	_apply_button_styles(_host_start_btn, _styles_green, COLOR_GREEN)
	_host_start_btn.pressed.connect(_on_host_start_pressed)
	_host_body.add_child(_host_start_btn)

	return card


func _build_quick_match_card() -> PanelContainer:
	var card := _make_card_panel()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	_quick_toggle_btn = Button.new()
	_quick_toggle_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_quick_toggle_btn.focus_mode = Control.FOCUS_NONE
	_quick_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quick_toggle_btn.custom_minimum_size.y = 38
	_quick_toggle_btn.add_theme_font_size_override("font_size", 15)
	_quick_toggle_btn.pressed.connect(func():
		_quick_expanded = not _quick_expanded
		if _quick_expanded:
			_host_expanded = false
		_sync_accordion_state()
	)
	v.add_child(_quick_toggle_btn)

	_quick_body = VBoxContainer.new()
	_quick_body.add_theme_constant_override("separation", 8)
	v.add_child(_quick_body)

	# Mod
	var mode_row := _make_form_row("Mod:")
	_quick_mode_opt = _make_option_button(CtfRules.MODE_NAMES)
	mode_row.add_child(_quick_mode_opt)
	_quick_body.add_child(mode_row)

	# Harita
	var map_row := _make_form_row("Harita:")
	_quick_map_opt = _make_option_button(LobbyUi.MAP_LABELS)
	map_row.add_child(_quick_map_opt)
	_quick_body.add_child(map_row)

	# Takım boyutu (1v1 / 2v2 / 3v3 — varsayılan 3v3)
	var team_row := _make_form_row("Takım:")
	var seg := HBoxContainer.new()
	seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seg.add_theme_constant_override("separation", 6)
	_team_buttons.clear()
	for i in TEAM_SIZE_LABELS.size():
		var tsize := i + 1
		var b := Button.new()
		b.text = TEAM_SIZE_LABELS[i]
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 32
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func():
			_quick_team_size = tsize
			_refresh_team_size_buttons()
		)
		seg.add_child(b)
		_team_buttons.append(b)
	team_row.add_child(seg)
	_quick_body.add_child(team_row)

	var start_btn := Button.new()
	start_btn.text = "Maça Başla"
	start_btn.focus_mode = Control.FOCUS_NONE
	start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_btn.custom_minimum_size.y = 38
	start_btn.add_theme_font_size_override("font_size", 15)
	_apply_button_styles(start_btn, _styles_gold, COLOR_GOLD)
	start_btn.pressed.connect(_on_quick_match_pressed)
	_quick_body.add_child(start_btn)

	return card


func _rebuild_room_list() -> void:
	if not _built or _rooms_box == null:
		return
	for child in _rooms_box.get_children():
		_rooms_box.remove_child(child)
		child.queue_free()

	var valid_rooms: Array[Dictionary] = []
	for item in _rooms:
		if item is Dictionary:
			valid_rooms.append(item)

	_rooms_count_lbl.text = "(%d)" % valid_rooms.size() if not valid_rooms.is_empty() else ""

	if valid_rooms.is_empty():
		var empty_card := _make_card_panel()
		var ev := VBoxContainer.new()
		ev.add_theme_constant_override("separation", 6)
		empty_card.add_child(ev)

		var t1 := Label.new()
		t1.text = "Henüz açık oda bulunamadı."
		t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t1.add_theme_font_size_override("font_size", 14)
		t1.add_theme_color_override("font_color", Palette.HUD_TEXT)
		ev.add_child(t1)

		var t2 := Label.new()
		t2.text = "Aynı Wi-Fi ağındaki odalar otomatik listelenir. Sağdan yeni oda açabilir ya da aşağıdan 4 harfli kodla bağlanabilirsin."
		t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t2.add_theme_font_size_override("font_size", 12)
		t2.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
		ev.add_child(t2)

		_rooms_box.add_child(empty_card)
		return

	for r in valid_rooms:
		_rooms_box.add_child(_build_room_card(r))


func _build_room_card(r: Dictionary) -> PanelContainer:
	var code := NetRoom.normalize_code(_as_str(r.get("code")))
	var room_name := _as_str(r.get("name")).strip_edges()
	if room_name == "":
		room_name = "Oda %s" % code if code != "" else "Açık Oda"
	var source := _as_str(r.get("source"), "Wi-Fi").strip_edges()
	if source == "":
		source = "Wi-Fi"
	var players := maxi(0, _as_int(r.get("players"), 0))
	var max_players := maxi(1, _as_int(r.get("max_players"), NetRoom.MAX_PLAYERS))
	var mode_idx := clampi(_as_int(r.get("mode_index"), 0), 0, CtfRules.MODE_NAMES.size() - 1)
	var map_idx := clampi(_as_int(r.get("map_index"), 0), 0, LobbyUi.MAP_LABELS.size() - 1)
	var state := _as_int(r.get("state"), NetRoom.STATE_LOBBY)
	var url := _as_str(r.get("url")).strip_edges()

	var in_match := (state == NetRoom.STATE_MATCH)
	var state_text := "Maçta" if in_match else "Lobide"
	var state_color := COLOR_ORANGE if in_match else COLOR_GREEN

	var card := _make_card_panel()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)

	# Üst satır: Oda Adı + kaynak etiketi (Wi-Fi / Sunucu)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	info.add_child(top)

	var name_lbl := Label.new()
	name_lbl.text = room_name
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.add_theme_color_override("font_color", Palette.HUD_TEXT)
	top.add_child(name_lbl)

	var src_col := COLOR_BLUE if source == "Wi-Fi" else COLOR_GOLD
	top.add_child(_make_badge_label(source, src_col))

	# Alt satır: Mod · Harita + 2/6 + Lobide/Maçta
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 8)
	info.add_child(meta)

	var mode_map := Label.new()
	mode_map.text = "%s · %s" % [CtfRules.MODE_NAMES[mode_idx], LobbyUi.MAP_LABELS[map_idx]]
	mode_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_map.clip_text = true
	mode_map.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mode_map.add_theme_font_size_override("font_size", 12)
	mode_map.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
	meta.add_child(mode_map)

	var count_lbl := Label.new()
	count_lbl.text = "%d/%d" % [players, max_players]
	count_lbl.add_theme_font_size_override("font_size", 12)
	count_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	meta.add_child(count_lbl)

	var state_lbl := Label.new()
	state_lbl.text = state_text
	state_lbl.add_theme_font_size_override("font_size", 12)
	state_lbl.add_theme_color_override("font_color", state_color)
	meta.add_child(state_lbl)

	# Tek tık KATIL butonu
	var join_btn := Button.new()
	join_btn.text = "KATIL"
	join_btn.focus_mode = Control.FOCUS_NONE
	join_btn.custom_minimum_size = Vector2(78, 36)
	join_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	join_btn.add_theme_font_size_override("font_size", 13)
	var is_full := players >= max_players
	join_btn.disabled = (url == "" or is_full)
	if is_full:
		join_btn.tooltip_text = "Oda dolu"
	_apply_button_styles(join_btn, _styles_blue, COLOR_BLUE)
	join_btn.pressed.connect(func():
		_save_prefs()
		join_requested.emit(player_name(), url, code)
	)
	row.add_child(join_btn)

	return card


func _on_direct_join_pressed() -> void:
	_save_prefs()
	var url := _url_edit.text.strip_edges()
	var code := NetRoom.normalize_code(_code_edit.text)
	join_requested.emit(player_name(), url, code)


func _on_host_start_pressed() -> void:
	var rname := _room_name_edit.text.strip_edges()
	var mode_idx := maxi(0, _host_mode_opt.selected)
	var map_idx := maxi(0, _host_map_opt.selected)
	var is_priv := _private_check.button_pressed
	if OS.has_feature("web"):
		if not _web_can_create:
			set_status("Bu sunucuda tarayıcıdan oda açma kapalı.", true)
			return
		_save_prefs()
		web_create_room_requested.emit(player_name(), rname, map_idx, mode_idx, is_priv)
		return
	_save_prefs()
	var raw_port := _port_edit.text.strip_edges()
	var port := clampi(int(raw_port), 1024, 65535) if raw_port.is_valid_int() else DEFAULT_PORT
	host_requested.emit(player_name(), rname, map_idx, mode_idx, is_priv, port)


func _on_quick_match_pressed() -> void:
	_save_prefs()
	var mode_idx := maxi(0, _quick_mode_opt.selected)
	var map_idx := maxi(0, _quick_map_opt.selected)
	quick_match_requested.emit(player_name(), map_idx, mode_idx, _quick_team_size)


func _sync_accordion_state() -> void:
	if not _built:
		return
	_host_body.visible = _host_expanded
	_host_toggle_btn.text = ("▾ " if _host_expanded else "▸ ") + "+ YENİ ODA AÇ"
	_apply_button_styles(
		_host_toggle_btn,
		_styles_accordion_open if _host_expanded else _styles_accordion_idle,
		COLOR_GREEN if _host_expanded else Palette.HUD_TEXT
	)

	_quick_body.visible = _quick_expanded
	_quick_toggle_btn.text = ("▾ " if _quick_expanded else "▸ ") + "HIZLI MAÇ (Botlarla)"
	_apply_button_styles(
		_quick_toggle_btn,
		_styles_accordion_open if _quick_expanded else _styles_accordion_idle,
		COLOR_GOLD if _quick_expanded else Palette.HUD_TEXT
	)


func _sync_direct_state() -> void:
	if not _built:
		return
	_direct_body.visible = _direct_expanded
	_direct_toggle_btn.text = ("▾ " if _direct_expanded else "▸ ") + "Kod / Adres ile Bağlan"
	_apply_button_styles(
		_direct_toggle_btn,
		_styles_accordion_open if _direct_expanded else _styles_accordion_idle,
		COLOR_GOLD if _direct_expanded else Palette.HUD_TEXT_DIM
	)


func _refresh_team_size_buttons() -> void:
	for i in _team_buttons.size():
		var active := (i + 1 == _quick_team_size)
		_apply_button_styles(
			_team_buttons[i],
			_styles_gold if active else _styles_neutral,
			COLOR_GOLD if active else Palette.HUD_TEXT_DIM
		)


func _refresh_char_button() -> void:
	if not _built or _char_btn == null:
		return
	var cname := String(LoadoutPanel.CHAR_NAMES.get(_selected_char, String(_selected_char)))
	_char_btn.text = "Karakter: %s" % cname


func _update_web_create_state() -> void:
	if not _built:
		return
	var is_web := OS.has_feature("web")
	_port_row.visible = not is_web
	var blocked := is_web and not _web_can_create
	_host_start_btn.disabled = blocked
	_web_create_warn.visible = blocked


func _update_layout() -> void:
	if not _built or _panel == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var sz := vp.get_visible_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	var compact := sz.x < 820.0 or sz.y < 520.0
	var pad := 12 if compact else 18
	_panel_style.set_content_margin_all(pad)
	_title_lbl.add_theme_font_size_override("font_size", 22 if compact else 28)
	_name_edit.custom_minimum_size.x = 115.0 if compact else 150.0
	_char_btn.custom_minimum_size.x = 136.0 if compact else 158.0
	_panel.custom_minimum_size = Vector2(
		clampf(sz.x - 24.0, 320.0, 980.0),
		clampf(sz.y - 24.0, 280.0, 620.0)
	)


## Tarayıcı adresindeki ?oda=XXXX ve ?sunucu=wss://... parametrelerini otomatik doldurur;
## ?sunucu= yoksa geçerli sayfa adresinden wss://<host> (veya http: için ws://<host>) türetir.
func _read_web_query() -> void:
	if not OS.has_feature("web"):
		return
	var code := str(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('oda') || ''")).strip_edges()
	if code != "":
		_code_edit.text = NetRoom.normalize_code(code)
		_direct_expanded = true
		_sync_direct_state()
	var srv := str(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('sunucu') || ''")).strip_edges()
	if srv != "":
		_url_edit.text = srv
	else:
		var proto := str(JavaScriptBridge.eval("window.location.protocol || ''")).strip_edges()
		var host := str(JavaScriptBridge.eval("window.location.host || ''")).strip_edges()
		if host != "":
			var ws_scheme := "ws://" if proto == "http:" else "wss://"
			_url_edit.text = ws_scheme + host


func _save_prefs() -> void:
	if not _built:
		return
	var f := FileAccess.open(PREFS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"name": player_name(),
			"url": _url_edit.text.strip_edges(),
			"port": _port_edit.text.strip_edges(),
		}))


func _load_prefs() -> void:
	if not _built or not FileAccess.file_exists(PREFS_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(PREFS_PATH))
	if not (d is Dictionary):
		return
	var saved_name = d.get("name", "")
	if saved_name is String:
		_name_edit.text = saved_name.strip_edges().left(16)
	var saved_url = d.get("url", "")
	if saved_url is String and saved_url.strip_edges() != "":
		_url_edit.text = saved_url.strip_edges()
	var saved_port = d.get("port", "")
	if saved_port is String and saved_port.strip_edges() != "":
		_port_edit.text = saved_port.strip_edges()
	elif saved_port is int or (saved_port is float and is_finite(saved_port)):
		_port_edit.text = str(int(saved_port))


static func _make_section_panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = COLOR_SECTION
	sb.border_color = Palette.PANEL_EDGE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", sb)
	return p


static func _make_card_panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = COLOR_CARD
	sb.border_color = Palette.PANEL_EDGE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(9)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", sb)
	return p


static func _make_form_row(label_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size.x = 68
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
	row.add_child(lbl)
	return row


static func _make_option_button(items: Array) -> OptionButton:
	var opt := OptionButton.new()
	opt.focus_mode = Control.FOCUS_NONE
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item in items:
		opt.add_item(String(item))
	if opt.item_count > 0:
		opt.select(0)
	return opt


static func _make_badge_label(text: String, accent: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", accent)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r * 0.20, accent.g * 0.20, accent.b * 0.20, 0.85)
	sb.border_color = Color(accent, 0.50)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	lbl.add_theme_stylebox_override("normal", sb)
	return lbl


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
	for bg in [bg_normal, bg_hover, bg_pressed, COLOR_BTN_DISABLED]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = Color(border_col, 0.35) if bg == COLOR_BTN_DISABLED else border_col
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
	btn.add_theme_stylebox_override("disabled", styles[3])
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color(Palette.HUD_TEXT_DIM, 0.5))


static func _as_str(v: Variant, fallback := "") -> String:
	return v if v is String else fallback


static func _as_int(v: Variant, fallback := 0) -> int:
	if v is int:
		return v
	if v is float and is_finite(v):
		return int(v)
	return fallback
