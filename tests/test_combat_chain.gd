extends CombatTestCase


func test_swing_hits_in_arc_not_behind():
	make_world()
	var a := put(1, 0, &"chain", 400)
	var front := put(3, 1, &"chain", 480)
	var back := put(4, 1, &"chain", 320)
	w.step({1: press(true, false, Vector2.RIGHT)})
	assert_eq(front.hp, 86, "öndeki vuruldu")
	assert_eq(back.hp, 100, "arkadaki vurulmadı")


func test_swing_out_of_range_misses():
	make_world()
	put(1, 0, &"chain", 400)
	var far := put(3, 1, &"chain", 560)
	w.step({1: press(true, false, Vector2.RIGHT)})
	assert_eq(far.hp, 100)


func test_swing_cooldown():
	make_world()
	put(1, 0, &"chain", 400)
	var e := put(3, 1, &"chain", 480)
	w.step({1: press(true, false, Vector2.RIGHT)})
	w.step({1: press(true, false, Vector2.RIGHT)})
	assert_eq(e.hp, 86, "bekleme süresinde ikinci vuruş yok")


func test_aim_zero_uses_facing():
	make_world()
	var a := put(1, 0, &"chain", 400)
	a.facing = -1
	var left := put(3, 1, &"chain", 320)
	w.step({1: press(true)})
	assert_eq(left.hp, 86)


func test_attack_emits_event():
	make_world()
	put(1, 0, &"chain", 400)
	w.step({1: press(true, false, Vector2.RIGHT)})
	var found := false
	for e in w.events:
		if e.type == "attack" and e.source == 1:
			found = true
	assert_true(found)


func test_hook_pulls_enemy_toward_owner():
	make_world()
	var a := put(1, 0, &"chain", 300)
	var e := put(3, 1, &"chain", 550)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.45)
	var d := absf(e.pos.x - a.pos.x)
	assert_true(d < 80, "rakip yaklaştı (mesafe %f)" % d)
	assert_true(d > 15, "üstünden geçmedi (mesafe %f)" % d)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"chain").hook_damage)


func test_hook_on_wall_pulls_owner():
	make_world(true)
	var a := put(1, 0, &"chain", 400)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.6)
	assert_near(a.pos.x + Tuning.FIGHTER_SIZE.x / 2, WALL_LEFT, 2.0)


func test_hook_misses_beyond_range():
	make_world()
	put(1, 0, &"chain", 200)
	var e := put(3, 1, &"chain", 800)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(1.0)
	assert_eq(e.hp, 100)
	assert_eq(w.projectiles.size(), 0, "kanca menzil sonunda yok oldu")


func test_hook_pull_stops_at_wall():
	# Duvarın arkasındaki rakip duvara doğru çekilirse duvarın içine girmemeli.
	make_world(true)
	put(1, 0, &"chain", 900)
	var e := put(3, 1, &"chain", 500)
	e.pull_vel = Vector2(1100, 0)
	e.pull_timer = 0.4
	for i in ticks(0.5):
		w.step({})
		assert_true(not w.map.rect_hits_solid(e.rect()), "duvara gömülmedi")
	assert_near(e.pos.x + Tuning.FIGHTER_SIZE.x / 2, WALL_LEFT, 1.0)
