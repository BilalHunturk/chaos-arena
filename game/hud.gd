class_name Hud
extends CanvasLayer
## Ekran üstü/altı göstergeler. Kendi Control'ünde _draw ile çizer.
## Skor ve süre, bayrak durum simgeleri (üsse dönüş halkası), olay yazıları, ekran dışı bayraklar için
## kenar okları, oyuncu durumu ve maç sonu ekranı (tablo + şaka ödülleri).

const BLUE := Color("#3b82f6")
const RED := Color("#ef4444")
const TEAM_NAMES := ["MAVİ", "KIRMIZI"]
const MODE_OBJECTIVES := [
	"Rakip bayrağı kap, üssüne getir!",
	"Altın Sancağı rakip kaleye taşı!",
	"Sarı bölgeyi %100'e kadar tut!",
]
const BANNER_TIME := 2.4  ## olay yazısının ekranda kalma süresi (sn)
const BANNER_FADE := 0.4
const BANNER_MAX := 3
const ARROW_MARGIN := 44.0  ## kenar oklarının ekran kenarına uzaklığı (px)
const ARROW_SIZE := 16.0
const FLAG_ICON_X := 205.0  ## skor panelinin yanındaki bayrak simgelerinin merkezden uzaklığı

var _world: World
var _player_id := 0
var _player_names := {}  ## id -> gerçek oyuncu adı (çok oyunculu modda)
var _in_lobby := false
var _canvas := Control.new()
const PANEL_RADIUS := 8
const PANEL_PAD := 12.0

var _panel_style := StyleBoxFlat.new()
var _font: Font = ThemeDB.fallback_font
var _banners: Array = []  ## {text, color, t}
var _time := 0.0
var show_minimap := true
var dev_mode := false
var training_mode := false


func _ready() -> void:
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	_panel_style.bg_color = Palette.PANEL
	_panel_style.border_color = Palette.PANEL_EDGE
	_panel_style.set_border_width_all(1)
	_panel_style.set_corner_radius_all(PANEL_RADIUS)
	add_child(_canvas)


func setup(world: World, player_id: int, names := {}, in_lobby := false) -> void:
	_world = world
	_player_id = player_id
	_player_names = names.duplicate()
	_in_lobby = in_lobby
	_banners.clear()


func set_lobby_info(names: Dictionary, in_lobby: bool) -> void:
	_player_names = names.duplicate()
	_in_lobby = in_lobby


func _process(delta: float) -> void:
	_time += delta
	for b in _banners:
		b.t -= delta
	_banners = _banners.filter(func(b): return b.t > 0.0)
	_canvas.queue_redraw()


## Ekranın üstünde kısa süreli bilgi yazısı.
func notify(text: String, color := Palette.HUD_TEXT) -> void:
	_banners.push_front({"text": text, "color": color, "t": BANNER_TIME})
	if _banners.size() > BANNER_MAX:
		_banners.resize(BANNER_MAX)


func _team_color(team: int) -> Color:
	if team == CtfRules.NEUTRAL_FLAG:
		return Color("#facc15")
	return BLUE if team == 0 else RED


func _who(id: int) -> String:
	return " (sen)" if id == _player_id else ""


