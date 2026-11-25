extends CombatTestCase
## Asimetrik harita (arena_03 "Hisar ve Çarşı"), rüzgâr bacası (~), kırılabilir barikat (=)
## ve CS tarzı devre arası taraf değişimi (halftime swap) testleri.

const ARENA_03 := "res://maps/arena_03.txt"


func test_arena_03_loads_enclosed_and_asymmetric():
	var m := MapData.load_file(ARENA_03)
	assert_true(m != null, "arena_03 yüklendi")
	assert_eq(m.width, 120)
	assert_eq(m.height, 36)
	assert_true(m.asymmetric, "asimetrik bayrağı açık")
	assert_eq(m.zone_names.size(), 3, "3 bölge adı var")
	assert_eq(m.spawns[0].size(), 3)
	assert_eq(m.spawns[1].size(), 3)
	assert_true(m.barricades.size() >= 2, "en az 2 kırılabilir barikat: %d" % m.barricades.size())
	# Dış sınırlar kapalı
	for x in m.width:
		assert_true(m.is_solid(x, 0) and m.is_solid(x, m.height - 1), "üst/alt sınır %d" % x)
	for y in m.height:
		assert_true(m.is_solid(0, y) and m.is_solid(m.width - 1, y), "yan sınır %d" % y)
	# Gerçekten asimetrik: Hisar bayrağı yüksek avluda, Çarşı bayrağı zeminde
	assert_true(m.base_pos[0].y < m.base_pos[1].y - 100.0, "sol/sağ üs yükseklikleri farklı")
	# Rüzgâr bacası ve pedler mevcut
	var winds := 0
	var pads := 0
	for y in m.height:
		for x in m.width:
			if m.tile_at(x, y) == MapData.WIND:
				winds += 1
			elif m.tile_at(x, y) == MapData.PAD:
				pads += 1
	assert_true(winds >= 20, "rüzgâr bacaları var: %d" % winds)
	assert_true(pads >= 4, "zıplama pedleri var: %d" % pads)


func test_arena_03_all_spawns_and_bases_clear_for_all_characters():
	var m := MapData.load_file(ARENA_03)
	var world := World.new(m)
	for side in 2:
		var base := m.base_pos[side]
		assert_true(m.is_solid_at(base + Vector2(0, 1)), "üs altı zemin (side %d)" % side)
		for p: Vector2 in m.spawns[side]:
			var cx := floori(p.x / Tuning.TILE)
			var cy := floori((p.y + 1.0) / Tuning.TILE)
			assert_true(m.is_solid(cx, cy) or m.is_one_way(cx, cy), "doğma altı zemin/platform %s" % str(p))
			for id in CharacterDefs.IDS:
				var s: Vector2 = CharacterDefs.get_def(id).body_size
				var r := Rect2(p.x - s.x * 0.5, p.y - s.y, s.x, s.y)
				assert_true(not m.rect_hits_solid(r), "%s katı karoya gömülü %s" % [id, str(p)])
				for b in world.barricades:
					assert_true(not r.intersects(b.rect), "%s barikata gömülü %s" % [id, str(p)])


func test_wind_updraft_lifts_fighter():
	var rows: Array[String] = []
	for y in 14:
		var line := ""
		for x in 20:
			if y == 0 or y == 13 or x == 0 or x == 19:
				line += "#"
			elif x >= 8 and x <= 10 and y >= 4 and y <= 12:
				line += "~"
			else:
				line += "."
		rows.append(line)
	w = World.new(MapData.from_text("\n".join(rows)))
	var f := w.add_fighter(1, 0, &"chain")
	f.pos = Vector2(9.5 * 32.0, 13 * 32.0)
	f.invuln = 0.0
	var y0 := f.pos.y
	run(0.45)
	assert_true(f.pos.y < y0 - 120.0, "rüzgâr bacası yukarı kaldırdı: dy=%.1f" % (y0 - f.pos.y))


