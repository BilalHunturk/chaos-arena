extends CombatTestCase


func test_combo_damage_sequence():
	make_world()
	put(1, 0, &"blade", 400)
	var e := put(3, 1, &"chain", 450)
	var hits: Array[int] = []
	for k in 3:
		w.step({1: press(true, false, Vector2.RIGHT)})
		run(0.1 * S)  # hazırlık + vuruş anı
		hits.append(e.hp)
		e.pos = Vector2(450, FLOOR_Y)  # geri tepmeyi sıfırla
		e.vel = Vector2.ZERO
		run(0.2 * S)
	assert_eq(hits, [90, 80, 62] as Array[int])


func test_combo_resets_after_window():
	make_world()
	put(1, 0, &"blade", 400)
	var e := put(3, 1, &"chain", 450)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1 * S)
	e.pos = Vector2(450, FLOOR_Y)
	run(0.2 * S)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1 * S)
	e.pos = Vector2(450, FLOOR_Y)
	run(0.6 * S)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1 * S)
	assert_eq(e.hp, 70, "üçüncü vuruş kombo sıfırlandığı için 10")


func test_combo_hit_cooldown():
	make_world()
	put(1, 0, &"blade", 400)
	var e := put(3, 1, &"chain", 450)
	w.step({1: press(true, false, Vector2.RIGHT)})
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1)
	assert_eq(e.hp, 90)


func test_lunge_hits_and_refills_dash():
	make_world()
	var a := put(1, 0, &"blade", 300)
	var e := put(3, 1, &"chain", 450)
	w.step({1: press(false, false, Vector2.ZERO, Vector2(-1, 0), true)})
	assert_true(not a.dash_ready, "dash kullanıldı")
	run(0.2)
	a.pos = Vector2(300, FLOOR_Y)
	a.vel = Vector2.ZERO
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.3)
	assert_eq(e.hp, 72)
	assert_true(a.dash_ready, "isabet dash'i doldurdu")


func test_lunge_hits_only_once():
	make_world()
	put(1, 0, &"blade", 300)
	var e := put(3, 1, &"chain", 400)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.4)
	assert_eq(e.hp, 72)


func test_lunge_miss_keeps_dash_cooldown():
	make_world()
	var a := put(1, 0, &"blade", 300)
	w.step({1: press(false, false, Vector2.ZERO, Vector2(-1, 0), true)})
	run(0.2)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.3)
	assert_true(not a.dash_ready)


func test_lunge_stops_at_wall():
	make_world(true)
	var a := put(1, 0, &"blade", WALL_LEFT - 100)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.4)
	assert_true(a.pos.x + a.size().x / 2 <= WALL_LEFT + 0.5)
	assert_true(not w.map.rect_hits_solid(a.rect()))


func test_combo_blocked_by_enemy_earth_wall():
	make_world()
	put(1, 0, &"blade", 400)
	var e := put(3, 1, &"earth", 470)
	add_wall(1, Rect2(425, FLOOR_Y - 96, 32, 96))
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1)
	assert_eq(e.hp, 85, "duvarın arkasındaki vurulmaz")
