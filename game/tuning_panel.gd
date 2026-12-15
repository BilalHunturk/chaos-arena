class_name TuningPanel
extends CanvasLayer
## Sağ üstte sürüklenebilir ayar paneli (F12 aç/kapa, yalnızca geliştirici modunda). Genel ayarları (Tuning'deki `static var`'lar)
## ve karakter tanımlarını (CharacterDefs canlı sözlükleri) oyun sürerken değiştirir.
## Değişiklikler user://tuning.json'a kaydedilir, bir sonraki açılışta geri yüklenir.
## "Sıfırla" koddaki değerlere döner; "Kopyala" değişen değerleri panoya metin olarak yazar.

const SAVE_PATH := "user://tuning.json"
const TUNING: Script = preload("res://sim/tuning.gd")  ## static var'lara adla erişim (Tuning.get sınıfta çağrılamaz)
const WIDTH := 380.0
const BODY_HEIGHT := 420.0
const MARGIN := 12.0
const SAVE_DELAY := 0.5
const CHANGED_COLOR := Color("#facc15")
const CHAR_NAMES := {&"chain": "Zincirci", &"earth": "Toprakçı", &"blade": "Kılıççı", &"archer": "Kemankeş"}

## [Tuning adı, etiket, en az, en çok, adım]
const GLOBALS := [
	["ATTACK_TIME_SCALE", "Saldırı yavaşlığı (çarpan)", 0.5, 4.0, 0.05],
	["HITSTOP_LIGHT", "Vuruş donması: hafif (sn)", 0.0, 0.3, 0.005],
	["HITSTOP_HEAVY", "Vuruş donması: ağır (sn)", 0.0, 0.3, 0.005],
	["HITSTOP_KILL", "Vuruş donması: öldüren (sn)", 0.0, 0.3, 0.005],
	["KNOCKBACK_SPEED", "İtme hızı", 100.0, 4000.0, 10.0],
	["HIT_SLOW_TIME", "İsabet yavaşlatması (sn)", 0.0, 1.0, 0.01],
	["HIT_SLOW_MULT", "İsabet yavaşlatma çarpanı", 0.1, 1.0, 0.05],
	["RUN_SPEED_MULT", "Koşu hızı (tüm karakterler, çarpan)", 0.5, 1.5, 0.05],
	["DASH_CHARGES", "Dash hakkı", 1, 4, 1],
	["DASH_COOLDOWN", "Dash dolma süresi (sn)", 0.2, 6.0, 0.05],
	["DASH_SPEED", "Dash hızı", 500.0, 5000.0, 10.0],
	["DASH_TIME", "Dash süresi (sn)", 0.05, 0.4, 0.01],
	["JUMP_VELOCITY", "Zıplama gücü", 500.0, 2500.0, 10.0],
	["GRAVITY", "Yerçekimi", 1000.0, 8000.0, 50.0],
	["RESPAWN_TIME", "Yeniden doğma (sn)", 0.0, 6.0, 0.1],
	["FLAG_RETURN_TIME", "Bayrak dönüş süresi (sn)", 2.0, 60.0, 1.0],
	["MATCH_TIME", "Maç süresi (sn, R ile)", 30.0, 600.0, 10.0],
	["OVERTIME_TIME", "Uzatma süresi (sn, R ile)", 10.0, 180.0, 5.0],
]

## Karakter anahtarlarını okunur etikete çevirmek için sözcükler.
const LABELS := {"run_speed": "Koşu hızı", "hp": "Can", "swing_window": "Kombo zincir aralığı",
	"combo_window": "Kombo zincir aralığı", "combo_hit_cd": "Kombo bekleme"}
const WORDS := {
	"swing": "savurma", "combo": "kombo", "hook": "kanca", "rock": "taş", "wall": "duvar", "lunge": "atılma",
	"whirl": "girdap", "anchor": "çapa", "crescent": "hilal", "echo": "yankı", "fissure": "yarık", "orbit": "çember",
	"windup": "hazırlık", "active": "vuruş", "recovery": "toparlanma", "cd": "bekleme", "hit": "vuruş",
	"damage": "hasar", "range": "menzil", "arc": "yay", "deg": "(°)", "knockback": "itme", "root": "öne adım",
	"window": "zincir aralığı", "speed": "hız", "run": "koşu", "hp": "can", "pull": "çekme", "max": "en çok",
	"time": "süre", "stop": "durma", "gap": "mesafe", "radius": "yarıçap", "life": "ömür",
	"distance": "mesafe", "bleed": "kanama", "pct": "oranı", "interval": "aralığı", "duration": "süre",
	"tick": "aralık", "tether": "bağ", "shatter": "şarapnel", "pop": "fırlatma", "vel": "hız",
	"launch": "zıplatma", "slam": "çakılma", "height": "yükseklik", "count": "adet", "leap": "sıçrama",
	"burst": "patlama", "delay": "gecikme", "width": "genişlik", "detonate": "patlatma", "bonus": "ek",
	"finisher": "bitirici", "move": "hareket", "mult": "çarpan",
}

var dev_enabled := false:
	set(v):
		dev_enabled = v
		if not dev_enabled:
			_panel.visible = false
