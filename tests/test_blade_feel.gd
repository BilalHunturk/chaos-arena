extends CombatTestCase
## Kılıççı kombo hissi: vuruşa özgü süreler, zincirleme, bitirici kilidi, menzil.


func _atk() -> InputFrame:
	return press(true, false, Vector2.RIGHT)


func test_per_hit_durations():
	make_world()
	var a := put(1, 0, &"blade", 400)
	var want := [[0.035, 0.07, 0.065], [0.045, 0.07, 0.075], [0.075, 0.08, 0.14]]
	for i in 3:
		a.attack_step = i
		a.attack_kind = &"combo"
		assert_near(Combat.phase_duration(a, &"combo", Combat.PHASE_WINDUP), want[i][0] * S, 0.00001)
		assert_near(Combat.phase_duration(a, &"combo", Combat.PHASE_ACTIVE), want[i][1] * S, 0.00001)
		assert_near(Combat.phase_duration(a, &"combo", Combat.PHASE_RECOVERY), want[i][2] * S, 0.00001)


func test_chained_press_skips_rest_of_recovery():
	make_world()
	var a := put(1, 0, &"blade", 400)
	w.step({1: _atk()})
	run((0.04 + 0.06 + 0.02) * S)  # vuruş 1 toparlanmasının başı
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY)
	assert_eq(a.attack_step, 0)
	w.step({1: _atk()})
	assert_eq(a.attack_phase, Combat.PHASE_WINDUP, "toparlanma hemen biter, sıradaki hazırlık başlar")
	assert_eq(a.attack_step, 1)


func test_unchained_recovery_plays_fully():
	make_world()
	var a := put(1, 0, &"blade", 400)
	w.step({1: _atk()})
	run((0.04 + 0.06 + 0.03) * S)
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY)
	run(0.02 * S)
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY, "basış yok: toparlanma sürüyor")
	run(0.07 * S)
	assert_eq(a.attack_phase, Combat.PHASE_NONE)


func test_finisher_recovery_not_chained():
	make_world()
	var a := put(1, 0, &"blade", 400)
	a.combo_step = 2
	a.combo_timer = 0.5
	w.step({1: _atk()})
	run((0.08 + 0.07 + 0.02) * S)
	assert_eq(a.attack_step, 2)
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY)
	w.step({1: _atk()})
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY, "bitirici zincirlenmez")


func _dash() -> InputFrame:
	return press(false, false, Vector2.ZERO, Vector2.ZERO, true)


func test_finisher_recovery_blocks_dash_when_locked():
	make_world()
	var a := put(1, 0, &"blade", 400)
	a.combo_step = 2
	a.combo_timer = 0.5
	w.step({1: _atk()})
	run((0.08 + 0.07 + 0.02) * S)
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY)
	w.step({1: _dash()})
	assert_true(a.dash_timer <= 0.0, "kilit: dash yok")
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY)


func test_finisher_windup_still_dash_cancelable():
	make_world()
	var a := put(1, 0, &"blade", 400)
	a.combo_step = 2
	a.combo_timer = 0.5
	w.step({1: _atk()})
	run(0.02 * S)
	w.step({1: _dash()})
	assert_true(a.dash_timer > 0.0)


func test_hit1_recovery_dash_cancelable():
	make_world()
	var a := put(1, 0, &"blade", 400)
	w.step({1: _atk()})
	run((0.04 + 0.06 + 0.02) * S)
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY)
	w.step({1: _dash()})
	assert_true(a.dash_timer > 0.0)
	assert_eq(a.attack_phase, Combat.PHASE_NONE)


func test_reach_inside_hit_outside_miss():
	make_world()
	var a := put(1, 0, &"blade", 300)
	var reach: float = a.def.combo_range + a.size().x * 0.5  # merkezden uca; kılıç izinin görünür ucu da bu
	# Kılıç gövdeye değince vurur: içerideki hedefin gövde kenarı uçtan 3 px içeride (merkezi uçtan öte)
	var half_w: float = CharacterDefs.get_def(&"chain").body_size.x * 0.5
	var inside := put(3, 1, &"chain", 300 + reach + half_w - 3.0)
	# vuruş evresinde öne kayma (combo1_root) menzili o kadar öteler: dışarıdaki hedefin gövde kenarı kaymadan da 3 px uzakta
	var outside := put(4, 1, &"chain", 300 + a.def.combo1_root + reach + half_w + 3.0)
	w.step({1: _atk()})
	run(0.12 * S)
	var dmg: int = CharacterDefs.get_def(&"blade").combo_damage[0]
	assert_eq(inside.hp, 100 - dmg, "menzil içi vurulur")
	assert_eq(outside.hp, 100, "menzil dışı vurulmaz")
