extends CombatTestCase


func _wall_count() -> int:
	return w.walls.size()


func test_rock_travels_and_hits():
	make_world()
	put(1, 0, &"earth", 300)
	var e := put(3, 1, &"chain", 600)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.12 * S)  # hazırlık
	assert_eq(w.projectiles.size(), 1)
	run(0.4)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"earth").rock_damage)
	assert_eq(w.projectiles.size(), 0, "isabet edince yok oldu")


func test_rock_stops_at_tile():
	make_world(true)
	put(1, 0, &"earth", 400)
	var e := put(3, 1, &"chain", 900)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(1.0)
	assert_eq(e.hp, 100, "duvarın arkası korunuyor")
	assert_eq(w.projectiles.size(), 0)


func test_rock_ignores_ally():
	make_world()
	put(1, 0, &"earth", 300)
	var ally := put(2, 0, &"chain", 400)
	var e := put(3, 1, &"chain", 600)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.5)
	assert_eq(ally.hp, 100)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"earth").rock_damage, "takım arkadaşının içinden geçti")


func test_wall_blocks_enemy_not_ally():
	make_world()
	put(1, 0, &"earth", 300)
	var e := put(3, 1, &"chain", 500)
	var ally := put(2, 0, &"chain", 520)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.15 * S)  # hazırlık
	assert_eq(_wall_count(), 1)
	var rect: Rect2 = w.walls[0].rect
	run(1.0, {3: press(false, false, Vector2.ZERO, Vector2(-1, 0)), 2: press(false, false, Vector2.ZERO, Vector2(-1, 0))})
	assert_near(e.pos.x - e.size().x / 2, rect.end.x, 1.0, "rakip duvarda durdu")
	assert_true(ally.pos.x < rect.position.x, "takım arkadaşı geçti")


func test_wall_blocks_enemy_rock():
	make_world()
	var a := put(1, 0, &"earth", 300)
	put(3, 1, &"earth", 600)
	w.step({1: press(false, true, Vector2.RIGHT)})
	w.step({3: press(true, false, Vector2.LEFT)})
	run(1.0)
	assert_eq(a.hp, CharacterDefs.get_def(&"earth").hp, "duvar kayayı durdurdu")
	assert_eq(w.projectiles.size(), 0)


func test_wall_expires_after_4s():
	make_world()
	put(1, 0, &"earth", 300)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.15 * S)  # hazırlık; duvar bu sırada doğar
	var life: float = CharacterDefs.get_def(&"earth").wall_life
	run(life - 0.2)
	assert_eq(_wall_count(), 1)
	run(0.35)
	assert_eq(_wall_count(), 0)


func test_wall_sits_on_floor_when_cast_in_air():
	make_world()
	put(1, 0, &"earth", 300, FLOOR_Y - 100)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.15 * S)
	var rect: Rect2 = w.walls[0].rect
	assert_near(rect.end.y, FLOOR_Y, 0.5)


func test_enemy_inside_new_wall_can_walk_out():
	make_world()
	put(1, 0, &"earth", 300)
	var e := put(3, 1, &"chain", 348)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.15 * S)
	var rect: Rect2 = w.walls[0].rect
	assert_true(rect.intersects(e.rect()), "rakip duvarın içinde başladı")
	run(0.5, {3: press(false, false, Vector2.ZERO, Vector2(1, 0))})
	assert_true(not rect.intersects(e.rect()), "duvardan çıktı")
	run(0.5, {3: press(false, false, Vector2.ZERO, Vector2(-1, 0))})
	assert_true(e.pos.x - e.size().x / 2 >= rect.end.x - 0.5, "geri giremedi")


func test_rock_in_flight_survives_owner_character_switch():
	# Uçuştaki taş, sahibi karakter değiştirse de kendi hasarını taşır (sahibin güncel def'i okunmaz).
	make_world()
	put(1, 0, &"earth", 300)
	var e := put(3, 1, &"chain", 600)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.12 * S)  # taş hazırlıktan çıkıp uçuşta
	w.fighters.erase(1)
	put(1, 0, &"chain", 100)
	run(0.5)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"earth").rock_damage, "taş kendi hasarını verdi")
	assert_eq(w.projectiles.size(), 0)
