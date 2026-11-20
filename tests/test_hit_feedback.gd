extends CombatTestCase
## Akışı kesmeyen isabet: savrulma yok, kısa yavaşlama, zengin hit olayı.


func _last_hit() -> Dictionary:
	for i in range(w.events.size() - 1, -1, -1):
		if w.events[i].type == "hit":
			return w.events[i]
	return {}


func test_no_knockback():
	make_world()
	var a := put(1, 0, &"chain", 300)
	var e := put(3, 1, &"chain", 500)
	var before := e.vel
	w.apply_damage(e, 10, a, Vector2.RIGHT, &"combo", e.center())
	assert_eq(e.vel, before, "isabet hızı değiştirmez")


func test_hit_slows_run():
	make_world()
	var a := put(1, 0, &"chain", 300)
	var e := put(3, 1, &"chain", 800)
	w.apply_damage(e, 10, a, Vector2.RIGHT, &"combo", e.center())
	var inp := {3: press(false, false, Vector2.ZERO, Vector2.RIGHT)}
	run(0.1, inp)
	assert_near(e.vel.x, e.def.run_speed * Tuning.HIT_SLOW_MULT, 1.0)
	run(0.3, inp)
	assert_near(e.vel.x, e.def.run_speed, 1.0)


func test_slow_refreshes_not_stacks():
	make_world()
	var a := put(1, 0, &"chain", 300)
	var e := put(3, 1, &"chain", 800)
	w.apply_damage(e, 10, a, Vector2.RIGHT, &"combo", e.center())
	run(0.1)
	w.apply_damage(e, 10, a, Vector2.RIGHT, &"combo", e.center())
	assert_near(e.slow_timer, Tuning.HIT_SLOW_TIME, 0.001)
	assert_near(e.run_speed(), e.def.run_speed * Tuning.HIT_SLOW_MULT, 0.001)


func test_dash_not_slowed():
	make_world()
	var a := put(1, 0, &"chain", 300)
	var e := put(3, 1, &"chain", 800)
	w.apply_damage(e, 10, a, Vector2.RIGHT, &"combo", e.center())
	w.step({3: press(false, false, Vector2.ZERO, Vector2.RIGHT, true)})
	assert_near(absf(e.vel.x), Tuning.DASH_SPEED, 1.0)


func test_hit_event_has_pos_and_kind():
	make_world()
	put(1, 0, &"earth", 300)
	put(3, 1, &"chain", 600)
	w.step({1: press(true, false, Vector2.RIGHT)})
	var found := {}
	for i in ticks(0.7):
		w.step({})
		var h := _last_hit()
		if not h.is_empty():
			found = h
			break
	assert_true(not found.is_empty(), "isabet olayı geldi")
	assert_eq(found.kind, &"rock")
	assert_true(found.pos.distance_to(Vector2(600, FLOOR_Y - 22)) < 40.0, "pos mermi konumuna yakın")