var _global_defaults := {}
var _panel := PanelContainer.new()
var _body := VBoxContainer.new()
var _rows := VBoxContainer.new()
var _char_pick := OptionButton.new()
var _collapse := Button.new()
var _char_id: StringName = &"chain"
var _dragging := false
var _save_timer := -1.0
var _placed := false


func _ready() -> void:
	layer = 10
	for g in GLOBALS:
		_global_defaults[g[0]] = TUNING.get(g[0])
	_load()
	_build()
	_rebuild_rows()
	_panel.visible = false


## Oyuncunun karakteri değişince panel o karakterin değerlerini gösterir.
func follow_character(char_id: StringName) -> void:
	if char_id == _char_id:
		return
	_char_id = char_id
	var idx := CharacterDefs.IDS.find(char_id)
	if idx >= 0 and idx < _char_pick.item_count:
		_char_pick.select(idx)
	_rebuild_rows()


func _unhandled_input(event: InputEvent) -> void:
	if not dev_enabled:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F12:
		_panel.visible = not _panel.visible
		if is_inside_tree():
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _placed and _panel.size.x > 0.0:  # ilk yerleşim: sağ üst köşe
		_panel.position = Vector2(_panel.get_viewport_rect().size.x - _panel.size.x - MARGIN, MARGIN)
		_placed = true
	if _save_timer >= 0.0:
		_save_timer -= delta
		if _save_timer < 0.0:
			_save()


# --- Arayüz ------------------------------------------------------------

func _build() -> void:
	var theme := Theme.new()
	theme.default_font_size = 13
	_panel.theme = theme
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.PANEL
	style.border_color = Palette.PANEL_EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(8)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.custom_minimum_size.x = WIDTH
	add_child(_panel)

	var outer := VBoxContainer.new()
	_panel.add_child(outer)

	# Başlık çubuğu: sürükleyerek taşınır.
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	bar.gui_input.connect(_on_bar_input)
	outer.add_child(bar)
	var title := Label.new()
	title.text = "⚙ Ayarlar  (F12)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	title.add_theme_color_override("font_color", Palette.HUD_TEXT)
	bar.add_child(title)
	_collapse.text = "–"
	_collapse.focus_mode = Control.FOCUS_NONE
	_collapse.custom_minimum_size = Vector2(28, 0)
	_collapse.pressed.connect(func(): _body.visible = not _body.visible; _collapse.text = "–" if _body.visible else "+")
	bar.add_child(_collapse)

	outer.add_child(_body)
	var buttons := HBoxContainer.new()
	_body.add_child(buttons)
	_char_pick.focus_mode = Control.FOCUS_NONE
	for id in CharacterDefs.IDS:
		_char_pick.add_item(CHAR_NAMES.get(id, String(id)))
	_char_pick.select(CharacterDefs.IDS.find(_char_id))
	_char_pick.item_selected.connect(func(i: int): _char_id = CharacterDefs.IDS[i]; _rebuild_rows())
	_char_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(_char_pick)
	buttons.add_child(_button("Kopyala", _copy, "Değişen değerleri panoya yazar"))
	buttons.add_child(_button("Sıfırla", _reset_all, "Tüm değerleri koddaki hâline döndürür"))

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH, BODY_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)


func _button(text: String, cb: Callable, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _on_bar_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		var vp := _panel.get_viewport_rect().size
		var p: Vector2 = _panel.position + (event as InputEventMouseMotion).relative
		_panel.position = Vector2(clampf(p.x, 0.0, vp.x - 60.0), clampf(p.y, 0.0, vp.y - 30.0))


func _rebuild_rows() -> void:
	if _global_defaults.is_empty():
		return
	for c in _rows.get_children():
		c.queue_free()
	_header("Genel")
	for g in GLOBALS:
		var gname: String = g[0]
		var is_int: bool = _global_defaults[gname] is int
		_add_row(g[1], gname, TUNING.get(gname), _global_defaults[gname], g[2], g[3], g[4],
			func(v): TUNING.set(gname, int(round(v)) if is_int else v))
	_header(CHAR_NAMES.get(_char_id, String(_char_id)))
	var live := CharacterDefs.get_def(_char_id)
	var base: Dictionary = CharacterDefs.DEFS[_char_id]
	for key: String in base:
		var dv = base[key]
		if dv is Array:
			for i in dv.size():
				_add_def_row(key, i, live[key][i], dv[i])
		elif (dv is float or dv is int) and not (key.ends_with("_active") and dv == 0):
			_add_def_row(key, -1, live[key], dv)


func _add_def_row(key: String, index: int, value: Variant, default: Variant) -> void:
	var label := _label_for(key) + ("" if index < 0 else " %d" % (index + 1))
	var lo := 0.0
	var hi := _range_max(key, float(default))
	var step := 1.0 if default is int else _step_for(hi)
	var live := CharacterDefs.get_def(_char_id)
	var setter := func(v):
		var out = int(round(v)) if default is int else v
		if index < 0:
			live[key] = out
		else:
			live[key][index] = out
	_add_row(label, key if index < 0 else "%s[%d]" % [key, index], value, default, lo, hi, step, setter)


func _header(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Palette.TEAM_ACCENT[0])
	l.add_theme_font_size_override("font_size", 14)
	_rows.add_child(l)


func _add_row(label: String, tip: String, value: Variant, default: Variant, lo: float, hi: float, step: float, setter: Callable) -> void:
	var row := HBoxContainer.new()
	row.tooltip_text = "%s  (kod: %s)" % [tip, _fmt(default)]
	var name_l := Label.new()
	name_l.text = label
	name_l.custom_minimum_size.x = 168
	name_l.clip_text = true
	name_l.mouse_filter = Control.MOUSE_FILTER_PASS
	name_l.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
	row.add_child(name_l)
	var slider := HSlider.new()
	slider.focus_mode = Control.FOCUS_NONE
	slider.scrollable = false  # tekerlek listeyi kaydırsın, değeri değiştirmesin
	slider.min_value = lo
	slider.max_value = maxf(hi, float(value))
	slider.step = step
	slider.value = float(value)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var val_l := Label.new()
	val_l.custom_minimum_size.x = 58
	val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val_l)
	var refresh := func(v: float):
		val_l.text = _fmt(int(round(v)) if default is int else v)
		var changed := absf(v - float(default)) > step * 0.5
		val_l.add_theme_color_override("font_color", CHANGED_COLOR if changed else Palette.HUD_TEXT)
	refresh.call(float(value))
	slider.value_changed.connect(func(v: float):
		setter.call(v)
		refresh.call(v)
		_save_timer = SAVE_DELAY)
	_rows.add_child(row)


