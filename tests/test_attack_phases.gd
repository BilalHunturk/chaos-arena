extends CombatTestCase
## Saldırı evreleri: hazırlık -> vuruş anı -> toparlanma.


func _has_event(type: String) -> bool:
	for e in w.events:
		if e.type == type:
			return true
	return false


func test_windup_deals_no_damage():
	make_world()
	put(1, 0, &"blade", 400)
	var e := put(3, 1, &"chain", 450)
	w.step({1: press(true, false, Vector2.RIGHT)})
	assert_eq(e.hp, 100)
	assert_eq(w.fighters[1].attack_phase, Combat.PHASE_WINDUP)


func test_active_hits_once():
	make_world()
	put(1, 0, &"blade", 400)
	var e := put(3, 1, &"chain", 450)
	w.step({1: press(true, false, Vector2.RIGHT)})
	for i in ticks(0.15):
		w.step({})
		e.pos = Vector2(450, FLOOR_Y)  # geri tepmeyi sıfırla: menzilde kalsın
		e.vel = Vector2.ZERO
	assert_eq(e.hp, 90, "vuruş anı boyunca tek kez hasar")


func test_rock_spawns_after_windup():
	make_world()
	put(1, 0, &"earth", 300)
	put(3, 1, &"chain", 900)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.05)
	assert_eq(w.projectiles.size(), 0, "hazırlıkta mermi yok")
	run(0.06)
	assert_eq(w.projectiles.size(), 1, "hazırlık bitince mermi var")


func test_lunge_starts_after_windup():
	make_world()
	var a := put(1, 0, &"blade", 300)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.05)
	assert_true(not a.lunging, "hazırlıkta atılma yok")
	assert_near(a.pos.x, 300.0, 0.01)
	run(0.06)
	assert_true(a.lunging, "hazırlık bitince atılma başladı")
	run(0.03)
	assert_true(a.pos.x > 300.0)


func test_dash_cancel_then_next_attack_works():
	make_world()
	var a := put(1, 0, &"blade", 400)
	var e := put(3, 1, &"chain", 450)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.02)
	w.step({1: press(false, false, Vector2.ZERO, Vector2(-1, 0), true)})
	assert_eq(a.attack_phase, Combat.PHASE_NONE, "hazırlıkta dash saldırıyı iptal etti")
	run(0.4)
	assert_eq(e.hp, 100, "iptal edilen saldırı hasar vermedi")
	a.pos = Vector2(400, FLOOR_Y)
	a.vel = Vector2.ZERO
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1)
	assert_eq(e.hp, 90, "sonraki saldırı isabet etti")


func test_death_cancels_windup_no_projectile():
	make_world()
	var a := put(1, 0, &"earth", 300)
	var foe := put(3, 1, &"chain", 900)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.03)
	w.apply_damage(a, 999, foe, Vector2.ZERO)
	assert_true(not a.alive)
	assert_eq(a.attack_phase, Combat.PHASE_NONE)
	run(0.3)
	assert_eq(w.projectiles.size(), 0)


func test_buffered_combo_hit():
	make_world()
	put(1, 0, &"blade", 400)
	var e := put(3, 1, &"chain", 450)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.12)
	assert_eq(e.hp, 90)
	e.pos = Vector2(450, FLOOR_Y)
	e.vel = Vector2.ZERO
	run(0.03)
	w.step({1: press(true, false, Vector2.RIGHT)})  # toparlanmada basıldı: tamponlanır
	run(0.2)
	assert_eq(e.hp, 80, "tamponlanan ikinci vuruş isabet etti")


func test_move_during_attack():
	make_world()
	var a := put(1, 0, &"blade", 400)
	w.step({1: press(true, false, Vector2.RIGHT, Vector2(1, 0))})
	var x0 := a.pos.x
	run(0.15, {1: press(false, false, Vector2.ZERO, Vector2(1, 0))})
	assert_true(a.pos.x > x0 + 10.0, "saldırı boyunca yürüdü")


func test_attack_events():
	make_world()
	put(1, 0, &"blade", 400)
	w.step({1: press(true, false, Vector2.RIGHT)})
	assert_true(_has_event("attack_start"), "attack_start hemen")
	assert_true(not _has_event("attack"), "vuruş anı henüz yok")
	var saw := false
	for i in ticks(0.1):
		w.step({})
		if _has_event("attack"):
			saw = true
	assert_true(saw, "attack vuruş anında")
