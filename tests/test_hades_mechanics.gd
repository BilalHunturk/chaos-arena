extends CombatTestCase
## Hades'ten uyarlanan mekanikler: delip geçen atılma + kanama, isabet donması, bitirici itmesi,
## ağır vuruşla kesinti. (İki dash hakkı: test_fighter_movement.)


func _atk(aim := Vector2.RIGHT) -> InputFrame:
	return press(true, false, aim)


# --- Atılma: delip geçme + kanama --------------------------------------

func test_lunge_hits_everyone_it_passes_through():
	make_world()
	put(1, 0, &"blade", 300)
	var e1 := put(3, 1, &"chain", 420)
	var e2 := put(4, 1, &"chain", 560)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.6)
	var dmg: int = CharacterDefs.get_def(&"blade").lunge_damage
	assert_eq(e1.hp, 100 - dmg, "ilk rakip vuruldu")
	assert_eq(e2.hp, 100 - dmg, "arkasındaki de vuruldu")
	assert_true(e1.bleed_time > 0.0 and e2.bleed_time > 0.0, "ikisi de kanıyor")


func test_bleed_is_15_percent_over_5_seconds():
	make_world()
	var a := put(1, 0, &"blade", 300)
	var e := put(3, 1, &"chain", 900)
	Combat.apply_bleed(e, a)
	run(0.95)
	assert_eq(e.hp, 100, "ilk saniye dolmadan hasar yok")
	run(0.1)
	assert_eq(e.hp, 97, "her saniye %3")
	run(4.0)
	assert_eq(e.hp, 85, "5 saniyede toplam %15")
	run(2.0)
	assert_eq(e.hp, 85, "kanama bitti")
	assert_eq(e.bleed_time, 0.0)


func test_bleed_uses_target_max_hp():
	make_world()
	var a := put(1, 0, &"blade", 300)
	var e := put(3, 1, &"earth", 900)  # 90 can: adım 2,70 (kesir birikir)
	var hp0 := e.hp
	Combat.apply_bleed(e, a)
	run(5.1)
	assert_eq(e.hp, hp0 - floori(hp0 * 0.15), "hedef azami canının %15'i")


func test_bleed_refreshes_not_stacks():
	make_world()
	var a := put(1, 0, &"blade", 300)
	var e := put(3, 1, &"chain", 900)
	Combat.apply_bleed(e, a)
	run(2.5)
	Combat.apply_bleed(e, a)
	assert_near(e.bleed_time, 5.0, 0.001, "süre tazelendi")
	run(6.0)
	assert_eq(e.hp, 100 - 6 - 15, "2 adım + tazelenen 5 adım")


func test_bleed_ignores_invulnerability_and_does_not_slow():
	make_world()
	var a := put(1, 0, &"blade", 300)
	var e := put(3, 1, &"chain", 900)
	Combat.apply_bleed(e, a)
	e.invuln = 10.0
	run(1.05)
	assert_eq(e.hp, 97, "dash/doğma dokunulmazlığı kanamayı durdurmaz")
	assert_eq(e.slow_timer, 0.0, "kanama yavaşlatmaz")
	assert_eq(e.hitstop, 0.0, "kanama dondurmaz")


func test_bleed_kill_credited_to_source():
	make_world()
	var a := put(1, 0, &"blade", 300)
	var e := put(3, 1, &"chain", 900)
	Combat.apply_bleed(e, a)
	e.hp = 2
	var killer := -2
	for i in ticks(1.1):
		w.step({})
		for ev in w.events:
			if ev.type == "death" and ev.target == 3:
				killer = ev.source
	assert_true(not e.alive, "kanamadan öldü")
	assert_eq(killer, 1, "öldürme kanatana yazıldı")
	assert_eq(e.bleed_time, 0.0, "ölünce kanama temizlendi")


# --- İsabet donması ----------------------------------------------------

func test_hitstop_freezes_attacker_and_victim():
	make_world()
	var a := put(1, 0, &"chain", 400)
	var e := put(3, 1, &"chain", 480)
	w.step({1: _atk()})
	var guard := 0
	while e.hp == 100 and guard < 60:
		w.step({})
		guard += 1
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"chain").swing_damage[0], "vuruldu")
	assert_true(a.hitstop > 0.0 and e.hitstop > 0.0, "ikisi de dondu")
	var t := a.attack_t
	w.step({})
	assert_near(a.attack_t, t, 0.00001, "saldırı evresi durdu")
	run(Tuning.HITSTOP_LIGHT)
	assert_eq(a.hitstop, 0.0)
	w.step({})
	assert_true(a.attack_t > t, "donma bitince evre sürüyor")