## Her world.step'ten sonra: bayrak olaylarını yazıya çevirir.
func consume_events() -> void:
	if _world == null:
		return
	for e in _world.events:
		match e.type:
			"pickup":
				var who_f := "ALTIN SANCAK" if e.team == CtfRules.NEUTRAL_FLAG else "%s bayrak" % TEAM_NAMES[e.team]
				notify("%s alındı%s" % [who_f, _who(e.source)], _team_color(e.team))
			"drop":
				var who_d := "ALTIN SANCAK" if e.team == CtfRules.NEUTRAL_FLAG else "%s bayrak" % TEAM_NAMES[e.team]
				notify("%s düştü" % who_d, _team_color(e.team))
			"return":
				var src: int = e.get("source", -1)
				var how := "geri getirildi" if src != -1 else "yerine döndü"
				var who_r := "ALTIN SANCAK" if e.team == CtfRules.NEUTRAL_FLAG else "%s bayrak" % TEAM_NAMES[e.team]
				notify("%s %s%s" % [who_r, how, _who(src)], _team_color(e.team))
			"capture":
				notify("%s SAYI YAPTI!%s" % [TEAM_NAMES[e.team], _who(e.source)], _team_color(e.team))
			"zone_move":
				notify("HAKİMİYET BÖLGESİ YER DEĞİŞTİRDİ!", Color("#fde047"))
			"halftime":
				notify("DEVRE ARASI! TARAFLAR DEĞİŞTİ — 2. YARI", Color("#fbbf24"))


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

	# üst: skor, süre ve (asimetrik haritada) yarı + taraf bilgisi
	var has_halves := ctf.halftime_enabled
	var top_w := 390.0 if has_halves else 340.0
	var top_h := 112.0 if ctf.overtime else (98.0 if has_halves else 80.0)
	_panel(Rect2(vp.x * 0.5 - top_w * 0.5, 8.0, top_w, top_h))
	var score_txt := "MAVİ %d%% – %d%% KIRMIZI" % [ctf.score[0], ctf.score[1]] if ctf.mode == CtfRules.MODE_KOTH else "MAVİ %d – %d KIRMIZI" % [ctf.score[0], ctf.score[1]]
	_text(Vector2(0, 38), score_txt, 28, Palette.HUD_TEXT, vp.x, HORIZONTAL_ALIGNMENT_CENTER)
	var secs := ceili(maxf(ctf.time_left, 0.0))
	var clock := "%d:%02d" % [floori(secs / 60.0), secs % 60]
	var mode_tag: String = CtfRules.MODE_NAMES[clampi(ctf.mode, 0, CtfRules.MODE_NAMES.size() - 1)]
	var clock_line := "ANTRENMAN LOBİSİ · %s" % mode_tag if _in_lobby else (("%d. YARI · %s" % [ctf.half, clock]) if has_halves else ("%s · %s" % [mode_tag, clock]))
	_text(Vector2(0, 64), clock_line, 20, Color("#86efac") if _in_lobby else Palette.HUD_TEXT_DIM, vp.x, HORIZONTAL_ALIGNMENT_CENTER)
	if ctf.overtime:
		_text(Vector2(0, 96), "UZATMA: İLK SAYI KAZANIR", 18, Color("#fbbf24"), vp.x, HORIZONTAL_ALIGNMENT_CENTER)
	elif ctf.mode == CtfRules.MODE_KOTH:
		var ztxt := "BÖLGE BOŞ" if ctf.zone_owner == -1 else ("ÇEKİŞME!" if ctf.zone_owner == 2 else ("%s TUTUYOR" % TEAM_NAMES[ctf.zone_owner]))
		_text(Vector2(0, 88), "%s  ·  Sonraki konum: %d sn" % [ztxt, ceili(ctf.zone_timer)], 13, Color("#fde68a"), vp.x, HORIZONTAL_ALIGNMENT_CENTER)
	elif has_halves:
		var z0 := ctf.zone_of(0)
		var z1 := ctf.zone_of(1)
		if z0 != "" and z1 != "":
			_text(Vector2(0, 88), "MAVİ: %s  ·  KIRMIZI: %s" % [z0, z1], 13, Color("#fde68a"), vp.x, HORIZONTAL_ALIGNMENT_CENTER)
	var icon_dx := top_w * 0.5 + 34.0
	for flag in ctf.flags:
		var fx := vp.x * 0.5 if flag.team == CtfRules.NEUTRAL_FLAG else vp.x * 0.5 + (-icon_dx if flag.team == 0 else icon_dx)
		var fy := top_h + 32.0 if flag.team == CtfRules.NEUTRAL_FLAG else 48.0
		_draw_flag_status(flag, Vector2(fx, fy))

	var me: Fighter = _world.fighters.get(_player_id)
	var top_bottom := (top_h + 58.0) if ctf.mode == CtfRules.MODE_CENTER_FLAG else (8.0 + top_h)
	var show_swap_bar := me != null and ctf.winner == -1 and not _in_lobby and not training_mode and me.alive and me.swap_window > 0.0
	if show_swap_bar:
		var sw := minf(268.0, vp.x - 32.0)
		var sx := vp.x * 0.5 - sw * 0.5
		var sy := top_bottom + 6.0
		var ratio := me.swap_window / maxf(Tuning.SPAWN_SWAP_WINDOW, 0.001)
		var swap_lbl := ("Karakter Değiştir (%.1f sn)" if Palette.is_touch_device() else "Karakter Değiştir [Tab] (%.1f sn)") % me.swap_window
		_panel(Rect2(sx - 6.0, sy - 4.0, sw + 12.0, 26.0))
		_bar(Vector2(sx, sy), Vector2(sw, 18.0), ratio, Color("#facc15"), swap_lbl)
		top_bottom = sy + 24.0
	_draw_banners(vp, top_bottom + 14.0)
	if ctf.winner == -1:
		_draw_edge_arrows(vp)

	# sol üst: oyuncu durumu (can, dash, Özel 1 ve Özel 2 seçili yetenek adlarıyla)
	if me != null:
		var x := 24.0
		var y := 40.0
		_panel(Rect2(x - PANEL_PAD, y - 30.0, 276.0 + PANEL_PAD * 2.0, 128.0))
		_bar(Vector2(x, y), Vector2(276, 20), float(me.hp) / float(me.max_hp()), Color("#4ade80"), "CAN %d/%d" % [me.hp, me.max_hp()])
		var dash_max := Tuning.DASH_COOLDOWN * (Tuning.CARRIER_DASH_CD_MULT if me.carrying >= 0 else 1.0)
		var n := me.max_dash_charges()
		var gap := 6.0
		var seg := (276.0 - gap * (n - 1)) / n
		for i in n:
			var ratio := 1.0 if i < me.dash_charges else (1.0 - me.dash_cd / dash_max if i == me.dash_charges else 0.0)
			_bar(Vector2(x + i * (seg + gap), y + 26), Vector2(seg, 16), ratio, Color("#facc15"), "DASH [Shift]" if i == 0 else "")
		var s1_info := CharacterDefs.ability_info(me.special1_id)
		var s1_max := maxf(CharacterDefs.ability_cooldown(me.def, me.special1_id), 0.001)
		_bar(Vector2(x, y + 48), Vector2(276, 17), 1.0 - me.special_cd / s1_max, Color("#a78bfa"), "SAĞ TIK · %s" % s1_info.name)
		var s2_info := CharacterDefs.ability_info(me.special2_id)
		var s2_max := maxf(CharacterDefs.ability_cooldown(me.def, me.special2_id), 0.001)
		_bar(Vector2(x, y + 70), Vector2(276, 17), 1.0 - me.special2_cd / s2_max, Color("#38bdf8"), "Q / E · %s" % s2_info.name)
		if me.buff_timer > 0.0:
			_bar(Vector2(x, y + 94), Vector2(276, 15), me.buff_timer / Tuning.BUFF_DURATION, Color("#fbbf24"), "KAOS RÜNÜ +%%25 (%.1f sn)" % me.buff_timer)
		if not me.fermans.is_empty():
			var fnames: PackedStringArray = []
			for fid in me.fermans:
				fnames.append(String(FermanDefs.get_info(fid).name))
			_text(Vector2(x, y + (126.0 if me.buff_timer > 0.0 else 108.0)), "★ " + " · ".join(fnames), 12, Color("#fde047"))
		_text(Vector2(x, y - 8), me.def.name + ("  · GİZLİ" if me.stealthed else ""), 16, Color("#86efac") if me.stealthed else Palette.HUD_TEXT_DIM)
		# alt sol: geliştirici/antrenman kısayol çubuğu (yalnızca dev/antrenman modunda ve masaüstünde)
		if (dev_mode or training_mode) and not Palette.is_touch_device():
			var dev_txt := "Tab: Yetenek · F1-F4: Karakter · F6: Bot · F7: Harita · F10: Mod · F12: Denge"
			var dev_w := minf(_font.get_string_size(dev_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 24.0, vp.x - 24.0)
			_panel(Rect2(12.0, vp.y - 34.0, dev_w, 26.0))
			_text(Vector2(22.0, vp.y - 16.0), dev_txt, 13, Palette.HUD_TEXT_DIM)
		# alt sağ: canlı taktik mini-harita + CS bölge adı göstergesi
		if show_minimap:
			_draw_minimap(vp, me)
		var zone_label := _world.map.zone_name_at(me.pos.x)
		if zone_label != "":
			var map_tag := (_world.map.map_name + "  ·  " if _world.map.map_name != "" else "") + zone_label
			var zw := clampf(_font.get_string_size(map_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 28.0, 180.0, 420.0)
			_panel(Rect2(vp.x - zw - 12.0, vp.y - 34.0, zw, 26.0))
			_text(Vector2(vp.x - zw - 12.0, vp.y - 16.0), map_tag, 14, Color("#fde68a"), zw, HORIZONTAL_ALIGNMENT_CENTER)
		if not me.alive and ctf.winner == -1:
			_panel(Rect2(vp.x * 0.5 - 200.0, vp.y * 0.5 - 40.0, 400.0, 62.0))
			_text(Vector2(0, vp.y * 0.5 + 4.0), "Yeniden doğuluyor: %d" % ceili(me.respawn_timer), 32, Palette.HUD_TEXT, vp.x, HORIZONTAL_ALIGNMENT_CENTER)

	# 3-2-1 maç başlangıç geri sayımı
	if ctf.winner == -1 and _world.countdown_timer > 0.0:
		_draw_countdown(vp, top_bottom)

	# maç sonu
	if ctf.winner != -1:
		_draw_end_screen(vp)


func _draw_countdown(vp: Vector2, top_bottom: float) -> void:
	var n := ceili(_world.countdown_timer)
	var obj_idx := clampi(_world.ctf.mode, 0, MODE_OBJECTIVES.size() - 1)
	var subtitle: String = MODE_OBJECTIVES[obj_idx]
	var pw := minf(480.0, vp.x - 32.0)
	var ph := 148.0
	var px := vp.x * 0.5 - pw * 0.5
	var py := clampf(vp.y * 0.5 - ph * 0.5, top_bottom + 12.0, maxf(top_bottom + 12.0, vp.y - ph - 24.0))
	_panel(Rect2(px, py, pw, ph))
	_canvas.draw_rect(Rect2(px, py, pw, ph), Color("#facc15", 0.7), false, 2.0)
	_text(Vector2(px, py + 86.0), str(n), 80, Color("#fde047"), pw, HORIZONTAL_ALIGNMENT_CENTER)
	var sub_font := 16 if pw < 380.0 else 19
	_text(Vector2(px + 12.0, py + 126.0), subtitle, sub_font, Palette.HUD_TEXT, pw - 24.0, HORIZONTAL_ALIGNMENT_CENTER)


## Sağ alt canlı taktik mini-harita: duvarlar, portallar, şifa/rün küreleri, bayraklar ve oyuncular (gizli düşmanlar saklanır).
func _draw_minimap(vp: Vector2, me: Fighter) -> void:
	var m := _world.map
	var mw := 240.0
	var mh := clampf(mw * float(m.height) / maxf(float(m.width), 1.0), 56.0, 96.0)
	var ox := vp.x - mw - 14.0
	var oy := vp.y - mh - 42.0
	_panel(Rect2(ox - 4.0, oy - 4.0, mw + 8.0, mh + 8.0))
	var sx := mw / float(m.width)
	var sy := mh / float(m.height)
	# Katı karolar ve çalılar
	for y in m.height:
		for x in m.width:
			var k := m.tile_at(x, y)
			if k == MapData.SOLID or k == MapData.PAD:
				_canvas.draw_rect(Rect2(ox + x * sx, oy + y * sy, maxf(sx, 1.2), maxf(sy, 1.2)), Color(0.75, 0.72, 0.65, 0.45))
			elif k == MapData.BRUSH:
				_canvas.draw_rect(Rect2(ox + x * sx, oy + y * sy, maxf(sx, 1.5), maxf(sy, 1.5)), Color("#22c55e", 0.55))
	var world_w := float(m.width * Tuning.TILE)
	var world_h := float(m.height * Tuning.TILE)
	# Portallar
	for pt in m.portals:
		var p := Vector2(ox + (pt.pos as Vector2).x / world_w * mw, oy + (pt.pos as Vector2).y / world_h * mh)
		_canvas.draw_circle(p, 3.0, Color("#c084fc"))
	# Aktif küreler
	for pk in _world.pickups:
		if float(pk.respawn_timer) > 0.0:
			continue
		var p := Vector2(ox + (pk.pos as Vector2).x / world_w * mw, oy + (pk.pos as Vector2).y / world_h * mh)
		_canvas.draw_circle(p, 3.2 if pk.kind == "buff" else 2.4, Color("#fbbf24") if pk.kind == "buff" else Color("#4ade80"))
	# Bayraklar veya KOTH bölgesi
	if _world.ctf.mode == CtfRules.MODE_KOTH:
		var zp := Vector2(ox + _world.ctf.zone_pos.x / world_w * mw, oy + (_world.ctf.zone_pos.y - 36.0) / world_h * mh)
		_canvas.draw_circle(zp, 5.5, Color("#fde047", 0.7))
	for flag in _world.ctf.flags:
		var p := Vector2(ox + flag.pos.x / world_w * mw, oy + flag.pos.y / world_h * mh)
		_canvas.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), _team_color(flag.team))
	# Oyuncular
	for id in _world.fighters:
		var f: Fighter = _world.fighters[id]
		if not f.alive:
			continue
		if f.stealthed and f.team != me.team and f.center().distance_to(me.center()) > Tuning.BRUSH_REVEAL_DIST:
			continue
		var p := Vector2(ox + f.pos.x / world_w * mw, oy + f.center().y / world_h * mh)
		var col := Color("#fde047") if id == _player_id else _team_color(f.team)
		_canvas.draw_circle(p, 3.5 if id == _player_id else 2.5, col)


