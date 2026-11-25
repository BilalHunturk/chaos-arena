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
	var d: Array = CharacterDefs.get_def(&"blade").combo_damage
	assert_eq(hits, [100 - d[0], 100 - d[0] - d[1], 100 - d[0] - d[1] - d[2]] as Array[int])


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
	var d: Array = CharacterDefs.get_def(&"blade").combo_damage
	assert_eq(e.hp, 100 - d[0] - d[1] - d[0], "üçüncü vuruş kombo sıfırlandığı için 1. vuruş hasarı")


func test_combo_hit_cooldown():
	make_world()
	put(1, 0, &"blade", 400)
	var e := put(3, 1, &"chain", 450)
	w.step({1: press(true, false, Vector2.RIGHT)})
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"blade").combo_damage[0])


func _use_all_dashes(a: Fighter) -> void:
	for i in Tuning.DASH_CHARGES:
		w.step({1: press(false, false, Vector2.ZERO, Vector2(-1, 0), true)})
		run(Tuning.DASH_TIME + 0.02)
	assert_true(not a.dash_ready, "dash hakları kullanıldı")


func test_lunge_hits_and_refills_dash():
	make_world()
	var a := put(1, 0, &"blade", 300)
	var e := put(3, 1, &"chain", 450)
	_use_all_dashes(a)
	run(0.05)
	a.pos = Vector2(300, FLOOR_Y)
	a.vel = Vector2.ZERO
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.3)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"blade").lunge_damage)
	assert_eq(a.dash_charges, Tuning.DASH_CHARGES, "isabet tüm dash haklarını doldurdu")


func test_lunge_refill_once_per_dash_cooldown():
	make_world()
	var a := put(1, 0, &"blade", 300)
	var e := put(3, 1, &"chain", 450)
	e.def = e.def.duplicate()
	e.def.hp = 1000
	e.hp = 1000
	_use_all_dashes(a)
	a.pos = Vector2(300, FLOOR_Y)
	a.vel = Vector2.ZERO
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.3)
	assert_eq(a.dash_charges, Tuning.DASH_CHARGES, "ilk isabet doldurdu")
	run(0.5)  # atılma bitsin
	_use_all_dashes(a)
	a.special_cd = 0.0
	a.pos = Vector2(300, FLOOR_Y)
	a.vel = Vector2.ZERO
	e.pos = Vector2(450, FLOOR_Y)
	e.invuln = 0.0
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.3)
	assert_true(e.hp < 1000 - 2 * a.def.lunge_damage + 1, "ikinci atılma da vurdu")
	assert_true(a.dash_charges < Tuning.DASH_CHARGES, "aynı bekleme döngüsünde ikinci yenileme yok")
	a.hit_refill_lock = 0.0
	assert_true(a.try_hit_refill(), "kilit bitince yeniden doldurur")


func test_lunge_hits_only_once():
	make_world()
	put(1, 0, &"blade", 300)
	var e := put(3, 1, &"chain", 400)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.4)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"blade").lunge_damage)


func test_lunge_miss_keeps_dash_cooldown():
	make_world()
	var a := put(1, 0, &"blade", 300)
	_use_all_dashes(a)
	a.pos = Vector2(300, FLOOR_Y)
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
	assert_eq(e.hp, CharacterDefs.get_def(&"earth").hp, "duvarın arkasındaki vurulmaz")


func test_sword_arc_hits_body_not_only_center():
	# Rakip 60 px önde, merkezi 45 px yukarıda (zıplıyor): merkez açısı ~37° > 31° ama gövdenin alt kısmı yayın içinde.
	var origin := Vector2(0, 0)
	var half := deg_to_rad(62.0) * 0.5
	var body := Rect2(60.0 - 17.5, -45.0 - 42.0, 35.0, 84.0)
	assert_true(not Combat._in_arc(origin, body.get_center(), Vector2.RIGHT, 124.0, half), "merkez kuralı ıskalardı")
	assert_true(Combat._arc_point_on_rect(origin, body, Vector2.RIGHT, 124.0, half) != Vector2.INF, "gövde kuralı vurur")
	var behind := Rect2(-80.0, -42.0, 35.0, 84.0)
	assert_eq(Combat._arc_point_on_rect(origin, behind, Vector2.RIGHT, 124.0, half), Vector2.INF, "arkadaki vurulmaz")
	var far := Rect2(200.0, -42.0, 35.0, 84.0)
	assert_eq(Combat._arc_point_on_rect(origin, far, Vector2.RIGHT, 124.0, half), Vector2.INF, "menzil dışı vurulmaz")
