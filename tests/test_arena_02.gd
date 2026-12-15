extends TestCase

const PATH := "res://maps/arena_02.txt"
## Erişilebilirlik sınırları hareket değerlerinden (karo). Dikey: çift zıplamanın yüksekliği
## (iki tek zıplama, 1 karo güvenlik payı düşülür; katlar çift zıplamayla aşılır — tasarım kararı).
## Yatay: tek zıplamanın havada kalma süresinde en yavaş koşucunun aldığı yol (gövde payı 2 karo düşülür).
static func max_vgap() -> int:
	var single := Tuning.JUMP_VELOCITY * Tuning.JUMP_VELOCITY / (2.0 * Tuning.GRAVITY)
	return floori(single * Tuning.MAX_JUMPS / Tuning.TILE) - 1


static func max_hgap() -> int:
	var slowest := 1e9
	for id in CharacterDefs.IDS:
		slowest = minf(slowest, CharacterDefs.get_def(id).run_speed * Tuning.RUN_SPEED_MULT)
	var air_time := 2.0 * Tuning.JUMP_VELOCITY / Tuning.GRAVITY
	return floori(slowest * air_time / Tuning.TILE) - 2


func _load() -> MapData:
	var m := MapData.load_file(PATH)
	assert_true(m != null, "harita yüklendi")
	return m


## Üstünde 2 karo boşluk olan basılabilir karoların yatay parçaları: [satır, x0, x1, tür].
static func _surfaces(m: MapData) -> Array:
	var out: Array = []
	for y in range(2, m.height):
		var x := 0
		while x < m.width:
			if _is_surface(m, x, y):
				var x0 := x
				var kind := m.tile_at(x, y)
				while x < m.width and _is_surface(m, x, y) and m.tile_at(x, y) == kind:
					x += 1
				out.append([y, x0, x - 1, kind])
			else:
				x += 1
	return out


static func _is_surface(m: MapData, x: int, y: int) -> bool:
	return m.tile_at(x, y) != MapData.EMPTY and m.tile_at(x, y - 1) == MapData.EMPTY and m.tile_at(x, y - 2) == MapData.EMPTY


func test_enclosed_symmetric():
	var m := _load()
	assert_eq(m.width, 100)
	assert_eq(m.height, 34)
	for x in m.width:
		assert_true(m.is_solid(x, 0) and m.is_solid(x, m.height - 1), "alt/üst kenar %d" % x)
	for y in m.height:
		assert_true(m.is_solid(0, y) and m.is_solid(m.width - 1, y), "yan kenar %d" % y)
	for y in m.height:
		for x in m.width:
			if m.tile_at(x, y) != m.tile_at(m.width - 1 - x, y):
				assert_true(false, "simetri bozuk %d,%d" % [x, y])
				return
	assert_near(m.base_pos[0].x + m.base_pos[1].x, m.width * 32.0, 0.5, "üsler simetrik")
	assert_near(m.base_pos[0].y, m.base_pos[1].y, 0.5)
	for a: Vector2 in m.spawns[0]:
		var found := false
		for s: Vector2 in m.spawns[1]:
			if absf(s.x - (m.width * 32.0 - a.x)) < 0.5 and absf(s.y - a.y) < 0.5:
				found = true
		assert_true(found, "doğma noktası simetrik %s" % str(a))


func test_spawns_and_bases_on_floor():
	var m := _load()
	assert_eq(m.spawns[0].size(), 3)
	assert_eq(m.spawns[1].size(), 3)
	assert_true(m.base_pos[0].x < m.base_pos[1].x, "mavi üs solda")
	var points: Array = [m.base_pos[0], m.base_pos[1]]
	points.append_array(m.spawns[0])
	points.append_array(m.spawns[1])
	for p: Vector2 in points:
		assert_true(m.is_solid_at(p + Vector2(0, 1)), "altı zemin %s" % str(p))
		for dy in [-1.0, -32.0, -64.0, -96.0]:
			assert_true(not m.is_solid_at(p + Vector2(0, dy)), "3 karo boşluk %s" % str(p))
	# üs arkası duvar, önünde alçak siper
	var by := int(m.base_pos[0].y / 32.0) - 1
	var bx := int(m.base_pos[0].x / 32.0)
	assert_true(m.is_solid(bx - 3, by), "mavi üs arkası duvar")
	var cover := false
	for x in range(bx + 1, bx + 14):
		if m.is_solid(x, by):
			cover = true
	assert_true(cover, "üs önünde siper")


func test_has_one_way_and_pads():
	var m := _load()
	var one_way_runs := 0
	for s in _surfaces(m):
		if s[3] == MapData.ONE_WAY:
			one_way_runs += 1
	assert_true(one_way_runs >= 4, "en az 4 tek yönlü platform (var: %d)" % one_way_runs)
	var pads := 0
	for y in m.height:
		for x in m.width:
			if m.tile_at(x, y) == MapData.PAD:
				pads += 1
	assert_true(pads >= 2 and pads % 2 == 0, "ped sayısı %d" % pads)


func test_levels_spaced_and_limits_sane():
	var m := _load()
	# Dikey sınır çift zıplamayla; yatay sınır tek zıplamayla (dash yatay erişimi ayrıca uzatır).
	assert_true(max_hgap() >= 8 and max_vgap() >= 6, "sınırlar %d / %d" % [max_hgap(), max_vgap()])
	var rows := {}
	for s in _surfaces(m):
		if s[3] == MapData.ONE_WAY:
			rows[s[0]] = true
	var levels: Array = rows.keys()
	levels.append(int(m.base_pos[0].y / 32.0))  # zemin
	levels.sort()
	assert_true(levels.size() >= 4, "en az 3 platform katı + zemin: %s" % str(levels))
	for i in range(1, levels.size()):
		assert_true(levels[i] - levels[i - 1] >= 5, "katlar arası ≥5 karo: %s" % str(levels))
	# Üç rota: zemin + orta kat + üst kat'ta yatay genişlik
	var lanes := {}
	for s in _surfaces(m):
		if s[3] == MapData.ONE_WAY and s[2] - s[1] >= 6:
			lanes[s[0]] = true
	assert_true(lanes.size() >= 2, "orta ve üst rota")


func test_platform_gaps_reachable():
	var m := _load()
	var surfaces := _surfaces(m)
	var n := surfaces.size()
	var floor_i := 0
	for i in n:
		if surfaces[i][0] > surfaces[floor_i][0]:
			floor_i = i
	var seen := {floor_i: true}
	var queue := [floor_i]
	while not queue.is_empty():
		var a: Array = surfaces[queue.pop_back()]
		for j in n:
			if seen.has(j):
				continue
			var b: Array = surfaces[j]
			var hgap := maxi(maxi(a[1] - b[2], b[1] - a[2]) - 1, 0)
			var vgap := absi(a[0] - b[0])
			if hgap <= max_hgap() and vgap <= max_vgap():
				seen[j] = true
				queue.append(j)
	assert_eq(seen.size(), n, "tüm yüzeyler zıplama sınırları içinde bağlı (yatay ≤%d, dikey ≤%d)" % [max_hgap(), max_vgap()])


func test_all_bodies_spawn_free_on_arena_02():
	var m := _load()
	for team in 2:
		for p: Vector2 in m.spawns[team]:
			for id in [&"chain", &"earth", &"blade"]:
				var s: Vector2 = CharacterDefs.get_def(id).body_size
				var r := Rect2(p.x - s.x * 0.5, p.y - s.y, s.x, s.y)
				assert_true(not m.rect_hits_solid(r), "%s gömülü %s" % [id, str(p)])
