class_name SettingsUi
extends CanvasLayer
## 3 sekmeli kalıcı Ayarlar ekranı (Ses, Görüntü, Kontroller).
## Tüm değişiklikler anında uygulanır, SettingsStore'a kaydedilir ve changed() sinyali yayılır.

signal closed()

const TAB_AUDIO := 0
const TAB_DISPLAY := 1
const TAB_CONTROLS := 2
const TAB_TITLES := ["Ses", "Görüntü", "Kontroller"]
const TOUCH_MODE_LABELS := ["Otomatik", "Açık", "Kapalı"]
const KEY_REFERENCE := [
	["A / D", "Hareket"],
	["W / Boşluk", "Zıpla"],
	["Shift", "Atılma (Dash)"],
	["Sol Tık", "Saldırı"],
	["Sağ Tık", "Özel Yetenek 1"],
	["Q / E", "Özel Yetenek 2"],
	["Tab", "Karakter / Yetenek"],
	["M", "Sesi Aç / Kapat"],
	["Esc", "Duraklat / Kapat"],
]

const COLOR_BACKDROP := Color(0.05, 0.04, 0.07, 0.72)
const COLOR_PANEL := Color("#1c1924")
const COLOR_CARD := Color(0.14, 0.12, 0.19, 0.94)
const COLOR_GOLD := Color("#fde68a")
const COLOR_GOLD_BORDER := Color("#d4a94e")
const COLOR_TAB_IDLE := Color(0.17, 0.15, 0.22, 0.96)
const COLOR_TAB_ACTIVE := Color(0.28, 0.23, 0.14, 1.0)

var save_path := SettingsStore.DEFAULT_PATH

var _store: SettingsStore
var _built := false
var _syncing := false
var _active_tab := TAB_AUDIO

var _root: Control
var _panel: PanelContainer
var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []

# Ses kontrolleri
var _vol_slider: HSlider
var _vol_val: Label
var _mute_check: CheckBox

# Görüntü kontrolleri
var _fullscreen_check: CheckBox
var _shake_slider: HSlider
var _shake_val: Label
var _minimap_check: CheckBox

# Kontrol ayarları
var _touch_mode_opt: OptionButton
var _aim_slider: HSlider
var _aim_val: Label
var _touch_scale_slider: HSlider
var _touch_scale_val: Label
var _dev_check: CheckBox


func _init() -> void:
	layer = 24


func _ready() -> void:
	_ensure_built()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_layout):
		vp.size_changed.connect(_update_layout)
	_update_layout()
	_refresh_from_store()


func bind_store(store: SettingsStore) -> void:
	if _store != null and _store.changed.is_connected(_on_store_changed):
		_store.changed.disconnect(_on_store_changed)
	_store = store
	if _store != null and not _store.changed.is_connected(_on_store_changed):
		_store.changed.connect(_on_store_changed)
	if _built:
		_refresh_from_store()


func open() -> void:
	_ensure_built()
	_root.visible = true
	_update_layout()
	_refresh_from_store()


func close() -> void:
	if _root == null or not _root.visible:
		return
	_root.visible = false
	closed.emit()


func is_open() -> bool:
	return _root != null and _root.visible


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		close()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_build()


