class_name LoadoutPanel
extends CanvasLayer
## Karakter ve Yetenek Seçim Paneli (Tab ile aç/kapa).
## Her karakterin 3 özgün yeteneğinden 2'sini Sağ Tık (Özel 1) ve Q/E (Özel 2) yuvalarına atar.

signal loadout_applied(char_id: StringName, slot1: StringName, slot2: StringName)

const CHAR_NAMES := {&"chain": "Zincirci", &"earth": "Toprakçı", &"blade": "Kılıççı", &"archer": "Kemankeş"}

var _root := Control.new()
var _panel := PanelContainer.new()
var _char_buttons := {}
var _slot1_box := VBoxContainer.new()
var _slot2_box := VBoxContainer.new()
var _desc := Label.new()
var _char_id: StringName = &"chain"
var _loadouts := {}  ## char_id -> [slot1, slot2]


func _ready() -> void:
	layer = 12
	for id in CharacterDefs.IDS:
		_loadouts[id] = CharacterDefs.default_loadout(id)
	_build()
	_root.visible = false
	_refresh()


func is_open() -> bool:
	return _root.visible


func toggle() -> void:
	_root.visible = not _root.visible
	if _root.visible:
		_refresh()


func set_character(char_id: StringName) -> void:
	if not CharacterDefs.IDS.has(char_id):
		return
	_char_id = char_id
	_refresh()


func loadout_for(char_id: StringName) -> Array[StringName]:
	if not _loadouts.has(char_id):
		_loadouts[char_id] = CharacterDefs.default_loadout(char_id)
	return _loadouts[char_id]


func _build() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.03, 0.06, 0.62)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.09, 0.13, 0.96)
	style.border_color = Palette.TEAM_ACCENT[0]
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(18)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.custom_minimum_size = Vector2(640, 390)
	center.add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_panel.add_child(v)

	var title := Label.new()
	title.text = "KARAKTER VE YETENEK SEÇİMİ  (Tab)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Palette.HUD_TEXT)
	v.add_child(title)

	# Karakter sekmeleri
	var char_row := HBoxContainer.new()
	char_row.add_theme_constant_override("separation", 10)
	v.add_child(char_row)
	for id in CharacterDefs.IDS:
		var b := Button.new()
		b.text = CHAR_NAMES.get(id, String(id))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			_char_id = id
			_emit_current()
			_refresh())
		char_row.add_child(b)
		_char_buttons[id] = b

	# İki yuva sütunu: Özel 1 (Sağ Tık) ve Özel 2 (Q / E)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l1 := Label.new()
	l1.text = "ÖZEL 1  (Sağ Tık)"
	l1.add_theme_color_override("font_color", Color("#c4b5fd"))
	left.add_child(l1)
	left.add_child(_slot1_box)
	cols.add_child(left)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l2 := Label.new()
	l2.text = "ÖZEL 2  (Q / E)"
	l2.add_theme_color_override("font_color", Color("#7dd3fc"))
	right.add_child(l2)
	right.add_child(_slot2_box)
	cols.add_child(right)

	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size.y = 48
	_desc.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
	v.add_child(_desc)

	var close := Button.new()
	close.text = "Kapat ve Dövüşe Dön  (Tab / Esc)"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): _root.visible = false)
	v.add_child(close)


func _refresh() -> void:
	for id in _char_buttons:
		var b: Button = _char_buttons[id]
		var active: bool = (id == _char_id)
		b.text = ("★ " if active else "") + CHAR_NAMES.get(id, String(id))
		b.modulate = Color("#fde68a") if active else Color(0.85, 0.85, 0.9)
	_rebuild_slot(_slot1_box, 0)
	_rebuild_slot(_slot2_box, 1)
	var cur := loadout_for(_char_id)
	var i1 := CharacterDefs.ability_info(cur[0])
	var i2 := CharacterDefs.ability_info(cur[1])
	_desc.text = "• %s: %s\n• %s: %s" % [i1.name, i1.desc, i2.name, i2.desc]


func _rebuild_slot(box: VBoxContainer, slot_idx: int) -> void:
	for c in box.get_children():
		c.queue_free()
	var pool := CharacterDefs.ability_pool(_char_id)
	var cur := loadout_for(_char_id)
	for ab in pool:
		var info := CharacterDefs.ability_info(ab)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var selected := cur[slot_idx] == ab
		var other_slot := cur[1 - slot_idx] == ab
		b.text = ("✓ " if selected else ("↔ " if other_slot else "○ ")) + str(info.name)
		b.tooltip_text = str(info.desc)
		b.modulate = Color("#86efac") if selected else Color(0.9, 0.9, 0.95)
		b.pressed.connect(func(): _pick(slot_idx, ab))
		box.add_child(b)


func _pick(slot_idx: int, ab: StringName) -> void:
	var cur := loadout_for(_char_id)
	if cur[slot_idx] == ab:
		return
	if cur[1 - slot_idx] == ab:
		# Aynı yetenek diğer yuvadaysa iki yuvanın yerini değiştir!
		cur[1 - slot_idx] = cur[slot_idx]
	cur[slot_idx] = ab
	_emit_current()
	_refresh()


func _emit_current() -> void:
	var cur := loadout_for(_char_id)
	loadout_applied.emit(_char_id, cur[0], cur[1])