## Bayrak durumu simgesi: üste = halkalı, taşınıyor = nabız ve "!", düştü = üsse dönüş halkası ve saniye.
func _draw_flag_status(flag: FlagState, c: Vector2) -> void:
	_canvas.draw_circle(c, 24.0, Palette.PANEL)
	var col := _team_color(flag.team)
	var a := 1.0
	if flag.state == FlagState.CARRIED:
		a = 0.55 + 0.45 * sin(_time * 8.0)
	var pole_top := c + Vector2(-6, -13)
	_canvas.draw_line(c + Vector2(-6, 13), pole_top, Color(1, 1, 1, 0.85 * a), 2.0)
	var cloth := PackedVector2Array([pole_top, pole_top + Vector2(17, 6), pole_top + Vector2(0, 12)])
	_canvas.draw_colored_polygon(cloth, Color(col, a))
	match flag.state:
		FlagState.AT_BASE:
			_canvas.draw_arc(c, 24.0, 0.0, TAU, 32, Color(col, 0.7), 2.0)
		FlagState.CARRIED:
			_text(c + Vector2(6, 14), "!", 18, Color("#fbbf24"))
		FlagState.DROPPED:
			var left := clampf(flag.drop_timer / maxf(Tuning.FLAG_RETURN_TIME, 0.001), 0.0, 1.0)
			_canvas.draw_arc(c, 24.0, -PI * 0.5, -PI * 0.5 + TAU * left, 32, col, 4.0)
			_text(c + Vector2(-24, 44), "%d" % ceili(flag.drop_timer), 16, Palette.HUD_TEXT, 48.0, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_banners(vp: Vector2, y: float) -> void:
	for i in _banners.size():
		var b: Dictionary = _banners[i]
		var a := clampf(b.t / BANNER_FADE, 0.0, 1.0)
		var by := y + i * 34.0
		var w := minf(_font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 36.0, vp.x - 32.0)
		_canvas.draw_rect(Rect2(vp.x * 0.5 - w * 0.5, by, w, 30.0), Color(0.05, 0.04, 0.07, 0.7 * a))
		_canvas.draw_rect(Rect2(vp.x * 0.5 - w * 0.5, by, 4.0, 30.0), Color(b.color, a))
		_text(Vector2(0, by + 22.0), b.text, 22, Color(Palette.HUD_TEXT, a), vp.x, HORIZONTAL_ALIGNMENT_CENTER)


## Ekran dışındaki bayraklar (ve bayrak taşırken kendi üssün) için kenarda yön oku.
func _draw_edge_arrows(vp: Vector2) -> void:
	var xf := _canvas.get_viewport().get_canvas_transform()
	var targets: Array = []  # [dünya konumu, renk, etiket]
	if _world.ctf.mode == CtfRules.MODE_KOTH:
		targets.append([_world.ctf.zone_pos - Vector2(0, 40), Color("#fde047"), "BÖLGE"])
	for flag in _world.ctf.flags:
		var flbl := "SANCAK" if flag.team == CtfRules.NEUTRAL_FLAG else "BAYRAK"
		targets.append([flag.pos - Vector2(0, 30), _team_color(flag.team), flbl])
	var me: Fighter = _world.fighters.get(_player_id)
	if me != null and me.alive and me.carrying != -1:
		var dest := _world.ctf.base_of(1 - me.team) if _world.ctf.mode == CtfRules.MODE_CENTER_FLAG else _world.ctf.base_of(me.team)
		targets.append([dest - Vector2(0, 20), Color("#fbbf24"), "KALE" if _world.ctf.mode == CtfRules.MODE_CENTER_FLAG else "ÜS"])
	var rect := Rect2(Vector2.ZERO, vp).grow(-ARROW_MARGIN)
	var mid := vp * 0.5
	for t in targets:
		var sp: Vector2 = xf * (t[0] as Vector2)
		if Rect2(Vector2.ZERO, vp).grow(-8.0).has_point(sp):
			continue
		var d := sp - mid
		var k := INF
		if absf(d.x) > 0.001:
			k = minf(k, (rect.size.x * 0.5) / absf(d.x))
		if absf(d.y) > 0.001:
			k = minf(k, (rect.size.y * 0.5) / absf(d.y))
		var p := mid + d * k
		var dir := d.normalized()
		var side := dir.orthogonal()
		var pts := PackedVector2Array([p + dir * ARROW_SIZE, p - dir * ARROW_SIZE * 0.6 + side * ARROW_SIZE,
			p - dir * ARROW_SIZE * 0.6 - side * ARROW_SIZE])
		_canvas.draw_circle(p, ARROW_SIZE * 1.3, Palette.PANEL)
		_canvas.draw_colored_polygon(pts, t[1])
		_canvas.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(1, 1, 1, 0.8), 1.5)
		_text(p + Vector2(-40, ARROW_SIZE * 1.3 + 16.0), t[2], 13, Palette.HUD_TEXT, 80.0, HORIZONTAL_ALIGNMENT_CENTER)


