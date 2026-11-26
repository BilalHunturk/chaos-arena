class_name MenuUi
extends CanvasLayer
## Ana Menü ekranı: Oyuncu adı, Oda Aç (Host), 4 harfli Oda Koduyla Katıl ve Tek Kişilik Antrenman.

signal solo_requested(player_name: String)
signal host_requested(player_name: String, port: int)
signal join_requested(player_name: String, url: String, code: String)

const PREFS_PATH := "user://player.json"

var _root := Control.new()
var _name_edit := LineEdit.new()
var _url_edit := LineEdit.new()
var _code_edit := LineEdit.new()
var _port_edit := LineEdit.new()
var _status := Label.new()


func _ready() -> void:
	layer = 20
	_build()
	_load_prefs()
	_read_web_query()


## Tarayıcı adresindeki ?oda=XXXX ve ?sunucu=wss://... parametrelerini otomatik doldurur!
func _read_web_query() -> void:
	if not OS.has_feature("web"):
		return
	var code := str(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('oda') || ''"))
	if code != "":
		_code_edit.text = NetRoom.normalize_code(code)
	var srv := str(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('sunucu') || ''"))
	if srv != "":
		_url_edit.text = srv


func is_open() -> bool:
	return _root.visible


func show_menu(msg := "") -> void:
	_root.visible = true
	set_status(msg)


func hide_menu() -> void:
	_root.visible = false


func set_status(msg: String, is_error := false) -> void:
	_status.text = msg
	_status.add_theme_color_override("font_color", Color("#fca5a5") if is_error else Color("#fde68a"))


func player_name() -> String:
	var n := _name_edit.text.strip_edges()
	return n if n != "" else "Oyuncu"


func _build() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.05, 0.08, 0.78)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.10, 0.14, 0.96)
	style.border_color = Palette.TEAM_ACCENT[0]
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(460, 420)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var title := Label.new()
	title.text = "KAOS ARENA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("#fde68a"))
	v.add_child(title)

	var sub := Label.new()
	sub.text = "3v3 Kaotik Bayrak Kapma · WebSocket Çok Oyunculu"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
	v.add_child(sub)

	# İsim alanı
	var name_row := HBoxContainer.new()
	var nl := Label.new()
	nl.text = "Adın:"
	nl.custom_minimum_size.x = 92
	name_row.add_child(nl)
	_name_edit.placeholder_text = "Oyuncu"
	_name_edit.max_length = 16
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_name_edit)
	v.add_child(name_row)

	v.add_child(HSeparator.new())

	# Oda Aç (Host)
	var host_row := HBoxContainer.new()
	host_row.add_theme_constant_override("separation", 8)
	var pl := Label.new()
	pl.text = "Port:"
	pl.custom_minimum_size.x = 46
	host_row.add_child(pl)
	_port_edit.text = "7777"
	_port_edit.custom_minimum_size.x = 76
	host_row.add_child(_port_edit)
	var host_btn := Button.new()
	host_btn.text = "ODA AÇ (Ev Sahibi)"
	host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_btn.modulate = Color("#86efac")
	host_btn.pressed.connect(func():
		_save_prefs()
		var p := clampi(int(_port_edit.text), 1024, 65535)
		host_requested.emit(player_name(), p))
	host_row.add_child(host_btn)
	v.add_child(host_row)

	v.add_child(HSeparator.new())

	# Odaya Katıl (Join)
	var url_row := HBoxContainer.new()
	var ul := Label.new()
	ul.text = "Sunucu:"
	ul.custom_minimum_size.x = 92
	url_row.add_child(ul)
	_url_edit.text = "ws://127.0.0.1:7777"
	_url_edit.placeholder_text = "ws://127.0.0.1:7777 veya wss://..."
	_url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	url_row.add_child(_url_edit)
	v.add_child(url_row)

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	var cl := Label.new()
	cl.text = "Oda Kodu:"
	cl.custom_minimum_size.x = 92
	join_row.add_child(cl)
	_code_edit.placeholder_text = "4 harf (ör. K7PR)"
	_code_edit.max_length = 6
	_code_edit.custom_minimum_size.x = 120
	join_row.add_child(_code_edit)
	var join_btn := Button.new()
	join_btn.text = "ODAYA KATIL"
	join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_btn.modulate = Color("#93c5fd")
	join_btn.pressed.connect(func():
		_save_prefs()
		join_requested.emit(player_name(), _url_edit.text, _code_edit.text))
	join_row.add_child(join_btn)
	v.add_child(join_row)

	v.add_child(HSeparator.new())

	# Tek Kişilik Antrenman
	var solo_btn := Button.new()
	solo_btn.text = "TEK KİŞİLİK ANTRENMAN (Botlarla Pratik)"
	solo_btn.custom_minimum_size.y = 38
	solo_btn.pressed.connect(func():
		_save_prefs()
		solo_requested.emit(player_name()))
	v.add_child(solo_btn)

	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_status)


func _save_prefs() -> void:
	var f := FileAccess.open(PREFS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"name": player_name(),
			"url": _url_edit.text.strip_edges(),
			"port": _port_edit.text.strip_edges(),
		}))


func _load_prefs() -> void:
	if not FileAccess.file_exists(PREFS_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(PREFS_PATH))
	if d is Dictionary:
		_name_edit.text = String(d.get("name", ""))
		if d.has("url") and String(d.url) != "":
			_url_edit.text = String(d.url)
		if d.has("port") and String(d.port) != "":
			_port_edit.text = String(d.port)
