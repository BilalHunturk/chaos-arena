extends Node2D
## Üç karakteri iki takım renginde, tüm kliplerle ızgarada döngüyle oynatır.
## Her hücrenin altında klip adı. Satır = karakter x takım, sütun = klip.

const CELL_W := 74.0
const CELL_H := 104.0
const MARGIN := Vector2(8, 10)
const LABEL_SIZE := 7
const LABEL_COLOR := Color("#c8cdd8")

var _cells: Array = []  ## {"view": RigView, "clip": AnimClip, "face": int}
var _t := 0.0


func _ready() -> void:
	RenderingServer.set_default_clear_color(Palette.BACKGROUND)
	var row := 0
	for id in CharacterDefs.IDS:
		var rig := CharacterRigs.get_rig(id)
		for team in 2:
			var names: Array[String] = rig.required_clips()
			for col in names.size():
				_add_cell(rig, team, row, col, names[col])
			row += 1


func _add_cell(rig: RigDef, team: int, row: int, col: int, clip_name: String) -> void:
	var origin := MARGIN + Vector2(col * CELL_W + CELL_W * 0.5, row * CELL_H + CELL_H - 30.0)
	var ground := ColorRect.new()
	ground.color = Palette.GROUND
	ground.position = origin + Vector2(-CELL_W * 0.5 + 3, 0)
	ground.size = Vector2(CELL_W - 6, 2)
	add_child(ground)
	var view := RigView.new()
	view.setup(rig, team)
	view.position = origin
	add_child(view)
	var label := Label.new()
	label.text = clip_name
	label.add_theme_font_size_override("font_size", LABEL_SIZE)
	label.add_theme_color_override("font_color", LABEL_COLOR)
	label.position = origin + Vector2(-CELL_W * 0.5, 6)
	label.size = Vector2(CELL_W, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	_cells.append({"view": view, "clip": rig.clip(clip_name), "face": 1 if team == 0 else -1})


func _process(delta: float) -> void:
	_t += delta
	for c in _cells:
		var clip: AnimClip = c.clip
		var u := fmod(_t / maxf(clip.length, 0.05), 1.0)
		c.view.apply(clip.sample(u), c.face)