static func _end_screen_layout(vp_y: float, row_count: int, touch: bool) -> Dictionary:
	var max_bottom := vp_y - 126.0
	var show_hint := not touch
	var compact := vp_y < 540.0
	var min_y0 := 8.0 if compact else 16.0
	var avail_h := maxf(max_bottom - min_y0, 80.0)
	var title_size := 30 if compact else 44
	var title_y_off := 34.0 if compact else 52.0
	var score_size := 17 if compact else 22
	var score_y_off := 55.0 if compact else 80.0
	var col_y_off := 76.0 if compact else 112.0
	var footer_h := (28.0 if compact else 44.0) if show_hint else (10.0 if compact else 18.0)
	var count := maxi(row_count, 1)
	var row_h := clampf((avail_h - col_y_off - footer_h) / float(count), 14.0, 34.0)
	var h := col_y_off + float(row_count) * row_h + footer_h
	if h > avail_h:
		var scale := avail_h / maxf(h, 1.0)
		title_y_off *= scale
		score_y_off *= scale
		col_y_off *= scale
		footer_h *= scale
		row_h *= scale
		h = avail_h
	var row_font := clampi(int(row_h * 0.56), 10, 18)
	var y0 := clampf((max_bottom - h) * 0.5, min_y0, maxf(min_y0, max_bottom - h))
	return {
		"y0": y0, "h": h, "row_h": row_h, "row_font": row_font,
		"title_size": title_size, "title_y_off": title_y_off,
		"score_size": score_size, "score_y_off": score_y_off,
		"col_y_off": col_y_off, "show_hint": show_hint, "compact": compact,
	}


