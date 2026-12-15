class_name LobbyUi
extends CanvasLayer
## Oynanabilir Antrenman Lobisi üst şeridi ve Çok Oyunculu Maç Sonu rövanş çubuğu.
## Oyuncular lobi açıkken arenada serbestçe koşup dövüşebilir!

signal team_picked(team: int)
signal map_picked(map_idx: int)
signal mode_picked(mode_idx: int)
signal fill_bots_toggled(enabled: bool)
signal loadout_requested()
signal start_requested()
signal rematch_requested()
signal shuffle_rematch_requested()
signal return_lobby_requested()
signal leave_requested()
signal solo_rematch_requested()
signal solo_next_mode_requested()

const MAP_LABELS := ["Kaos Vadisi (CS x LoL)", "Hisar ve Çarşı", "Surlar (Simetrik)"]
const CHAR_SHORT := {&"chain": "Zincirci", &"earth": "Toprakçı", &"blade": "Kılıççı", &"archer": "Kemankeş"}

var _lobby_panel := PanelContainer.new()
var _post_panel := PanelContainer.new()
var _code_label := Label.new()
var _blue_list := Label.new()
var _red_list := Label.new()
var _map_opt := OptionButton.new()
var _mode_opt := OptionButton.new()
var _start_btn := Button.new()
var _fill_bots_cb := CheckBox.new()
var _host_controls := VBoxContainer.new()
var _room_code := ""
var _post_summary_lbl := Label.new()
var _post_host_box := HBoxContainer.new()
var _post_solo_box := HBoxContainer.new()
var _post_wait_lbl := Label.new()


func _ready() -> void:
	layer = 15
	_build_lobby()
	_build_post()
	hide_all()


func hide_all() -> void:
	_lobby_panel.visible = false
	_post_panel.visible = false


func sync(room: NetRoom, local_id: int, is_networked: bool) -> void:
	if not is_networked:
		hide_all()
		return
	var is_host := (room.host_id == local_id)
	_lobby_panel.visible = (room.state == NetRoom.STATE_LOBBY)
	_post_panel.visible = (room.state == NetRoom.STATE_POST)

	_room_code = room.code
	_code_label.text = "ODA KODU: %s" % room.code
	var b_lines: PackedStringArray = []
	var r_lines: PackedStringArray = []
	var ids := room.players.keys()
	ids.sort()
	for id in ids:
		var p: Dictionary = room.players[id]
		var wins: int = int(room.session_wins.get(id, 0))
		var tag := "%s (%s)%s%s" % [
			p.name, CHAR_SHORT.get(p.char_id, String(p.char_id)),
			" ★" if id == room.host_id else "",
			" [%dG]" % wins if wins > 0 else "",
		]
		if int(p.team) == 0:
			b_lines.append(tag)
		else:
			r_lines.append(tag)
	_blue_list.text = "MAVİ (%d/3):\n%s" % [b_lines.size(), "\n".join(b_lines) if not b_lines.is_empty() else "—"]
	_red_list.text = "KIRMIZI (%d/3):\n%s" % [r_lines.size(), "\n".join(r_lines) if not r_lines.is_empty() else "—"]

	if _map_opt.selected != room.map_index and room.map_index >= 0 and room.map_index < _map_opt.item_count:
		_map_opt.select(room.map_index)
	if _mode_opt.selected != room.mode_index and room.mode_index >= 0 and room.mode_index < _mode_opt.item_count:
		_mode_opt.select(room.mode_index)
	_fill_bots_cb.set_pressed_no_signal(room.fill_bots)
	_host_controls.visible = is_host
	_post_host_box.visible = is_host
	_post_solo_box.visible = false
	_post_wait_lbl.visible = not is_host
	_post_summary_lbl.visible = false


func sync_solo_post(world: World, local_id: int) -> void:
	_lobby_panel.visible = false
	if world == null or world.ctf.winner == -1:
		_post_panel.visible = false
		return
	var ctf := world.ctf
	var winner_txt := "BERABERE!"
	if ctf.winner == 0:
		winner_txt = "MAVİ KAZANDI!"
	elif ctf.winner == 1:
		winner_txt = "KIRMIZI KAZANDI!"
	var score_txt := "%d%% - %d%%" % [int(ctf.koth_progress[0]), int(ctf.koth_progress[1])] if ctf.mode == CtfRules.MODE_KOTH else "%d - %d" % [ctf.score[0], ctf.score[1]]
	var ferman_txt := ""
	if world.fighters.has(local_id):
		var me: Fighter = world.fighters[local_id]
		if not me.fermans.is_empty():
			var names: PackedStringArray = []
			for fid in me.fermans:
				names.append(String(FermanDefs.get_info(fid).name))
			ferman_txt = "  ·  Fermanlar: %s" % ", ".join(names)
	_post_summary_lbl.text = "%s  (%s · %s)%s" % [winner_txt, CtfRules.MODE_NAMES[ctf.mode], score_txt, ferman_txt]
	_post_summary_lbl.visible = true
	_post_host_box.visible = false
	_post_wait_lbl.visible = false
	_post_solo_box.visible = true
	_post_panel.visible = true