func test_breakable_barricade_blocks_breaks_and_rebuilds():
	var rows: Array[String] = []
	for y in 14:
		var line := ""
		for x in 24:
			if y == 0 or y == 13 or x == 0 or x == 23:
				line += "#"
			elif x == 12 and y >= 9 and y <= 12:
				line += "="
			elif y == 12 and x == 3:
				line += "b"
			elif y == 12 and x == 20:
				line += "r"
			else:
				line += "."
		rows.append(line)
	w = World.new(MapData.from_text("\n".join(rows)))
	assert_eq(w.barricades.size(), 1, "tek dikey barikat gruplandı")
	var a := put(1, 0, &"blade", 330)
	# Sağlamken yürümeyi engeller
	run(0.5, {1: press(false, false, Vector2.RIGHT, Vector2.RIGHT)})
	assert_true(a.rect().end.x <= w.barricades[0].rect.position.x + 1.0, "sağlam barikat durdurdu")
	# Saldırarak kır
	var broke := false
	for k in 5:
		w.step({1: press(true, false, Vector2.RIGHT)})
		for i in ticks(0.28):
			w.step({})
			for ev in w.events:
				if ev.type == "barricade_break":
					broke = true
	assert_true(broke, "barikat kırıldı")
	assert_eq(w.barricades[0].hp, 0)
	# Kırılınca içinden geçilebilir
	run(0.6, {1: press(false, false, Vector2.RIGHT, Vector2.RIGHT)})
	assert_true(a.pos.x > w.barricades[0].rect.end.x + 10.0, "kırık barikattan geçildi")
	# Süre dolunca yeniden kurulur
	run(Tuning.BARRICADE_RESPAWN + 0.2)
	assert_eq(w.barricades[0].hp, Tuning.BARRICADE_HP, "barikat yeniden kuruldu")


func test_halftime_swaps_sides_preserves_score_and_scores_at_new_base():
	var m := MapData.load_file(ARENA_03)
	w = World.new(m)
	var blue := w.add_fighter(1, 0, &"blade")
	var red := w.add_fighter(2, 1, &"chain")
	assert_eq(w.ctf.half, 1)
	assert_true(not w.ctf.sides_swapped)
	assert_vec_near(w.ctf.base_of(0), m.base_pos[0], 0.5)
	assert_vec_near(w.ctf.base_of(1), m.base_pos[1], 0.5)
	# 1. yarıda mavi 1 sayı yapsın
	blue.pos = w.ctf.base_of(1)
	w.step({})
	blue.pos = w.ctf.base_of(0)
	w.step({})
	assert_eq(w.ctf.score, [1, 0], "1. yarı sayısı")
	# Süre yarıya inince devre arası tetiklenir!
	w.ctf.time_left = Tuning.MATCH_TIME * 0.5 + 0.05
	var saw_halftime := false
	for i in ticks(0.2):
		w.step({})
		for ev in w.events:
			if ev.type == "halftime":
				saw_halftime = true
	assert_true(saw_halftime, "süre yarısında devre arası tetiklendi")
	assert_eq(w.ctf.half, 2)
	assert_true(w.ctf.sides_swapped)
	assert_eq(w.ctf.score, [1, 0], "skor korundu")
	# Üsler yer değiştirdi! Mavi artık sağda (Çarşı), Kırmızı artık solda (Hisar)
	assert_vec_near(w.ctf.base_of(0), m.base_pos[1], 0.5, "mavi üs sağa geçti")
	assert_vec_near(w.ctf.base_of(1), m.base_pos[0], 0.5, "kırmızı üs sola geçti")
	assert_true(blue.pos.x > m.width * Tuning.TILE * 0.5, "mavi yeni tarafta doğdu")
	assert_true(red.pos.x < m.width * Tuning.TILE * 0.5, "kırmızı yeni tarafta doğdu")
	assert_eq(blue.facing, -1, "sağdaki mavi sola bakar")
	assert_eq(red.facing, 1, "soldaki kırmızı sağa bakar")
	# 2. yarıda mavi artık soldaki kırmızı bayrağı alıp sağdaki kendi yeni üssüne getirerek sayı yapar
	blue.pos = w.ctf.base_of(1)
	w.step({})
	assert_eq(blue.carrying, 1)
	blue.pos = w.ctf.base_of(0)
	w.step({})
	assert_eq(w.ctf.score, [2, 0], "2. yarı yeni üsten sayı yapıldı")


func test_symmetric_map_does_not_halftime_swap():
	var m := MapData.load_file("res://maps/arena_02.txt")
	w = World.new(m)
	assert_true(not w.ctf.halftime_enabled, "simetrik haritada devre arası kapalı")
	w.ctf.time_left = Tuning.MATCH_TIME * 0.5 + 0.05
	run(0.2)
	assert_true(not w.ctf.sides_swapped)
	assert_eq(w.ctf.half, 1)
