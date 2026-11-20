extends Node2D
## Üç karakteri iki takım renginde, tüm kliplerle ızgarada döngüyle oynatır.
## Her hücrenin altında klip adı. Satır = karakter x takım, sütun = klip.
## İsteğe bağlı kullanıcı argümanları (ekran görüntüsü aracından da geçer, "anahtar=değer"):
##   char=blade       yalnız bu karakter
##   clips=a,b,c      yalnız bu klipler
##   zoom=2           büyütme
##   strip=5          şerit kipi: her klip bir satır, u = 0..1 arasında N donmuş örnek (yalnız takım 0)
##   slow=4           döngülü oynatmayı N kat yavaşlat

const CELL_W := 74.0
const CELL_H := 104.0
const STRIP_CELL := Vector2(124, 96)  ## şerit kipi hücresi (saldırı pozları geniş)
const STRIP_ORIGIN_X := 0.4  ## şerit hücresinde ayakların yatay konumu (oran)
const MARGIN := Vector2(8, 10)
const LABEL_SIZE := 7
const LABEL_COLOR := Color("#c8cdd8")

var _cells: Array = []  ## {"view": RigView, "clip": AnimClip, "face": int}
var _t := 0.0
var _slow := 1.0


func _ready() -> void:
	RenderingServer.set_default_clear_color(Palette.BACKGROUND)
	var opts := _options()
	scale = Vector2.ONE * float(opts.get("zoom", "1"))
	_slow = maxf(float(opts.get("slow", "1")), 0.01)
	var ids: Array = CharacterDefs.IDS
	if opts.has("char"):
		ids = [StringName(opts.char)]
	var strip := int(opts.get("strip", "0"))
	var row := 0
	for id in ids:
		var rig := CharacterRigs.get_rig(id)
		var names: Array[String] = rig.required_clips()
		if opts.has("clips"):
			names.assign(str(opts.clips).split(","))
		if strip > 0:
			for clip_name in names:
				for col in strip:
					var u := float(col) / maxf(strip - 1, 1)
					var origin := MARGIN + Vector2((col + STRIP_ORIGIN_X) * STRIP_CELL.x, (row + 1) * STRIP_CELL.y - 22.0)
					_add_cell(rig, 0, origin, STRIP_CELL.x, "%s %.2f" % [clip_name, u], clip_name, u)
				row += 1
			continue
		for team in 2:
			for col in names.size():
				var origin := MARGIN + Vector2(col * CELL_W + CELL_W * 0.5, row * CELL_H + CELL_H - 30.0)
				_add_cell(rig, team, origin, CELL_W, names[col], names[col], -1.0)
			row += 1


## Kullanıcı argümanlarından "anahtar=değer" çiftleri.
static func _options() -> Dictionary:
	var o := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	return o


## u < 0: döngüyle oynar; aksi hâlde o anda donar.
func _add_cell(rig: RigDef, team: int, origin: Vector2, width: float, text: String, clip_name: String, u: float) -> void:
	var ground := ColorRect.new()
	ground.color = Palette.GROUND
	ground.position = origin + Vector2(-width * 0.5 + 3, 0)
	if u >= 0.0:
		ground.position.x = origin.x - width * STRIP_ORIGIN_X + 3
	ground.size = Vector2(width - 6, 2)
	add_child(ground)
	var view := RigView.new()
	view.setup(rig, team)
	view.unit_scale = 1.0  # önizleme ızgarası ölçeksiz iskelet boyutuna göre
	view.position = origin
	add_child(view)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", LABEL_SIZE)
	label.add_theme_color_override("font_color", LABEL_COLOR)
	label.position = Vector2(ground.position.x - 3, origin.y + 6)
	label.size = Vector2(width, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	var face := 1 if team == 0 else -1
	if u >= 0.0:
		view.apply(rig.clip(clip_name).sample(u), face)
		return
	_cells.append({"view": view, "clip": rig.clip(clip_name), "face": face})


func _process(delta: float) -> void:
	_t += delta / _slow
	for c in _cells:
		var clip: AnimClip = c.clip
		var u := fmod(_t / maxf(clip.length, 0.05), 1.0)
		c.view.apply(clip.sample(u), c.face)
