class_name MapData
extends RefCounted
## Karo ızgarası harita. Metin biçimi:
##   #  katı      .  boş
##   -  tek yönlü platform (alttan geçilir, üstüne basılır)
##   ^  zıplama pedi (katı karo; üstüne basan fırlatılır)
##   ~  rüzgâr bacası (geçilebilir; içindekini yukarı kaldırır)
##   *  pusu çalısı (LoL tarzı gizlenme: saldırmaz/bayrak taşımazken gizli)
##   =  kırılabilir barikat (iki takımı da engeller; vurulup kırılabilir, sonra yenilenir)
##   1 / 2  bağlı geçit (portal) çifti
##   +  şifa çeşmesi (+35 can)    !  Kaos Rünü (+%25 hız & hasar)
##   B  sol üs (1. yarı mavi)     R  sağ üs (1. yarı kırmızı)
##   b  sol doğma noktası         r  sağ doğma noktası
## Başlık satırları: `@name: ...`, `@zones: B1 | B2 | ...`, `@asymmetric: true`

const SOLID_CHAR := "#"
const ONE_WAY_CHAR := "-"
const PAD_CHAR := "^"
const WIND_CHAR := "~"
const BRUSH_CHAR := "*"
const BARRICADE_CHAR := "="
const EMPTY := 0
const SOLID := 1
const ONE_WAY := 2
const PAD := 3
const WIND := 4
const BRUSH := 5
const EPS := 0.001

var map_name := ""
var zone_names: Array[String] = []  ## yatay bölge adları (3 veya 5 bölge desteklenir)
var asymmetric := false  ## true ise CS tarzı asimetrik harita -> süre yarısında taraf değişir
var width := 0
var height := 0
var base_pos: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var spawns: Array = [[], []]  ## spawns[side] = Array[Vector2] (0 = sol taraf, 1 = sağ taraf)
var barricades: Array[Rect2] = []
var portals: Array = []  ## [{id: 1|2, pos: Vector2}]
var pickups: Array = []  ## [{kind: "heal"|"buff", pos: Vector2}]
var _tiles := PackedByteArray()  ## EMPTY / SOLID / ONE_WAY / PAD / WIND / BRUSH


static func load_file(path: String) -> MapData:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		push_error("Harita okunamadı: %s" % path)
		return null
	return from_text(text)


static func from_text(text: String) -> MapData:
	var m := MapData.new()
	var lines: Array[String] = []
	var forced_asym := false
	for raw in text.split("\n"):
		var line := raw.strip_edges(false, true)
		if line == "":
			continue
		if line.begins_with("@"):
			var parts := line.substr(1).split(":", true, 1)
			if parts.size() == 2:
				var k := parts[0].strip_edges().to_lower()
				var v := parts[1].strip_edges()
				match k:
					"name": m.map_name = v
					"asymmetric":
						m.asymmetric = v.to_lower() == "true"
						forced_asym = true
					"zones":
						m.zone_names.clear()
						for z in v.split("|"):
							m.zone_names.append(z.strip_edges())
			continue
		lines.append(line)

	m.height = lines.size()
	for line in lines:
		m.width = maxi(m.width, line.length())
	m._tiles.resize(m.width * m.height)

	var t := float(Tuning.TILE)
	var barricade_cells: Array[Vector2i] = []
	for y in m.height:
		var line := lines[y]
		for x in m.width:
			var c := line[x] if x < line.length() else "."
			var kind := EMPTY
			match c:
				SOLID_CHAR: kind = SOLID
				ONE_WAY_CHAR: kind = ONE_WAY
				PAD_CHAR: kind = PAD
				WIND_CHAR: kind = WIND
				BRUSH_CHAR: kind = BRUSH
				BARRICADE_CHAR:
					kind = EMPTY
					barricade_cells.append(Vector2i(x, y))
			m._tiles[y * m.width + x] = kind
			var foot := Vector2((x + 0.5) * t, (y + 1) * t)
			var mid := Vector2((x + 0.5) * t, (y + 0.5) * t)
			match c:
				"B": m.base_pos[0] = foot
				"R": m.base_pos[1] = foot
				"b": m.spawns[0].append(foot)
				"r": m.spawns[1].append(foot)
				"1": m.portals.append({"id": 1, "pos": mid})
				"2": m.portals.append({"id": 2, "pos": mid})
				"+": m.pickups.append({"kind": "heal", "pos": mid})
				"!": m.pickups.append({"kind": "buff", "pos": mid})

	# Dikey bitişik '=' karolarını tek bir kırılabilir barikat dikdörtgeni olarak grupla.
	var visited := {}
	for cell in barricade_cells:
		if visited.has(cell):
			continue
		var y0 := cell.y
		var y1 := cell.y
		while barricade_cells.has(Vector2i(cell.x, y0 - 1)) and not visited.has(Vector2i(cell.x, y0 - 1)):
			y0 -= 1
		while barricade_cells.has(Vector2i(cell.x, y1 + 1)) and not visited.has(Vector2i(cell.x, y1 + 1)):
			y1 += 1
		for yy in range(y0, y1 + 1):
			visited[Vector2i(cell.x, yy)] = true
		m.barricades.append(Rect2(cell.x * t, y0 * t, t, (y1 - y0 + 1) * t))

	if not forced_asym:
		m.asymmetric = false
	return m


func tile_at(cx: int, cy: int) -> int:
	if cx < 0 or cy < 0 or cx >= width or cy >= height:
		return SOLID
	return _tiles[cy * width + cx]


func is_solid(cx: int, cy: int) -> bool:
	var t := tile_at(cx, cy)
	return t == SOLID or t == PAD


func is_one_way(cx: int, cy: int) -> bool:
	return tile_at(cx, cy) == ONE_WAY


func is_wind(cx: int, cy: int) -> bool:
	return tile_at(cx, cy) == WIND


func is_brush(cx: int, cy: int) -> bool:
	return tile_at(cx, cy) == BRUSH


func is_solid_at(p: Vector2) -> bool:
	return is_solid(floori(p.x / Tuning.TILE), floori(p.y / Tuning.TILE))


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


func rect_in_wind(r: Rect2) -> bool:
	var t := float(Tuning.TILE)
	var x0 := floori(r.position.x / t)
	var x1 := floori((r.end.x - EPS) / t)
	var y0 := floori(r.position.y / t)
	var y1 := floori((r.end.y - EPS) / t)
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			if is_wind(cx, cy):
				return true
	return false


func rect_in_brush(r: Rect2) -> bool:
	var t := float(Tuning.TILE)
	var x0 := floori(r.position.x / t)
	var x1 := floori((r.end.x - EPS) / t)
	var y0 := floori(r.position.y / t)
	var y1 := floori((r.end.y - EPS) / t)
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			if is_brush(cx, cy):
				return true
	return false


## Mimari renk teması için 3'lü bölge indeksi (0: sol kale, 1: orta/nehir, 2: sağ çarşı).
func zone_index_at(x: float) -> int:
	var total := maxf(float(width * Tuning.TILE), 1.0)
	var u := x / total
	if u < 0.34:
		return 0
	if u > 0.66:
		return 2
	return 1


## HUD çağrı adı (haritada kaç @zones tanımlıysa eşit dilimle gösterir: 3 veya 5 bölge).
func zone_name_at(x: float) -> String:
	if zone_names.is_empty():
		return ""
	var total := maxf(float(width * Tuning.TILE), 1.0)
	var u := clampf(x / total, 0.0, 0.9999)
	return zone_names[int(floor(u * zone_names.size()))]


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