# --- Yardımcılar -------------------------------------------------------

static func _label_for(key: String) -> String:
	if LABELS.has(key):
		return LABELS[key]
	var parts: PackedStringArray = []
	for tok in key.split("_"):
		var word := tok.rstrip("0123456789")
		var num := tok.substr(word.length())
		var t: String = WORDS.get(word, word)
		parts.append(t + (" " + num if num != "" else ""))
	var s := " ".join(parts)
	return s.left(1).to_upper() + s.substr(1)


static func _range_max(key: String, default: float) -> float:
	if key.ends_with("arc_deg"):
		return 360.0
	if key.ends_with("pct"):
		return 0.2
	if default <= 0.0:
		return 60.0 * Tuning.CHAR_SCALE if key.ends_with("root") else 1.0
	return default * (4.0 if default < 1.0 else 3.0)


static func _step_for(hi: float) -> float:
	return pow(10.0, floorf(log(hi) / log(10.0)) - 2.0)


static func _fmt(v: Variant) -> String:
	return str(v) if v is int else String.num(float(v), 3)


# --- Kayıt -------------------------------------------------------------

## Koddan farklı değerler: {"globals": {ad: değer}, "defs": {karakter: {anahtar: değer}}}
func _changes() -> Dictionary:
	var globals := {}
	for g in GLOBALS:
		var v = TUNING.get(g[0])
		if v != _global_defaults[g[0]]:
			globals[g[0]] = v
	var defs := {}
	for id in CharacterDefs.IDS:
		var live := CharacterDefs.get_def(id)
		var base: Dictionary = CharacterDefs.DEFS[id]
		var d := {}
		for k in base:
			if live[k] != base[k]:
				d[k] = live[k]
		if not d.is_empty():
			defs[String(id)] = d
	return {"globals": globals, "defs": defs}


func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_changes(), "\t"))


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary:
		return
	var globals: Dictionary = data.get("globals", {})
	for g in GLOBALS:
		if globals.has(g[0]):
			var dv = _global_defaults[g[0]]
			TUNING.set(g[0], int(globals[g[0]]) if dv is int else float(globals[g[0]]))
	var defs: Dictionary = data.get("defs", {})
	for id_s in defs:
		var id := StringName(id_s)
		if not CharacterDefs.IDS.has(id):
			continue
		var live := CharacterDefs.get_def(id)
		var base: Dictionary = CharacterDefs.DEFS[id]
		for k in defs[id_s]:
			if not base.has(k):
				continue
			var v = defs[id_s][k]
			if base[k] is Array and v is Array and v.size() == base[k].size():
				for i in v.size():
					live[k][i] = int(v[i]) if base[k][i] is int else float(v[i])
			elif base[k] is int or base[k] is float:
				live[k] = int(v) if base[k] is int else float(v)


func _reset_all() -> void:
	for g in GLOBALS:
		TUNING.set(g[0], _global_defaults[g[0]])
	CharacterDefs.reset_live()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	_save_timer = -1.0
	_rebuild_rows()


func _copy() -> void:
	var c := _changes()
	var lines: PackedStringArray = []
	for k in c.globals:
		lines.append("Genel  %s = %s" % [k, _fmt(c.globals[k])])
	for id_s in c.defs:
		for k in c.defs[id_s]:
			var v = c.defs[id_s][k]
			lines.append("%s  %s = %s" % [CHAR_NAMES.get(StringName(id_s), id_s), k, str(v) if v is Array else _fmt(v)])
	DisplayServer.clipboard_set("\n".join(lines) if not lines.is_empty() else "Değişiklik yok")
