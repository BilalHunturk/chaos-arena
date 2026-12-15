class_name LoadoutPanel
extends CanvasLayer
## Karakter ve Yetenek Seçim Paneli (Tab ile aç/kapa).
## Her karakterin 3 özgün yeteneğinden 2'sini Sağ Tık (Özel 1) ve Q/E (Özel 2) yuvalarına atar.

signal loadout_applied(char_id: StringName, slot1: StringName, slot2: StringName)

const CHAR_NAMES := {&"chain": "Zincirci", &"earth": "Toprakçı", &"blade": "Kılıççı", &"archer": "Kemankeş"}

const COLOR_BACKDROP := Color(0.05, 0.04, 0.07, 0.68)
const COLOR_PANEL := Color("#1c1924")
const COLOR_GOLD := Color("#fde68a")
const COLOR_GOLD_BORDER := Color("#d4a94e")
const COLOR_STATUS_ANYTIME := Color("#86efac")
const COLOR_STATUS_WINDOW := Color("#fde047")
const COLOR_STATUS_PENDING := Color("#7dd3fc")
const COLOR_STATUS_EXPIRED := Color("#fb923c")

var _built := false
var _root: Control
var _panel: PanelContainer
var _status_lbl: Label
var _status_style: StyleBoxFlat
var _char_buttons := {}
var _slot1_box: VBoxContainer
var _slot2_box: VBoxContainer
var _desc: Label
var _char_id: StringName = &"chain"
var _loadouts := {}  ## char_id -> [slot1, slot2]
var _status_text := ""
var _status_color := Color.TRANSPARENT


func _init() -> void:
	layer = 22


func _ready() -> void:
	for id in CharacterDefs.IDS:
		if not _loadouts.has(id):
			_loadouts[id] = CharacterDefs.default_loadout(id)
	_ensure_built()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_layout):
		vp.size_changed.connect(_update_layout)
	_update_layout()
	_refresh()


func is_open() -> bool:
	return _root != null and _root.visible


func toggle() -> void:
	_ensure_built()
	_root.visible = not _root.visible
	if _root.visible:
		_update_layout()
		_refresh()


func set_character(char_id: StringName) -> void:
	if not CharacterDefs.IDS.has(char_id):
		return
	_char_id = char_id
	if _built:
		_refresh()


func loadout_for(char_id: StringName) -> Array[StringName]:
	if not _loadouts.has(char_id):
		_loadouts[char_id] = CharacterDefs.default_loadout(char_id)
	return _loadouts[char_id]


func set_match_status(swap_window: float, pending_char: StringName, allow_anytime: bool) -> void:
	_ensure_built()
	var sw := swap_window if is_finite(swap_window) and swap_window > 0.0 else 0.0
	var next_text: String
	var next_color: Color
	if allow_anytime:
		next_text = "Lobi / Antrenman — Seçimin anında uygulanır"
		next_color = COLOR_STATUS_ANYTIME
	elif sw > 0.0:
		next_text = "Doğuş değişim süresi: %.1f sn (anında uygulanır)" % sw
		next_color = COLOR_STATUS_WINDOW
	elif pending_char != &"":
		next_text = "Süre doldu — Bir sonraki doğuşta: %s" % _char_display_name(pending_char)
		next_color = COLOR_STATUS_PENDING
	else:
		next_text = "Süre doldu — Yeni seçimin bir sonraki doğuşta uygulanır"
		next_color = COLOR_STATUS_EXPIRED

	if next_text != _status_text:
		_status_text = next_text
		_status_lbl.text = next_text
	if next_color != _status_color:
		_status_color = next_color
		_status_lbl.add_theme_color_override("font_color", next_color)
		if _status_style != null:
			_status_style.border_color = Color(next_color, 0.55)
			_status_style.bg_color = Color(next_color.r * 0.16, next_color.g * 0.16, next_color.b * 0.16, 0.72)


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
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", style)
	_panel.custom_minimum_size = Vector2(640, 390)
	center.add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)

	var title := Label.new()
	title.text = "KARAKTER VE YETENEK SEÇİMİ  (Tab)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	v.add_child(title)

	# Maç değişim durumu bilgi bandı (anında değişim / geri sayım / sonraki doğuş kuyruğu)
	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_style = StyleBoxFlat.new()
	_status_style.set_border_width_all(1)
	_status_style.set_corner_radius_all(8)
	_status_style.content_margin_left = 10
	_status_style.content_margin_right = 10
	_status_style.content_margin_top = 5
	_status_style.content_margin_bottom = 5
	_status_lbl.add_theme_stylebox_override("normal", _status_style)
	v.add_child(_status_lbl)

	# Karakter sekmeleri
	var char_row := HBoxContainer.new()
	char_row.add_theme_constant_override("separation", 10)
	v.add_child(char_row)
	_char_buttons.clear()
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

	_slot1_box = VBoxContainer.new()
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l1 := Label.new()
	l1.text = "ÖZEL 1  (Sağ Tık)"
	l1.add_theme_color_override("font_color", Color("#c4b5fd"))
	left.add_child(l1)
	left.add_child(_slot1_box)
	cols.add_child(left)

	_slot2_box = VBoxContainer.new()
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l2 := Label.new()
	l2.text = "ÖZEL 2  (Q / E)"
	l2.add_theme_color_override("font_color", Color("#7dd3fc"))
	right.add_child(l2)
	right.add_child(_slot2_box)
	cols.add_child(right)

	_desc = Label.new()
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size.y = 44
	_desc.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
	v.add_child(_desc)

	var close := Button.new()
	close.text = "Kapat ve Dövüşe Dön  (Tab / Esc)"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): _root.visible = false)
	v.add_child(close)

	set_match_status(0.0, &"", true)


func _update_layout() -> void:
	if not _built or _panel == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var sz := vp.get_visible_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	var w := maxf(260.0, minf(640.0, sz.x - 24.0))
	var h := maxf(240.0, minf(390.0, sz.y - 24.0))
	_panel.custom_minimum_size = Vector2(w, h)


func _refresh() -> void:
	if not _built:
		return
	for id in _char_buttons:
		var b: Button = _char_buttons[id]
		var active: bool = (id == _char_id)
		b.text = ("★ " if active else "") + CHAR_NAMES.get(id, String(id))
		b.modulate = COLOR_GOLD if active else Color(0.85, 0.85, 0.9)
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


static func _char_display_name(char_id: StringName) -> String:
	if CHAR_NAMES.has(char_id):
		return String(CHAR_NAMES[char_id])
	if CharacterDefs.IDS.has(char_id):
		return str(CharacterDefs.get_def(char_id).get("name", String(char_id)))
	return String(char_id)