func _build() -> void:
	_root = Control.new()
	_root.visible = false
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
	var style := StyleBoxFlat.new()
	style.bg_color = Color(COLOR_PANEL, 0.97)
	style.border_color = COLOR_GOLD_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(20)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.custom_minimum_size = Vector2(560, 440)
	center.add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_panel.add_child(v)

	var title := Label.new()
	title.text = "AYARLAR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	v.add_child(title)

	# Sekme çubuğu (Ses / Görüntü / Kontroller)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	v.add_child(tab_row)
	_tab_buttons.clear()
	for i in TAB_TITLES.size():
		var b := Button.new()
		b.text = TAB_TITLES[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 34
		b.focus_mode = Control.FOCUS_NONE
		var idx := i
		b.pressed.connect(func(): _select_tab(idx))
		tab_row.add_child(b)
		_tab_buttons.append(b)

	# Kaydırılabilir sekme içeriği (küçük yatay mobil ekranlarda taşmayı önler)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)

	var page_holder := VBoxContainer.new()
	page_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(page_holder)

	_tab_pages.clear()
	var audio_page := _build_audio_tab()
	var display_page := _build_display_tab()
	var controls_page := _build_controls_tab()
	for p in [audio_page, display_page, controls_page]:
		page_holder.add_child(p)
		_tab_pages.append(p)
	_select_tab(TAB_AUDIO)

	v.add_child(HSeparator.new())

	# Alt düğmeler: Varsayılana Sıfırla + Kapat
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	v.add_child(footer)

	var reset_btn := Button.new()
	reset_btn.text = "Varsayılana Sıfırla"
	reset_btn.custom_minimum_size = Vector2(168, 36)
	reset_btn.focus_mode = Control.FOCUS_NONE
	reset_btn.pressed.connect(_on_reset_pressed)
	footer.add_child(reset_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	var close_btn := Button.new()
	close_btn.text = "Kapat"
	close_btn.custom_minimum_size = Vector2(120, 36)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.modulate = COLOR_GOLD
	close_btn.pressed.connect(close)
	footer.add_child(close_btn)


func _build_audio_tab() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)

	_vol_slider = HSlider.new()
	_vol_val = Label.new()
	box.add_child(_make_slider_row("Ana Ses", _vol_slider, _vol_val, 0.0, 1.0, 0.05, func(val: float):
		if _syncing or _store == null:
			return
		_store.master_volume = clampf(val, 0.0, 1.0)
		_vol_val.text = "%d%%" % roundi(_store.master_volume * 100.0)
		_commit_store()
	))

	_mute_check = CheckBox.new()
	_mute_check.text = "Sesi Kapat"
	_mute_check.focus_mode = Control.FOCUS_NONE
	_mute_check.toggled.connect(func(pressed: bool):
		if _syncing or _store == null:
			return
		_store.muted = pressed
		_commit_store()
	)
	box.add_child(_mute_check)

	var hint := Label.new()
	hint.text = "İpucu: Maç sırasında M tuşuyla sesi hızlıca açıp kapatabilirsin."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
	hint.add_theme_font_size_override("font_size", 13)
	box.add_child(hint)
	return box


func _build_display_tab() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)

	var web_or_mobile := OS.has_feature("web") or OS.has_feature("mobile")
	_fullscreen_check = CheckBox.new()
	_fullscreen_check.text = "Tam Ekran"
	_fullscreen_check.focus_mode = Control.FOCUS_NONE
	_fullscreen_check.disabled = web_or_mobile
	_fullscreen_check.toggled.connect(func(pressed: bool):
		if _syncing or _store == null:
			return
		_store.fullscreen = pressed
		_commit_store()
	)
	box.add_child(_fullscreen_check)
	if web_or_mobile:
		var fs_note := Label.new()
		fs_note.text = "Tarayıcı veya mobil cihazlarda tam ekran sistem tarafından yönetilir."
		fs_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fs_note.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
		fs_note.add_theme_font_size_override("font_size", 12)
		box.add_child(fs_note)

	_shake_slider = HSlider.new()
	_shake_val = Label.new()
	box.add_child(_make_slider_row("Ekran Sarsıntısı", _shake_slider, _shake_val, 0.0, 1.0, 0.05, func(val: float):
		if _syncing or _store == null:
			return
		_store.screen_shake = clampf(val, 0.0, 1.0)
		_shake_val.text = "%d%%" % roundi(_store.screen_shake * 100.0)
		_commit_store()
	))

	_minimap_check = CheckBox.new()
	_minimap_check.text = "Mini Harita Göster"
	_minimap_check.focus_mode = Control.FOCUS_NONE
	_minimap_check.toggled.connect(func(pressed: bool):
		if _syncing or _store == null:
			return
		_store.show_minimap = pressed
		_commit_store()
	)
	box.add_child(_minimap_check)
	return box


func _build_controls_tab() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 10)
	var mode_lbl := Label.new()
	mode_lbl.text = "Dokunmatik Arayüz"
	mode_lbl.custom_minimum_size.x = 180
	mode_lbl.add_theme_color_override("font_color", Palette.HUD_TEXT)
	mode_row.add_child(mode_lbl)
	_touch_mode_opt = OptionButton.new()
	for lbl in TOUCH_MODE_LABELS:
		_touch_mode_opt.add_item(lbl)
	_touch_mode_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_touch_mode_opt.focus_mode = Control.FOCUS_NONE
	_touch_mode_opt.item_selected.connect(func(idx: int):
		if _syncing or _store == null:
			return
		_store.touch_mode = clampi(idx, SettingsStore.TOUCH_AUTO, SettingsStore.TOUCH_OFF)
		_commit_store()
	)
	mode_row.add_child(_touch_mode_opt)
	box.add_child(mode_row)

	_aim_slider = HSlider.new()
	_aim_val = Label.new()
	box.add_child(_make_slider_row("Nişan Yardımı", _aim_slider, _aim_val, 0.0, 1.0, 0.05, func(val: float):
		if _syncing or _store == null:
			return
		_store.aim_assist = clampf(val, 0.0, 1.0)
		_aim_val.text = "%d%%" % roundi(_store.aim_assist * 100.0)
		_commit_store()
	))

	_touch_scale_slider = HSlider.new()
	_touch_scale_val = Label.new()
	box.add_child(_make_slider_row(
		"Buton Boyutu",
		_touch_scale_slider,
		_touch_scale_val,
		SettingsStore.MIN_TOUCH_SCALE,
		SettingsStore.MAX_TOUCH_SCALE,
		0.05,
		func(val: float):
			if _syncing or _store == null:
				return
			_store.touch_scale = clampf(val, SettingsStore.MIN_TOUCH_SCALE, SettingsStore.MAX_TOUCH_SCALE)
			_touch_scale_val.text = "%d%%" % roundi(_store.touch_scale * 100.0)
			_commit_store()
	))

	_dev_check = CheckBox.new()
	_dev_check.text = "Geliştirici Modu (F1-F11 kısayolları ve denge paneli)"
	_dev_check.focus_mode = Control.FOCUS_NONE
	_dev_check.toggled.connect(func(pressed: bool):
		if _syncing or _store == null:
			return
		_store.dev_mode = pressed
		_commit_store()
	)
	box.add_child(_dev_check)

	# Klavye kontrolleri referans kartı
	var card := PanelContainer.new()
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = COLOR_CARD
	card_style.border_color = Palette.PANEL_EDGE
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(10)
	card_style.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", card_style)
	box.add_child(card)

	var card_v := VBoxContainer.new()
	card_v.add_theme_constant_override("separation", 8)
	card.add_child(card_v)

	var card_title := Label.new()
	card_title.text = "Klavye ve Fare Kontrolleri"
	card_title.add_theme_font_size_override("font_size", 14)
	card_title.add_theme_color_override("font_color", COLOR_GOLD)
	card_v.add_child(card_title)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 4)
	card_v.add_child(grid)

	for pair in KEY_REFERENCE:
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 6)
		var key_lbl := Label.new()
		key_lbl.text = String(pair[0])
		key_lbl.custom_minimum_size.x = 84
		key_lbl.add_theme_font_size_override("font_size", 13)
		key_lbl.add_theme_color_override("font_color", COLOR_GOLD)
		row.add_child(key_lbl)
		var desc_lbl := Label.new()
		desc_lbl.text = String(pair[1])
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_lbl.add_theme_font_size_override("font_size", 13)
		desc_lbl.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
		row.add_child(desc_lbl)
		grid.add_child(row)

	return box


