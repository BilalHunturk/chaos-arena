class_name FermanUi
extends CanvasLayer
## Tur arası 3 kartlık Ferman Seçimi paneli (ROUNDS x Hades).
## Tıklama veya 1 / 2 / 3 tuşlarıyla anında seçilir; 7 sn sonunda otomatik 1. kart alınır.

signal ferman_chosen(ferman_id: StringName)

const AUTO_PICK_TIME := 7.0

var _panel := PanelContainer.new()
var _cards_row := HBoxContainer.new()
var _timer_lbl := Label.new()
var _choices: Array[StringName] = []
var _time_left := 0.0


func _ready() -> void:
	layer = 16
	_build()
	_update_layout()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


func offer(choices: Array[StringName]) -> void:
	if choices.is_empty():
		return
	_choices = choices.duplicate()
	_time_left = AUTO_PICK_TIME
	_rebuild_cards()
	_update_layout()
	_panel.visible = true


func hide_offer() -> void:
	_panel.visible = false
	_choices.clear()


func _process(delta: float) -> void:
	if not _panel.visible:
		return
	_update_layout()
	_time_left -= delta
	_timer_lbl.text = "FERMAN SEÇ (1 / 2 / 3 veya tıkla)  ·  %.0f sn" % ceilf(maxf(_time_left, 0.0))
	if _time_left <= 0.0 and not _choices.is_empty():
		_pick(0)


func _update_layout() -> void:
	var vp_node := get_viewport()
	if vp_node == null:
		return
	var vp := vp_node.get_visible_rect().size
	if vp.x <= 0.0:
		return
	var half_w := maxf(minf(340.0, vp.x * 0.5 - 16.0), 120.0)
	_panel.offset_left = -half_w
	_panel.offset_right = half_w
	_panel.offset_top = 122.0
	_panel.offset_bottom = 274.0


func _unhandled_input(event: InputEvent) -> void:
	if not _panel.visible or not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_1: _pick(0); get_viewport().set_input_as_handled()
		KEY_2: _pick(1); get_viewport().set_input_as_handled()
		KEY_3: _pick(2); get_viewport().set_input_as_handled()


func _pick(idx: int) -> void:
	if idx < 0 or idx >= _choices.size():
		return
	var chosen := _choices[idx]
	hide_offer()
	ferman_chosen.emit(chosen)


func _build() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.13, 0.94)
	style.border_color = Color("#facc15")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_panel.offset_left = -340
	_panel.offset_right = 340
	_panel.offset_top = 122
	_panel.offset_bottom = 274
	add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)

	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.add_theme_font_size_override("font_size", 16)
	_timer_lbl.add_theme_color_override("font_color", Color("#fde047"))
	v.add_child(_timer_lbl)

	_cards_row.add_theme_constant_override("separation", 10)
	_cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_cards_row)


func _rebuild_cards() -> void:
	for c in _cards_row.get_children():
		c.queue_free()
	for i in _choices.size():
		var id := _choices[i]
		var info := FermanDefs.get_info(id)
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.text = "[%d]  %s\n(%s)\n\n%s" % [i + 1, info.name, info.tag, info.desc]
		btn.modulate = Color(String(info.color)).lerp(Color.WHITE, 0.35)
		var idx := i
		btn.pressed.connect(func(): _pick(idx))
		_cards_row.add_child(btn)