func _build_lobby() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.12, 0.88)
	style.border_color = Palette.TEAM_ACCENT[0]
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(10)
	_lobby_panel.add_theme_stylebox_override("panel", style)
	_lobby_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_lobby_panel.offset_left = -376 if OS.has_feature("web") else -360
	_lobby_panel.offset_right = -12
	_lobby_panel.offset_top = 56
	_lobby_panel.offset_bottom = 324
	add_child(_lobby_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_lobby_panel.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	_code_label.text = "ODA KODU: ----"
	_code_label.add_theme_font_size_override("font_size", 18)
	_code_label.add_theme_color_override("font_color", Color("#fde047"))
	_code_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_code_label)
	var copy_btn := Button.new()
	copy_btn.text = "Kopyala"
	copy_btn.focus_mode = Control.FOCUS_NONE
	copy_btn.pressed.connect(func(): DisplayServer.clipboard_set(_room_code if _room_code != "" else _code_label.text.replace("ODA KODU: ", "")))
	head.add_child(copy_btn)
	if OS.has_feature("web"):
		var invite_btn := Button.new()
		invite_btn.text = "Davet Linki"
		invite_btn.focus_mode = Control.FOCUS_NONE
		invite_btn.pressed.connect(_copy_invite_link)
		head.add_child(invite_btn)
	v.add_child(head)

	var tip := Label.new()
	tip.text = "Antrenman Lobisi: Beklerken koşup dövüşebilirsin!"
	tip.add_theme_font_size_override("font_size", 11)
	tip.add_theme_color_override("font_color", Palette.HUD_TEXT_DIM)
	v.add_child(tip)

	var teams := HBoxContainer.new()
	teams.add_theme_constant_override("separation", 10)
	_blue_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_blue_list.add_theme_color_override("font_color", Color("#93c5fd"))
	_blue_list.add_theme_font_size_override("font_size", 12)
	teams.add_child(_blue_list)
	_red_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_red_list.add_theme_color_override("font_color", Color("#fca5a5"))
	_red_list.add_theme_font_size_override("font_size", 12)
	teams.add_child(_red_list)
	v.add_child(teams)

	var act := HBoxContainer.new()
	act.add_theme_constant_override("separation", 6)
	var b_btn := Button.new()
	b_btn.text = "Maviye Geç"
	b_btn.focus_mode = Control.FOCUS_NONE
	b_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_btn.pressed.connect(func(): team_picked.emit(0))
	act.add_child(b_btn)
	var r_btn := Button.new()
	r_btn.text = "Kırmızıya Geç"
	r_btn.focus_mode = Control.FOCUS_NONE
	r_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_btn.pressed.connect(func(): team_picked.emit(1))
	act.add_child(r_btn)
	var lo_btn := Button.new()
	lo_btn.text = "Yetenek (Tab)"
	lo_btn.focus_mode = Control.FOCUS_NONE
	lo_btn.pressed.connect(func(): loadout_requested.emit())
	act.add_child(lo_btn)
	v.add_child(act)

	# Ev sahibi kontrolleri: Mod + Harita seçimi + Maçı Başlat + Botlarla Doldur
	_host_controls.add_theme_constant_override("separation", 6)
	var host_row := HBoxContainer.new()
	host_row.add_theme_constant_override("separation", 6)
	_mode_opt.focus_mode = Control.FOCUS_NONE
	for mn in CtfRules.MODE_NAMES:
		_mode_opt.add_item(mn)
	_mode_opt.item_selected.connect(func(i: int): mode_picked.emit(i))
	host_row.add_child(_mode_opt)
	_map_opt.focus_mode = Control.FOCUS_NONE
	_map_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lbl in MAP_LABELS:
		_map_opt.add_item(lbl)
	_map_opt.item_selected.connect(func(i: int): map_picked.emit(i))
	host_row.add_child(_map_opt)
	_start_btn.text = "BAŞLAT"
	_start_btn.focus_mode = Control.FOCUS_NONE
	_start_btn.modulate = Color("#86efac")
	_start_btn.pressed.connect(func(): start_requested.emit())
	host_row.add_child(_start_btn)
	_host_controls.add_child(host_row)
	_fill_bots_cb.text = "Botlarla Doldur (3v3)"
	_fill_bots_cb.focus_mode = Control.FOCUS_NONE
	_fill_bots_cb.toggled.connect(func(on: bool): fill_bots_toggled.emit(on))
	_host_controls.add_child(_fill_bots_cb)
	v.add_child(_host_controls)

	var leave_btn := Button.new()
	leave_btn.text = "Odadan Çık"
	leave_btn.focus_mode = Control.FOCUS_NONE
	leave_btn.pressed.connect(func(): leave_requested.emit())
	v.add_child(leave_btn)


