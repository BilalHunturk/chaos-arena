class_name MapData
extends RefCounted
## Karo ızgarası harita. Metin biçimi:
##   #  katı      .  boş
##   -  tek yönlü platform (alttan geçilir, üstüne basılır)
##   ^  zıplama pedi (katı karo; üstüne basan fırlatılır)
##   B  mavi üs   R  kırmızı üs
##   b  mavi doğma noktası   r  kırmızı doğma noktası
## Konumlar (base_pos, spawns) karonun alt-orta noktası, piksel cinsinden.

const SOLID_CHAR := "#"
const ONE_WAY_CHAR := "-"
const PAD_CHAR := "^"
const EMPTY := 0
const SOLID := 1
const ONE_WAY := 2
const PAD := 3
const EPS := 0.001

var width := 0
var height := 0
var base_pos: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var spawns: Array = [[], []]  ## spawns[team] = Array[Vector2]
var _tiles := PackedByteArray()  ## EMPTY / SOLID / ONE_WAY / PAD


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
	m._tiles.resize(m.width * m.height)

	var t := float(Tuning.TILE)
	for y in m.height:
		var line := lines[y]
		for x in m.width:
			var c := line[x] if x < line.length() else "."
			var kind := EMPTY
			match c:
				SOLID_CHAR: kind = SOLID
				ONE_WAY_CHAR: kind = ONE_WAY
				PAD_CHAR: kind = PAD
			m._tiles[y * m.width + x] = kind
			var foot := Vector2((x + 0.5) * t, (y + 1) * t)
			match c:
				"B": m.base_pos[0] = foot
				"R": m.base_pos[1] = foot
				"b": m.spawns[0].append(foot)
				"r": m.spawns[1].append(foot)
	return m


## Karo türü; harita dışı katı sayılır.
func tile_at(cx: int, cy: int) -> int:
	if cx < 0 or cy < 0 or cx >= width or cy >= height:
		return SOLID
	return _tiles[cy * width + cx]


## Katı: SOLID ve PAD (ped katı bir karodur). Tek yönlü karo katı değildir —
## mermiler ve görüş hattı onu görmez.
func is_solid(cx: int, cy: int) -> bool:
	var t := tile_at(cx, cy)
	return t == SOLID or t == PAD


func is_one_way(cx: int, cy: int) -> bool:
	return tile_at(cx, cy) == ONE_WAY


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


## Kutunun hemen altındaki zemin tek yönlü platform mu (altında katı karo yok)?
## pos: kutunun alt-ortası. Yalnızca alt kenar karo üst kenarına oturuyorsa true.
func one_way_floor_under(pos: Vector2, size: Vector2) -> bool:
	var t := float(Tuning.TILE)
	var cy := floori((pos.y + 1.0) / t)
	if absf(pos.y - cy * t) > 1.0 + EPS:
		return false
	var found := false
	for cx in range(floori((pos.x - size.x * 0.5) / t), floori((pos.x + size.x * 0.5 - EPS) / t) + 1):
		if is_solid(cx, cy):
			return false
		if is_one_way(cx, cy):
			found = true
	return found
