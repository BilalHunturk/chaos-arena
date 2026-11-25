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
	var dmg: int = CharacterDefs.get_def(&"blade").combo_damage[0]
	assert_eq(e.hp, 100 - dmg, "vuruş anı boyunca tek kez hasar")


func test_rock_spawns_after_windup():
	make_world()
	put(1, 0, &"earth", 300)
	put(3, 1, &"chain", 900)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.05 * S)
	assert_eq(w.projectiles.size(), 0, "hazırlıkta mermi yok")
	run(0.06 * S)
	assert_eq(w.projectiles.size(), 1, "hazırlık bitince mermi var")


func test_lunge_starts_after_windup():
	make_world()
	var a := put(1, 0, &"blade", 300)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.05 * S)
	assert_true(not a.lunging, "hazırlıkta atılma yok")
	assert_near(a.pos.x, 300.0, 0.01)
	run(0.02 * S)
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
	run(0.15)
	var dmg: int = CharacterDefs.get_def(&"blade").combo_damage[0]
	assert_eq(e.hp, 100 - dmg, "sonraki saldırı isabet etti")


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
	var d0: int = CharacterDefs.get_def(&"blade").combo_damage[0]
	var d1: int = CharacterDefs.get_def(&"blade").combo_damage[1]
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.12)
	assert_eq(e.hp, 100 - d0)
	e.pos = Vector2(450, FLOOR_Y)
	e.vel = Vector2.ZERO
	run(0.03)
	w.step({1: press(true, false, Vector2.RIGHT)})  # toparlanmada basıldı: tamponlanır
	run(0.2)
	assert_eq(e.hp, 100 - d0 - d1, "tamponlanan ikinci vuruş isabet etti")


func test_no_run_movement_during_attack():
	make_world()
	var a := put(1, 0, &"earth", 400)
	w.step({1: press(true, false, Vector2.RIGHT, Vector2(1, 0))})
	var x0 := a.pos.x
	run(0.15, {1: press(false, false, Vector2.ZERO, Vector2(1, 0))})
	assert_true(absf(a.pos.x - x0) < 2.0, "saldırı sırasında koşu yok: %f" % (a.pos.x - x0))


func test_air_attack_keeps_momentum():
	make_world()
	var a := put(1, 0, &"chain", 400, FLOOR_Y - 200.0)
	a.on_floor = false
	w.step({1: press(true, false, Vector2.RIGHT)})
	assert_true(a.attack_phase != Combat.PHASE_NONE)
	a.vel.x = 150.0
	w.step({1: press(false, false, Vector2.ZERO, Vector2(-1, 0))})
	assert_near(a.vel.x, 150.0, 0.01, "havada ivme korunur, yönlendirme yok")
	assert_true(a.vel.y > 0.0, "yerçekimi sürer")


func test_jump_pressed_during_attack_fires_after():
	make_world()
	var a := put(1, 0, &"chain", 400)
	w.step({1: press(true, false, Vector2.RIGHT)})
	var j := InputFrame.new()
	j.jump = true
	var jumped_early := false
	var n := 0
	while a.attack_phase != Combat.PHASE_NONE and n < 200:
		w.step({1: j})
		n += 1
		if a.vel.y < 0.0 and a.attack_phase != Combat.PHASE_NONE:
			jumped_early = true
	assert_true(not jumped_early, "saldırı sırasında zıplamadı")
	var jumped := false
	for i in ticks(0.3):
		w.step({})
		if a.vel.y < 0.0:
			jumped = true
			break
	assert_true(jumped, "tampondaki zıplama saldırıdan sonra çıktı")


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


## Girdi vermeden/vererek saniye ilerletir; attack_start olaylarının zamanlarını (sn) döndürür.
func _start_times(seconds: float, inputs_at := {}) -> Array:
	var times: Array = []
	var n := ticks(seconds)
	for i in n:
		w.step({1: inputs_at[i]} if inputs_at.has(i) else {})
		for e in w.events:
			if e.type == "attack_start":
				times.append(float(i) * DT)
	return times


func test_buffer_chain_swing_chains_at_recovery_start():
	# Zincirci savurması kombo: vuruş anında basılan saldırı tamponlanır, toparlanma başlar başlamaz 2. vuruş başlar.
	make_world()
	var a := put(1, 0, &"chain", 400)
	var first_hit: float = (a.def.swing1_windup + a.def.swing1_active) * S
	var inputs := {0: press(true, false, Vector2.RIGHT), ticks(first_hit - 0.05): press(true, false, Vector2.RIGHT)}
	var t := _start_times(1.0, inputs)
	assert_eq(t.size(), 2, "vuruş anında basılan savurma tamponlandı ve bir kez tetiklendi")
	if t.size() == 2:
		assert_true(t[1] >= first_hit - DT * 1.5 and t[1] <= first_hit + DT * 2.5, "toparlanma başında zincirlendi: %.3f" % t[1])


