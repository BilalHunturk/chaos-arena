extends CombatTestCase
## Yeni oyun modları (Sancak Topu, Surları Tut) ve 8 özgün Ferman Kartı testleri.


func test_center_flag_mode_scores_at_enemy_base_and_offers_ferman():
	var m := MapData.load_file("res://maps/arena_04.txt")
	w = World.new(m, CtfRules.MODE_CENTER_FLAG)
	assert_eq(w.ctf.flags.size(), 1, "tek nötr Altın Sancak")
	assert_eq(w.ctf.flags[0].team, CtfRules.NEUTRAL_FLAG)
	var blue := w.add_fighter(1, 0, &"blade")
	blue.pos = w.ctf.flags[0].pos
	w.step({})
	assert_eq(blue.carrying, CtfRules.NEUTRAL_FLAG, "Altın Sancak alındı")
	# Rakibin (kırmızı) üssüne götürünce sayı!
	blue.pos = w.ctf.base_of(1)
	var saw_ferman := false
	w.step({})
	for ev in w.events:
		if ev.type == "ferman_offer":
			saw_ferman = true
	assert_eq(w.ctf.score, [1, 0], "rakip üste sayı yapıldı")
	assert_eq(w.ctf.flags[0].state, FlagState.AT_BASE, "Altın Sancak merkeze döndü")
	assert_true(saw_ferman, "sayı sonrası Ferman kartı sunuldu")


func test_koth_mode_captures_contests_and_rotates():
	var m := MapData.load_file("res://maps/arena_04.txt")
	w = World.new(m, CtfRules.MODE_KOTH)
	assert_eq(w.ctf.flags.size(), 0, "Surları Tut'ta bayrak yok")
	var blue := w.add_fighter(1, 0, &"chain")
	var red := w.add_fighter(2, 1, &"earth")
	blue.pos = w.ctf.zone_pos
	red.pos = Vector2(200, 300)
	run(1.0)
	assert_eq(w.ctf.zone_owner, 0, "mavi bölgeyi tutuyor")
	assert_true(w.ctf.koth_progress[0] > 5.0, "mavi puan kazandı")
	# Kırmızı da bölgeye girince çekişme olur ve ilerleme durur
	var p_before := w.ctf.koth_progress[0]
	red.pos = w.ctf.zone_pos
	w.step({})
	assert_eq(w.ctf.zone_owner, 2, "çekişme!")
	assert_near(w.ctf.koth_progress[0], p_before, 0.001, "çekişmede puan artmaz")
	# Bölge süresi dolunca yer değiştirir
	var old_pos := w.ctf.zone_pos
	w.ctf.zone_timer = 0.05
	run(0.1)
	assert_true(w.ctf.zone_pos != old_pos, "bölge yer değiştirdi")


func test_ferman_draw_excludes_owned_and_is_deterministic():
	var c1 := FermanDefs.draw_choices([&"flame_dash", &"vampiric"] as Array[StringName], 42, 3)
	var c2 := FermanDefs.draw_choices([&"flame_dash", &"vampiric"] as Array[StringName], 42, 3)
	assert_eq(c1.size(), 3)
	assert_eq(c1, c2, "aynı tohum aynı 3 kartı çeker")
	assert_true(not c1.has(&"flame_dash") and not c1.has(&"vampiric"))


func test_fermans_iron_body_double_dash_quick_cd_and_heavy_impact():
	make_world()
	var a := put(1, 0, &"blade", 300)
	var base_hp := a.max_hp()
	var base_reach := Combat.melee_shape(a, &"combo").x
	a.add_ferman(&"iron_body")
	assert_eq(a.max_hp(), base_hp + 30)
	assert_eq(a.hp, base_hp + 30)
	a.add_ferman(&"double_dash")
	assert_eq(a.max_dash_charges(), Tuning.DASH_CHARGES + 1)
	a.add_ferman(&"quick_cd")
	w.step({1: press(false, true, Vector2.RIGHT)})
	assert_near(a.special_cd, a.def.lunge_cd * 0.7, 0.05, "bekleme %30 kısaldı")
	a.add_ferman(&"heavy_impact")
	assert_near(Combat.melee_shape(a, &"combo").x, base_reach * 1.25, 0.5, "menzil +%25 arttı")


func test_fermans_vampiric_frost_edge_and_berserk():
	make_world()
	var a := put(1, 0, &"blade", 300)
	var e := put(3, 1, &"chain", 380)
	a.add_ferman(&"vampiric")
	a.add_ferman(&"frost_edge")
	a.add_ferman(&"berserk")
	a.hp = 30  # %40 altı: Son Nefes aktif!
	assert_true(a.run_speed() > a.def.run_speed * Tuning.RUN_SPEED_MULT * 1.3, "Son Nefes hız bonusu")
	w.apply_damage(e, 20, a, Vector2.RIGHT, &"combo", e.center())
	assert_eq(e.hp, 100 - int(round(20.0 * 1.35)), "Son Nefes +%35 hasar")
	assert_true(a.hp > 30, "Kan Emici can yeniledi: %d" % a.hp)
	assert_near(e.slow_mult, 0.55, 0.01, "Ayaz Darbesi güçlü yavaşlatma")
	assert_true(e.slow_timer >= 0.55)


func test_ferman_flame_dash_spawns_burning_trail():
	make_world()
	var a := put(1, 0, &"chain", 300)
	var e := put(3, 1, &"chain", 390)
	a.add_ferman(&"flame_dash")
	w.step({1: press(false, false, Vector2.RIGHT, Vector2.RIGHT, true)})
	run(Tuning.DASH_TIME + 0.05)
	assert_eq(w.hazards.size(), 1, "dash bitiminde Alev İzi oluştu")
	run(0.35)
	assert_true(e.hp < 100, "Alev İzi üstündeki rakibi yaktı")
