extends CombatTestCase
## Saldırı sırasında öne küçük kayma (sim'de; vuruş alanı dürüst kalsın): CharacterDefs "<anahtar>_root".


func _atk() -> InputFrame:
	return press(true, false, Vector2.RIGHT)


func _special() -> InputFrame:
	return press(false, true, Vector2.RIGHT)


func _root(f: Fighter, key: String) -> float:
	return f.def[key]


func test_combo_root_motion_distance_on_open_ground():
	make_world()
	var a := put(1, 0, &"blade", 400)
	var x0 := a.pos.x
	w.step({1: _atk()})
	run((0.04 + 0.06 + 0.02) * S)  # vuruş 1 evresi bitti, toparlanmada
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY)
	assert_near(a.pos.x - x0, _root(a, "combo1_root"), 0.01, "kombo 1: ~10 px × ölçek")
	assert_near(_root(a, "combo1_root"), 10.0 * Tuning.CHAR_SCALE, 0.01)
	assert_true(_root(a, "combo3_root") > _root(a, "combo1_root"), "bitirici daha çok kayar")


func test_finisher_and_swing_move_more():
	make_world()
	var a := put(1, 0, &"blade", 400)
	a.combo_step = 2
	a.combo_timer = 0.5
	var x0 := a.pos.x
	w.step({1: _atk()})
	run((0.08 + 0.07 + 0.02) * S)
	assert_near(a.pos.x - x0, 20.0 * Tuning.CHAR_SCALE, 0.01, "bitirici ~20 px × ölçek")
	var c := put(2, 0, &"chain", 800)
	x0 = c.pos.x
	w.step({2: _atk()})
	run((0.08 + 0.08 + 0.02) * S)
	assert_near(c.pos.x - x0, 20.0 * Tuning.CHAR_SCALE, 0.01, "savurma ~20 px × ölçek")


func test_rock_and_wall_step_is_instant_and_small():
	make_world()
	var e := put(1, 0, &"earth", 400)
	var x0 := e.pos.x
	w.step({1: _atk()})
	run((0.10 + 0.02) * S)  # taş: vuruş evresi 0 sn, hazırlık sonunda tek adım
	assert_near(e.pos.x - x0, 6.0 * Tuning.CHAR_SCALE, 0.01, "taş ~6 px × ölçek")
	run(0.2 * S)
	x0 = e.pos.x
	e.attack_cd = 0.0
	e.special_cd = 0.0
	w.step({1: _special()})
	run((0.12 + 0.02) * S)
	assert_near(e.pos.x - x0, 6.0 * Tuning.CHAR_SCALE, 0.01, "duvar ~6 px × ölçek")


func test_root_motion_follows_aim_direction_left():
	make_world()
	var a := put(1, 0, &"blade", 600)
	var x0 := a.pos.x
	w.step({1: press(true, false, Vector2.LEFT)})
	run((0.04 + 0.06 + 0.02) * S)
	assert_near(x0 - a.pos.x, 10.0 * Tuning.CHAR_SCALE, 0.01, "sola nişan: sola kayar")


func test_root_motion_stops_at_wall():
	make_world(true)
	# gövde sağ kenarı duvara 5 px kala dursun
	var a := put(1, 0, &"blade", WALL_LEFT - a_half() - 5.0)
	var x0 := a.pos.x
	w.step({1: press(true, false, Vector2.RIGHT)})
	run((0.04 + 0.06 + 0.02) * S)
	assert_true(a.pos.x - x0 < 5.5 and a.pos.x - x0 > 4.0, "duvara yaslanır: %f" % (a.pos.x - x0))
	assert_true(a.rect().end.x <= WALL_LEFT + 0.01, "duvarın içine girmez")


func a_half() -> float:
	return CharacterDefs.get_def(&"blade").body_size.x * 0.5


func test_cancelled_attack_leaves_no_residual_motion():
	make_world()
	var a := put(1, 0, &"blade", 400)
	w.step({1: _atk()})
	a.cancel_attack()
	var x := a.pos.x
	run(0.3 * S)
	assert_eq(a.pos.x, x, "iptal sonrası kayma yok")