func test_buffer_rock_pressed_before_cooldown_end_fires_at_end():
	make_world()
	put(1, 0, &"earth", 300)
	var rock_cd: float = CharacterDefs.get_def(&"earth").rock_cd
	var inputs := {0: press(true, false, Vector2.RIGHT), ticks(rock_cd - 0.1): press(true, false, Vector2.RIGHT)}
	var t := _start_times(1.0, inputs)
	assert_eq(t.size(), 2, "bekleme bitmeden basılan taş tamponlandı")
	if t.size() == 2:
		assert_true(t[1] >= rock_cd - DT * 1.5 and t[1] <= rock_cd + DT * 2.5, "bekleme bitince tetiklendi: %.3f" % t[1])


func test_buffer_does_not_fire_twice():
	make_world()
	put(1, 0, &"chain", 400)
	var inputs := {0: press(true, false, Vector2.RIGHT), 1: press(true, false, Vector2.RIGHT)}
	var t := _start_times(1.5, inputs)
	assert_eq(t.size(), 2, "tek tampon, tek ek saldırı")


func test_respawn_resets_facing_by_team():
	make_world()
	var a := put(1, 0, &"blade", 400)
	var b := put(2, 1, &"blade", 800)
	a.facing = -1
	b.facing = 1
	a.spawn_at(Vector2(100, FLOOR_Y))
	b.spawn_at(Vector2(900, FLOOR_Y))
	assert_eq(a.facing, 1, "takım 0 sağa bakar")
	assert_eq(b.facing, -1, "takım 1 sola bakar")


func _kill_and_respawn(a: Fighter, foe: Fighter) -> void:
	w.apply_damage(a, 999, foe, Vector2.ZERO)
	assert_true(not a.alive)
	assert_eq(a.attack_phase, Combat.PHASE_NONE, "ölüm saldırıyı iptal etti")
	a.spawn_at(Vector2(400, FLOOR_Y))
	a.invuln = 0.0
	a.on_floor = true


func test_death_during_active_cancels_and_next_life_attacks():
	make_world()
	var a := put(1, 0, &"blade", 400)
	var foe := put(3, 1, &"chain", 900)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.06 * S)
	assert_eq(a.attack_phase, Combat.PHASE_ACTIVE)
	_kill_and_respawn(a, foe)
	foe.pos = Vector2(450, FLOOR_Y)
	foe.vel = Vector2.ZERO
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1 * S)
	var dmg: int = CharacterDefs.get_def(&"blade").combo_damage[0]
	assert_eq(foe.hp, 100 - dmg, "sonraki hayat saldırabildi")


func test_death_during_recovery_cancels_and_next_life_attacks():
	make_world()
	var a := put(1, 0, &"blade", 400)
	var foe := put(3, 1, &"chain", 900)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.12 * S)
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY)
	_kill_and_respawn(a, foe)
	foe.pos = Vector2(450, FLOOR_Y)
	foe.vel = Vector2.ZERO
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.1 * S)
	var dmg: int = CharacterDefs.get_def(&"blade").combo_damage[0]
	assert_eq(foe.hp, 100 - dmg, "sonraki hayat saldırabildi")


func test_dash_during_active_does_not_cancel_attack():
	make_world()
	var a := put(1, 0, &"blade", 400)
	var e := put(3, 1, &"chain", 900)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.05 * S)
	assert_eq(a.attack_phase, Combat.PHASE_ACTIVE)
	w.step({1: press(false, false, Vector2.ZERO, Vector2.ZERO, true)})
	assert_eq(a.attack_phase, Combat.PHASE_ACTIVE, "vuruş anında dash iptal etmez")
	e.pos = Vector2(a.pos.x + 40.0 * Tuning.CHAR_SCALE, FLOOR_Y)
	e.vel = Vector2.ZERO
	run(0.05)
	var dmg: int = CharacterDefs.get_def(&"blade").combo_damage[0]
	assert_eq(e.hp, 100 - dmg, "saldırı dash sırasında yine isabet etti")


func test_dash_during_recovery_cancels_and_clears_hit_ids():
	make_world()
	var a := put(1, 0, &"blade", 400)
	var e := put(3, 1, &"chain", 450)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(0.12 * S + Tuning.HITSTOP_LIGHT)  # isabet donması saldırı evresini o kadar uzatır
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY)
	assert_true(a.attack_hit_ids.size() > 0, "vuruş kaydı var")
	w.step({1: press(false, false, Vector2.ZERO, Vector2(-1, 0), true)})
	assert_eq(a.attack_phase, Combat.PHASE_NONE)
	assert_eq(a.attack_hit_ids.size(), 0, "vuruş listesi temizlendi")
