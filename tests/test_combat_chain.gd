extends CombatTestCase


func test_swing_hits_in_arc_not_behind():
	make_world()
	var a := put(1, 0, &"chain", 400)
	var front := put(3, 1, &"chain", 480)
	var back := put(4, 1, &"chain", 320)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1 * S)  # hazırlık + vuruş anı
	assert_eq(front.hp, 86, "öndeki vuruldu")
	assert_eq(back.hp, 100, "arkadaki vurulmadı")


func test_swing_out_of_range_misses():
	make_world()
	put(1, 0, &"chain", 400)
	var far := put(3, 1, &"chain", 400 + 160 * Tuning.CHAR_SCALE)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1 * S)
	assert_eq(far.hp, 100)


func test_swing_cooldown():
	make_world()
	put(1, 0, &"chain", 400)
	var e := put(3, 1, &"chain", 480)
	w.step({1: press(true, false, Vector2.RIGHT)})
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1 * S)
	assert_eq(e.hp, 86, "bekleme süresinde ikinci vuruş yok")


func test_aim_zero_uses_facing():
	make_world()
	var a := put(1, 0, &"chain", 400)
	a.facing = -1
	var left := put(3, 1, &"chain", 320)
	w.step({1: press(true)})
	run(0.1 * S)
	assert_eq(left.hp, 86)


func test_attack_emits_event():
	make_world()
	put(1, 0, &"chain", 400)
	var found := false
	for i in ticks(0.15):
		w.step({1: press(true, false, Vector2.RIGHT)} if i == 0 else {})
		for e in w.events:
			if e.type == "attack" and e.source == 1:
				found = true
	assert_true(found)


func test_hook_pulls_enemy_toward_owner():
	make_world()
	var a := put(1, 0, &"chain", 300)
	var e := put(3, 1, &"chain", 550)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.55)
	var d := absf(e.pos.x - a.pos.x)
	assert_true(d < 80, "rakip yaklaştı (mesafe %f)" % d)
	assert_true(d > 15, "üstünden geçmedi (mesafe %f)" % d)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"chain").hook_damage)


func test_hook_on_wall_pulls_owner():
	make_world(true)
	var a := put(1, 0, &"chain", 400)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.7)
	assert_near(a.pos.x + a.size().x / 2, WALL_LEFT, 2.0)


func test_hook_misses_beyond_range():
	make_world()
	put(1, 0, &"chain", 200)
	var e := put(3, 1, &"chain", 1150)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(1.1)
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
	assert_near(e.pos.x + e.size().x / 2, WALL_LEFT, 1.0)


func test_hook_in_flight_survives_owner_character_switch():
	# Uçuştaki kanca, sahibi karakter değiştirse de kendi hasar/çekiş sayılarını taşır.
	make_world()
	put(1, 0, &"chain", 300)
	var e := put(3, 1, &"chain", 550)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.12 * S)  # kanca hazırlıktan çıkıp uçuşta
	w.fighters.erase(1)
	put(1, 0, &"earth", 300)
	run(0.55)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"chain").hook_damage, "kanca kendi hasarını verdi")
	assert_true(e.pos.x < 480, "rakip çekildi (x %f)" % e.pos.x)


func test_swing_blocked_by_enemy_earth_wall():
	make_world()
	put(1, 0, &"chain", 440)
	var e := put(3, 1, &"earth", 520)
	add_wall(1, Rect2(470, FLOOR_Y - 96, 32, 96))
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1)
	assert_eq(e.hp, 85, "duvarın arkasındaki vurulmaz")


func test_swing_blocked_by_solid_tile():
	# Zincirci zeminde, rakip tek karo kalınlığındaki platformun üstünde.
	make_world_with_platform(10, 18, 22)
	put(1, 0, &"chain", 656)
	var e := put(3, 1, &"chain", 656, 10 * 32)
	w.step({1: press(true, false, Vector2.UP)})
	run(0.1)
	assert_eq(e.hp, 100, "karonun öbür yanındaki vurulmaz")