func test_ranged_hit_freezes_only_victim():
	make_world()
	var a := put(1, 0, &"earth", 300)
	var e := put(3, 1, &"chain", 300)
	w.apply_damage(e, 10, a, Vector2.RIGHT, &"rock", e.center())
	assert_true(e.hitstop > 0.0)
	assert_eq(a.hitstop, 0.0, "uzaktan vuran donmaz")


func test_dash_breaks_hitstop():
	make_world()
	var e := put(3, 1, &"chain", 480)
	e.hitstop = 0.2
	w.step({3: press(false, false, Vector2.ZERO, Vector2.LEFT, true)})
	assert_eq(e.hitstop, 0.0, "dash donmayı kırdı")
	assert_true(e.dash_timer > 0.0, "dash başladı")


func test_attack_pressed_during_hitstop_is_buffered():
	make_world()
	var a := put(1, 0, &"chain", 400)
	a.hitstop = 0.1
	w.step({1: _atk()})
	assert_eq(a.attack_phase, Combat.PHASE_NONE, "donmada saldırı başlamaz")
	run(0.1)
	assert_eq(a.attack_phase, Combat.PHASE_WINDUP, "donma bitince tampondaki saldırı başladı")


# --- Bitirici itmesi ---------------------------------------------------

func test_finisher_knocks_back():
	make_world()
	var a := put(1, 0, &"chain", 400)
	var e := put(3, 1, &"chain", 480)
	a.combo_step = 2
	a.combo_timer = 0.5
	w.step({1: _atk()})
	run(0.8)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"chain").swing_damage[2])
	assert_true(e.pos.x > 480 + a.def.swing3_knockback * 0.8, "itildi: x %.0f" % e.pos.x)


func test_blade_finisher_knocks_back_away_from_attacker():
	make_world()
	var a := put(1, 0, &"blade", 500)
	var e := put(3, 1, &"chain", 440)
	a.combo_step = 2
	a.combo_timer = 0.5
	w.step({1: _atk(Vector2.LEFT)})
	run(0.8)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"blade").combo_damage[2])
	assert_true(e.pos.x < 440 - a.def.combo3_knockback * 0.5, "sola itildi: x %.0f" % e.pos.x)


func test_first_hit_does_not_knock_back():
	make_world()
	put(1, 0, &"chain", 400)
	var e := put(3, 1, &"chain", 480)
	w.step({1: _atk()})
	run(0.5)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"chain").swing_damage[0])
	assert_near(e.pos.x, 480.0, 0.5, "ilk vuruş itmez")


# --- Ağır vuruşla kesinti ----------------------------------------------

func _finisher_vs_windup(step: int) -> Array:
	make_world()
	var a := put(1, 0, &"blade", 400)
	var e := put(3, 1, &"earth", 470)
	a.combo_step = step
	a.combo_timer = 0.5
	w.step({1: _atk()})
	var interrupted := false
	var e_in_windup_when_hit := false
	for i in ticks(0.5):
		var inputs := {}
		if i == 1:
			inputs[3] = press(true, false, Vector2.LEFT)  # rakip taş hazırlığına başlar
		var phase_before := e.attack_phase
		w.step(inputs)
		for ev in w.events:
			if ev.type == "interrupt" and ev.target == 3:
				interrupted = true
			if ev.type == "hit" and ev.target == 3 and ev.kind == &"combo":
				e_in_windup_when_hit = phase_before == Combat.PHASE_WINDUP
	return [interrupted, e_in_windup_when_hit, e]


func test_heavy_hit_interrupts_windup():
	var r := _finisher_vs_windup(2)
	assert_true(r[1], "vuruş rakibin hazırlığına denk geldi")
	assert_true(r[0], "bitirici hazırlığı kesti")
	var e: Fighter = r[2]
	var rocks := 0
	for p in w.projectiles:
		if p.kind == "rock":
			rocks += 1
	assert_eq(rocks, 0, "kesilen taş fırlatılmadı")
	assert_true(e.attack_cd > 0.0 or e.attack_phase == Combat.PHASE_NONE, "bekleme süresi geri verilmedi")


func test_light_hit_does_not_interrupt():
	var r := _finisher_vs_windup(0)
	assert_true(r[1], "vuruş rakibin hazırlığına denk geldi")
	assert_true(not r[0], "hafif vuruş kesmez")


func test_lunge_interrupts_windup():
	make_world()
	put(1, 0, &"blade", 300)
	var e := put(3, 1, &"chain", 400)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.05)
	w.step({3: press(false, true, Vector2.LEFT)})  # rakip kanca hazırlığında
	var interrupted := false
	for i in ticks(0.4):
		w.step({})
		for ev in w.events:
			if ev.type == "interrupt" and ev.target == 3:
				interrupted = true
	assert_true(interrupted, "atılma kanca hazırlığını kesti")
	assert_eq(w.projectiles.size(), 0, "kanca fırlatılmadı")