func _copy_invite_link() -> void:
	if not OS.has_feature("web") or _room_code == "":
		return
	var raw_origin: Variant = JavaScriptBridge.eval("window.location.origin || ''")
	var origin := (raw_origin as String).strip_edges().trim_suffix("/") if raw_origin is String else ""
	if origin == "":
		return
	var url := "%s/?oda=%s" % [origin, _room_code]
	DisplayServer.clipboard_set(url)
	JavaScriptBridge.eval("navigator.clipboard && navigator.clipboard.writeText(%s).catch(function(){})" % JSON.stringify(url))


func _build_post() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.12, 0.94)
	style.border_color = Color("#fde047")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(10)
	_post_panel.add_theme_stylebox_override("panel", style)
	_post_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_post_panel.offset_left = -320
	_post_panel.offset_right = 320
	_post_panel.offset_top = -112
	_post_panel.offset_bottom = -20
	add_child(_post_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_post_panel.add_child(v)

	_post_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_post_summary_lbl.add_theme_font_size_override("font_size", 14)
	_post_summary_lbl.add_theme_color_override("font_color", Color("#fde047"))
	_post_summary_lbl.visible = false
	v.add_child(_post_summary_lbl)

	_post_host_box.add_theme_constant_override("separation", 8)
	var b1 := Button.new()
	b1.text = "TEKRAR OYNA"
	b1.focus_mode = Control.FOCUS_NONE
	b1.modulate = Color("#86efac")
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b1.pressed.connect(func(): rematch_requested.emit())
	_post_host_box.add_child(b1)

	var b2 := Button.new()
	b2.text = "Takımları Karıştır"
	b2.focus_mode = Control.FOCUS_NONE
	b2.pressed.connect(func(): shuffle_rematch_requested.emit())
	_post_host_box.add_child(b2)

	var b3 := Button.new()
	b3.text = "Lobiye Dön"
	b3.focus_mode = Control.FOCUS_NONE
	b3.pressed.connect(func(): return_lobby_requested.emit())
	_post_host_box.add_child(b3)

	var b4 := Button.new()
	b4.text = "Çık"
	b4.focus_mode = Control.FOCUS_NONE
	b4.pressed.connect(func(): leave_requested.emit())
	_post_host_box.add_child(b4)
	v.add_child(_post_host_box)

	_post_solo_box.add_theme_constant_override("separation", 8)
	_post_solo_box.visible = false
	var sb1 := Button.new()
	sb1.text = "TEKRAR OYNA (R)"
	sb1.focus_mode = Control.FOCUS_NONE
	sb1.modulate = Color("#86efac")
	sb1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb1.pressed.connect(func(): solo_rematch_requested.emit())
	_post_solo_box.add_child(sb1)
	var sb2 := Button.new()
	sb2.text = "Sonraki Mod (F10)"
	sb2.focus_mode = Control.FOCUS_NONE
	sb2.pressed.connect(func(): solo_next_mode_requested.emit())
	_post_solo_box.add_child(sb2)
	var sb3 := Button.new()
	sb3.text = "Ana Menü"
	sb3.focus_mode = Control.FOCUS_NONE
	sb3.pressed.connect(func(): leave_requested.emit())
	_post_solo_box.add_child(sb3)
	v.add_child(_post_solo_box)

	_post_wait_lbl.text = "Ev sahibinin rövanşı başlatması bekleniyor..."
	_post_wait_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_post_wait_lbl.add_theme_color_override("font_color", Color("#fde68a"))
	v.add_child(_post_wait_lbl)
