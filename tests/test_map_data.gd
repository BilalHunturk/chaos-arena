extends TestCase

const SMALL := "#####\n#b.R#\n#...#\n#####"


func test_parse_small():
	var m := MapData.from_text(SMALL)
	assert_eq(m.width, 5)
	assert_eq(m.height, 4)
	assert_true(m.is_solid(0, 0))
	assert_true(not m.is_solid(2, 2))
	assert_true(m.is_solid(-1, 2), "sol sınır dışı katı")
	assert_true(m.is_solid(5, 2), "sağ sınır dışı katı")
	assert_vec_near(m.base_pos[1], Vector2(3.5 * 32, 2 * 32))
	assert_eq(m.spawns[0].size(), 1)
	assert_vec_near(m.spawns[0][0], Vector2(1.5 * 32, 2 * 32))


func test_parse_ignores_crlf_and_blank_lines():
	var m := MapData.from_text("\r\n#####\r\n#b.R#\r\n#...#\r\n#####\r\n\r\n")
	assert_eq(m.width, 5)
	assert_eq(m.height, 4)


func test_solid_at_pixel_and_rect():
	var m := MapData.from_text(SMALL)
	assert_true(m.is_solid_at(Vector2(10, 10)))
	assert_true(not m.is_solid_at(Vector2(80, 80)))
	# karonun kenarına değmek çarpışma değil
	assert_true(not m.rect_hits_solid(Rect2(32, 32, 96, 64)))
	assert_true(m.rect_hits_solid(Rect2(31, 32, 10, 10)))


func test_arena_enclosed_symmetric_complete():
	var m := MapData.load_file("res://maps/arena_01.txt")
	assert_true(m != null, "harita yüklendi")
	for x in m.width:
		assert_true(m.is_solid(x, 0), "üst kenar %d" % x)
		assert_true(m.is_solid(x, m.height - 1), "alt kenar %d" % x)
	for y in m.height:
		assert_true(m.is_solid(0, y), "sol kenar %d" % y)
		assert_true(m.is_solid(m.width - 1, y), "sağ kenar %d" % y)
	for y in m.height:
		for x in m.width:
			if m.is_solid(x, y) != m.is_solid(m.width - 1 - x, y):
				assert_true(false, "simetri bozuk %d,%d" % [x, y])
				return
	assert_eq(m.spawns[0].size(), 3)
	assert_eq(m.spawns[1].size(), 3)
	assert_true(m.width >= 120)
	assert_true(m.base_pos[0].x < m.base_pos[1].x, "mavi üs solda")
	assert_near(m.base_pos[0].x + m.base_pos[1].x, m.width * 32.0, 0.5, "üsler simetrik")


func test_arena_bases_and_spawns_on_floor():
	var m := MapData.load_file("res://maps/arena_01.txt")
	var points: Array = [m.base_pos[0], m.base_pos[1]]
	points.append_array(m.spawns[0])
	points.append_array(m.spawns[1])
	for p: Vector2 in points:
		assert_true(not m.is_solid_at(p + Vector2(0, -1)), "nokta boşlukta %s" % str(p))
		assert_true(m.is_solid_at(p + Vector2(0, 1)), "altı zemin %s" % str(p))
