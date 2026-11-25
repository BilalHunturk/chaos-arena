extends CombatTestCase
## Zincirci: 3'lü savurma kombosu ve kanca.

const H1 := 100 - 15  ## ilk savurma vuruşundan sonra can


func test_swing_hits_in_arc_not_behind():
	make_world()
	var a := put(1, 0, &"chain", 400)
	var front := put(3, 1, &"chain", 480)
	var back := put(4, 1, &"chain", 320)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1 * S)  # hazırlık + vuruş anı
	assert_eq(front.hp, H1, "öndeki vuruldu")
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
	assert_eq(e.hp, H1, "ikinci basış tamponda: henüz ikinci vuruş yok")


func test_aim_zero_uses_facing():
	make_world()
	var a := put(1, 0, &"chain", 400)
	a.facing = -1
	var left := put(3, 1, &"chain", 320)
	w.step({1: press(true)})
	run(0.1 * S)
	assert_eq(left.hp, H1)


func test_attack_emits_event():
	make_world()
	put(1, 0, &"chain", 400)
	var found := false
	for i in ticks(0.15 * S):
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
	run(0.9)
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
	run(CharacterDefs.get_def(&"chain").hook_windup * S + 0.03)  # kanca hazırlıktan çıkıp uçuşta
	w.fighters.erase(1)
	put(1, 0, &"earth", 300)
	run(0.9)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"chain").hook_damage, "kanca kendi hasarını verdi")
	assert_true(e.pos.x < 480, "rakip çekildi (x %f)" % e.pos.x)


func test_swing_blocked_by_enemy_earth_wall():
	make_world()
	put(1, 0, &"chain", 440)
	var e := put(3, 1, &"earth", 520)
	add_wall(1, Rect2(470, FLOOR_Y - 96, 32, 96))
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1 * S)
	assert_eq(e.hp, CharacterDefs.get_def(&"earth").hp, "duvarın arkasındaki vurulmaz")


func test_swing_blocked_by_solid_tile():
	# Zincirci zeminde, rakip tek karo kalınlığındaki platformun üstünde.
	make_world_with_platform(10, 18, 22)
	put(1, 0, &"chain", 656)
	var e := put(3, 1, &"chain", 656, 10 * 32)
	w.step({1: press(true, false, Vector2.UP)})
	run(0.1 * S)
	assert_eq(e.hp, 100, "karonun öbür yanındaki vurulmaz")


func _atk() -> InputFrame:
	return press(true, false, Vector2.RIGHT)


func test_swing_combo_damage_sequence():
	make_world()
	put(1, 0, &"chain", 400)
	var e := put(3, 1, &"chain", 480)
	var hits: Array[int] = []
	for k in 3:
		w.step({1: _atk()})
		run(0.25 * S)  # hazırlık + vuruş anı (bitirici dahil)
		hits.append(e.hp)
		e.pos = Vector2(480, FLOOR_Y)
		e.vel = Vector2.ZERO
		run(0.25 * S)  # toparlanma biter, kombo penceresi içinde
	var d: Array = CharacterDefs.get_def(&"chain").swing_damage
	assert_eq(hits, [100 - d[0], 100 - d[0] - d[1], 100 - d[0] - d[1] - d[2]] as Array[int], "15 + 18 + 25")


func test_swing_combo_chains_with_buffered_press():
	# Vuruş anında basılan saldırı toparlanmayı keser, 2. vuruş (ters savurma) hemen başlar.
	make_world()
	var a := put(1, 0, &"chain", 400)
	w.step({1: _atk()})
	run((a.def.swing1_windup + a.def.swing1_active * 0.5) * S)
	assert_eq(a.attack_phase, Combat.PHASE_ACTIVE)
	w.step({1: _atk()})
	run(a.def.swing1_active * 0.5 * S + DT)
	assert_eq(a.attack_step, 1, "ikinci vuruş")
	assert_eq(a.attack_phase, Combat.PHASE_WINDUP, "toparlanma atlandı")


func test_swing_combo_resets_after_window():
	make_world()
	var a := put(1, 0, &"chain", 400)
	w.step({1: _atk()})
	run(0.5 * S)
	assert_eq(a.combo_step, 1)
	run(a.def.swing_window + 0.05)
	assert_eq(a.combo_step, 0, "pencere geçti: kombo başa döndü")


func test_swing_finisher_not_chained():
	make_world()
	var a := put(1, 0, &"chain", 400)
	a.combo_step = 2
	a.combo_timer = 0.5
	w.step({1: _atk()})
	run((a.def.swing3_windup + a.def.swing3_active + 0.02) * S)
	assert_eq(a.attack_step, 2)
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY)
	w.step({1: _atk()})
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY, "bitirici zincirlenmez")


func test_swing_finisher_wider_arc():
	# Nişanın ~56° üstündeki rakip: 1. vuruşun ±38° yayı dışında, bitiricinin ±60° yayı içinde.
	make_world()
	var a := put(1, 0, &"chain", 400)
	var c := a.center()
	var reach: float = a.def.swing_range * 0.88
	var target := c + Vector2.from_angle(deg_to_rad(-56.0)) * reach
	var e := put(3, 1, &"chain", target.x, target.y + e_half(a))
	e.vel = Vector2.ZERO
	w.step({1: _atk()})
	_hold(e, target, 0.3 * S)
	assert_eq(e.hp, 100, "dar yay ıskaladı")
	run(0.6 * S)  # toparlanma biter
	a.combo_step = 2
	a.combo_timer = 0.5
	w.step({1: _atk()})
	_hold(e, target, 0.25 * S)
	assert_eq(e.hp, 100 - a.def.swing_damage[2], "bitirici geniş yayla vurdu")


func test_swing_finisher_steps_forward():
	make_world()
	var a := put(1, 0, &"chain", 400)
	a.combo_step = 2
	a.combo_timer = 0.5
	var x0 := a.pos.x
	w.step({1: _atk()})
	run((a.def.swing3_windup + a.def.swing3_active + 0.02) * S)
	assert_near(a.pos.x - x0, a.def.swing3_root, 0.01, "bitirici öne adım atar")


func e_half(f: Fighter) -> float:
	return f.size().y * 0.5


## Rakibi havada sabit tutarak (yerçekimi düşürmesin) saniye ilerletir.
func _hold(e: Fighter, center: Vector2, seconds: float) -> void:
	for i in ticks(seconds):
		e.pos = center + Vector2(0, e.size().y * 0.5)
		e.vel = Vector2.ZERO
		w.step({})
