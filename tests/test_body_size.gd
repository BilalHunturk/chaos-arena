extends CombatTestCase
## Karaktere özgü gövde boyutları ve maç tempo sabitleri.


func test_sizes_per_character():
	make_world()
	var b := put(1, 0, &"blade", 300)
	var c := put(2, 0, &"chain", 400)
	var e := put(3, 1, &"earth", 500)
	assert_eq(b.size(), Vector2(38, 77))
	assert_eq(c.size(), Vector2(35, 84))
	assert_eq(e.size(), Vector2(63, 70))
	for f in [b, c, e]:
		assert_eq(f.rect().size, f.size())
		assert_near(f.center().y, f.pos.y - f.size().y * 0.5, 0.001)


func test_earth_collides_with_its_width():
	make_world(true)
	var e := put(1, 0, &"earth", 400)
	run(1.5, {1: press(false, false, Vector2.ZERO, Vector2(1, 0))})
	assert_near(e.pos.x + 31.5, WALL_LEFT, 1.0, "sağ kenar duvar kenarında")


func test_tempo_constants():
	assert_eq(Tuning.MATCH_TIME, 120.0)
	assert_eq(Tuning.RESPAWN_TIME, 2.0)
	assert_eq(Tuning.OVERTIME_TIME, 30.0)
	assert_eq(Tuning.CAPTURES_TO_WIN, 3)


func test_char_scale_applied():
	assert_eq(Tuning.CHAR_SCALE, 1.75)
	assert_eq(CharacterDefs.get_def(&"blade").body_size, Vector2(38, 77))
	assert_eq(CharacterDefs.get_def(&"chain").body_size, Vector2(35, 84))
	assert_eq(CharacterDefs.get_def(&"earth").body_size, Vector2(63, 70))
	assert_near(CharacterDefs.get_def(&"blade").run_speed, 380.0 * 1.75, 0.01)
	assert_near(CharacterDefs.get_def(&"chain").swing_range, 114.0 * 1.75, 0.01)
	assert_near(Tuning.DASH_SPEED, 1400.0 * 1.75, 0.01)
	assert_eq(Tuning.DASH_TIME, 0.14, "süreler değişmez")
	# Zıplama yüksekliği ≈ eskinin 1,75 katı (eski: 760²/(2·2200) ≈ 131 px)
	make_world()
	var f := put(1, 0, &"blade", 400)
	var y0 := f.pos.y
	var input := InputFrame.new()
	input.jump = true
	w.step({1: input})
	var top := y0
	for i in ticks(1.0):
		w.step({})
		top = minf(top, f.pos.y)
	var old_height := 760.0 * 760.0 / (2.0 * 2200.0)
	assert_near(y0 - top, old_height * 1.75, old_height * 1.75 * 0.06, "zıplama yüksekliği %.1f" % (y0 - top))