## Maç sonu: kazanan, oyuncu tablosu ve şaka ödülleri (herkese bir ödül).
func _draw_end_screen(vp: Vector2) -> void:
	var ctf := _world.ctf
	var msg := "BERABERE"
	var col := Color.WHITE
	if ctf.winner == 0 or ctf.winner == 1:
		msg = "%s KAZANDI" % TEAM_NAMES[ctf.winner]
		col = _team_color(ctf.winner)
	_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.6))
	var w := minf(780.0, vp.x - 32.0)
	var x0 := vp.x * 0.5 - w * 0.5
	var ids := _world.fighters.keys()
	ids.sort_custom(func(a, b):
		var fa: Fighter = _world.fighters[a]
		var fb: Fighter = _world.fighters[b]
		return fa.team < fb.team or (fa.team == fb.team and a < b))
	var lay := _end_screen_layout(vp.y, ids.size(), Palette.is_touch_device())
	var y0: float = lay.y0
	var h: float = lay.h
	var row_h: float = lay.row_h
	var row_font: int = lay.row_font
	_panel(Rect2(x0, y0, w, h))
	_text(Vector2(0, y0 + float(lay.title_y_off)), msg, int(lay.title_size), col, vp.x, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(0, y0 + float(lay.score_y_off)), "%d – %d" % [ctf.score[0], ctf.score[1]], int(lay.score_size), Palette.HUD_TEXT_DIM, vp.x, HORIZONTAL_ALIGNMENT_CENTER)
	var cols := [["OYUNCU", 0.0], ["ÖLDÜRME", 0.29], ["ÖLÜM", 0.42], ["HASAR", 0.52], ["SAYI", 0.62], ["ÖDÜL", 0.71]]
	var y := y0 + float(lay.col_y_off)
	var hdr_font := 12 if lay.compact else 14
	for c in cols:
		_text(Vector2(x0 + 20.0 + (w - 40.0) * c[1], y), c[0], hdr_font, Palette.HUD_TEXT_DIM)
	var awards := _awards(ids)
	var stripe_h := maxf(row_h - 6.0, 10.0)
	for id in ids:
		y += row_h
		var f: Fighter = _world.fighters[id]
		var st := _world.stats_of(id)
		var label_name := String(_player_names.get(id, "SEN" if id == _player_id else "Kukla"))
		var who := (label_name + (" (sen)" if id == _player_id and _player_names.has(id) else "") + " · " + str(f.def.name))
		var vals := [who, str(st.kills), str(st.deaths), str(st.damage), str(st.captures), awards.get(id, "")]
		_canvas.draw_rect(Rect2(x0 + 12.0, y - stripe_h + 4.0, 4.0, stripe_h), _team_color(f.team))
		var tc := Palette.HUD_TEXT if id != _player_id else Color("#fde68a")
		for i in cols.size():
			_text(Vector2(x0 + 20.0 + (w - 40.0) * cols[i][1], y), vals[i], row_font, tc)
	if lay.show_hint:
		_text(Vector2(0, y0 + h - 12.0), "R: rövanş", 16 if lay.compact else 20, Color.WHITE, vp.x, HORIZONTAL_ALIGNMENT_CENTER)


## İstatistikten ödüller: her ödül en iyi tek oyuncuya (zaten ödül alan atlanır); kalanlar teselli ödülü alır.
func _awards(ids: Array) -> Dictionary:
	var out := {}
	var rules := [["captures", "Bayrak Hırsızı"], ["kills", "Kasap"], ["damage", "Yıkım Makinesi"],
		["returns", "Bekçi"], ["deaths", "Kamikaze"]]
	for r in rules:
		var best := -1
		var best_v := 0
		for id in ids:
			var v: int = _world.stats_of(id)[r[0]]
			if v > best_v and not out.has(id):
				best_v = v
				best = id
		if best != -1:
			out[best] = r[1]
	for id in ids:
		if not out.has(id):
			out[id] = "Hiç Vuramadı" if _world.stats_of(id).damage == 0 else "Takım Oyuncusu"
	return out
