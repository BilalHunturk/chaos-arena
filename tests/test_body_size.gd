extends CombatTestCase
## Karaktere özgü gövde boyutları ve maç tempo sabitleri.


func test_sizes_per_character():
	make_world()
	var b := put(1, 0, &"blade", 300)
	var c := put(2, 0, &"chain", 400)
	var e := put(3, 1, &"earth", 500)
	assert_eq(b.size(), Vector2(22, 44))
	assert_eq(c.size(), Vector2(20, 48))
	assert_eq(e.size(), Vector2(36, 40))
	for f in [b, c, e]:
		assert_eq(f.rect().size, f.size())
		assert_near(f.center().y, f.pos.y - f.size().y * 0.5, 0.001)


func test_earth_collides_with_its_width():
	make_world(true)
	var e := put(1, 0, &"earth", 400)
	run(1.5, {1: press(false, false, Vector2.ZERO, Vector2(1, 0))})
	assert_near(e.pos.x + 18, WALL_LEFT, 1.0, "sağ kenar duvar kenarında")


func test_tempo_constants():
	assert_eq(Tuning.MATCH_TIME, 120.0)
	assert_eq(Tuning.RESPAWN_TIME, 2.0)
	assert_eq(Tuning.OVERTIME_TIME, 30.0)
	assert_eq(Tuning.CAPTURES_TO_WIN, 3)