func _make_slider_row(
	label_text: String,
	slider: HSlider,
	value_lbl: Label,
	min_v: float,
	max_v: float,
	step_v: float,
	on_change: Callable
) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size.x = 180
	lbl.add_theme_color_override("font_color", Palette.HUD_TEXT)
	row.add_child(lbl)

	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(on_change)
	row.add_child(slider)

	value_lbl.custom_minimum_size.x = 50
	value_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	row.add_child(value_lbl)
	return row


func _select_tab(idx: int) -> void:
	_active_tab = clampi(idx, 0, _tab_pages.size() - 1)
	for i in _tab_pages.size():
		_tab_pages[i].visible = (i == _active_tab)
	for i in _tab_buttons.size():
		var b := _tab_buttons[i]
		var active := (i == _active_tab)
		var sb := StyleBoxFlat.new()
		sb.bg_color = COLOR_TAB_ACTIVE if active else COLOR_TAB_IDLE
		sb.border_color = COLOR_GOLD_BORDER if active else Palette.PANEL_EDGE
		sb.set_border_width_all(2 if active else 1)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(6)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.add_theme_color_override("font_color", COLOR_GOLD if active else Palette.HUD_TEXT)


func _update_layout() -> void:
	if not _built:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var sz := vp.get_visible_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	_panel.custom_minimum_size = Vector2(
		clampf(sz.x - 32.0, 320.0, 580.0),
		clampf(sz.y - 32.0, 280.0, 480.0)
	)


func _refresh_from_store() -> void:
	if not _built or _store == null:
		return
	_syncing = true
	_vol_slider.set_value_no_signal(_store.master_volume)
	_vol_val.text = "%d%%" % roundi(_store.master_volume * 100.0)
	_mute_check.set_pressed_no_signal(_store.muted)

	_fullscreen_check.set_pressed_no_signal(_store.fullscreen)
	_shake_slider.set_value_no_signal(_store.screen_shake)
	_shake_val.text = "%d%%" % roundi(_store.screen_shake * 100.0)
	_minimap_check.set_pressed_no_signal(_store.show_minimap)

	_touch_mode_opt.select(clampi(_store.touch_mode, SettingsStore.TOUCH_AUTO, SettingsStore.TOUCH_OFF))
	_aim_slider.set_value_no_signal(_store.aim_assist)
	_aim_val.text = "%d%%" % roundi(_store.aim_assist * 100.0)
	_touch_scale_slider.set_value_no_signal(_store.touch_scale)
	_touch_scale_val.text = "%d%%" % roundi(_store.touch_scale * 100.0)
	_dev_check.set_pressed_no_signal(_store.dev_mode)
	_syncing = false


func _on_reset_pressed() -> void:
	if _store == null:
		return
	_store.reset_defaults()
	_refresh_from_store()
	_commit_store()


func _on_store_changed() -> void:
	if not _syncing:
		_refresh_from_store()


func _commit_store() -> void:
	if _store == null:
		return
	_syncing = true
	_store.apply_audio_and_display()
	_store.save_to(save_path)
	_store.changed.emit()
	_syncing = false
