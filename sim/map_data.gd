class_name MapData
extends RefCounted
## Karo ızgarası harita. Metin biçimi:
##   #  katı      .  boş
##   B  mavi üs   R  kırmızı üs
##   b  mavi doğma noktası   r  kırmızı doğma noktası
## Konumlar (base_pos, spawns) karonun alt-orta noktası, piksel cinsinden.

const SOLID_CHAR := "#"
const EPS := 0.001

var width := 0
var height := 0
var base_pos: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var spawns: Array = [[], []]  ## spawns[team] = Array[Vector2]
var _solid := PackedByteArray()


static func load_file(path: String) -> MapData:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		push_error("Harita okunamadı: %s" % path)
		return null
	return from_text(text)


static func from_text(text: String) -> MapData:
	var lines: Array[String] = []
	for raw in text.split("\n"):
		var line := raw.strip_edges(false, true)
		if line != "":
			lines.append(line)

	var m := MapData.new()
	m.height = lines.size()
	for line in lines:
		m.width = maxi(m.width, line.length())
	m._solid.resize(m.width * m.height)

	var t := float(Tuning.TILE)
	for y in m.height:
		var line := lines[y]
		for x in m.width:
			var c := line[x] if x < line.length() else "."
			m._solid[y * m.width + x] = 1 if c == SOLID_CHAR else 0
			var foot := Vector2((x + 0.5) * t, (y + 1) * t)
			match c:
				"B": m.base_pos[0] = foot
				"R": m.base_pos[1] = foot
				"b": m.spawns[0].append(foot)
				"r": m.spawns[1].append(foot)
	return m


func is_solid(cx: int, cy: int) -> bool:
	if cx < 0 or cy < 0 or cx >= width or cy >= height:
		return true
	return _solid[cy * width + cx] == 1


func is_solid_at(p: Vector2) -> bool:
	return is_solid(floori(p.x / Tuning.TILE), floori(p.y / Tuning.TILE))


## Dikdörtgen bir katı karoyla örtüşüyor mu? Kenara değmek örtüşme sayılmaz.
func rect_hits_solid(r: Rect2) -> bool:
	var t := float(Tuning.TILE)
	var x0 := floori(r.position.x / t)
	var x1 := floori((r.end.x - EPS) / t)
	var y0 := floori(r.position.y / t)
	var y1 := floori((r.end.y - EPS) / t)
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			if is_solid(cx, cy):
				return true
	return false
