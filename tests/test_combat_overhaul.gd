extends CombatTestCase
## Yenilenen dövüş mekanikleri: Dash-Strike, Kombo->Özel iptali, Mükemmel Kaçış,
## Silah Çarpışması (Clash), Havada Tutunma, Kanama Patlatma, 6 yeni özgün yetenek ve Loadout.


func test_dash_strike_bonus_damage_and_reach():
	make_world()
	var a := put(1, 0, &"blade", 300)
	var e := put(3, 1, &"chain", 440)
	w.step({1: press(false, false, Vector2.RIGHT, Vector2.RIGHT, true)})
	run(0.04)  # dash ortasında saldırıya bas -> Dash-Strike!
	w.step({1: press(true, false, Vector2.RIGHT)})
	assert_true(a.attack_is_dash_strike, "dash sırasında saldırı Dash-Strike oldu")
	run(0.18)
	var expected_dmg: int = a.def.combo_damage[0] + Tuning.DASH_STRIKE_BONUS_DMG
	assert_eq(e.hp, 100 - expected_dmg, "Dash-Strike ek hasar verdi")


func test_combo_recovery_cancels_into_special():
	make_world()
	var a := put(1, 0, &"blade", 300)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run((a.def.combo1_windup + a.def.combo1_active + 0.01) * S)
	assert_eq(a.attack_phase, Combat.PHASE_RECOVERY)
	w.step({1: press(false, false, Vector2.RIGHT, Vector2.ZERO, false, true)})  # Özel 2 (Hilal Süpürmesi)
	assert_eq(a.attack_kind, &"crescent", "kombo toparlanmasından Özel 2'ye akıcı geçti")
	assert_eq(a.attack_phase, Combat.PHASE_WINDUP)


func test_perfect_dodge_refunds_dash_cooldown():
	make_world()
	var a := put(1, 0, &"blade", 300)
	var e := put(3, 1, &"chain", 380)
	# e dash atar (i-frame aktif, dash_cd dolu)
	w.step({3: press(false, false, Vector2.LEFT, Vector2.LEFT, true)})
	var cd_before := e.dash_cd
	var saw_pd := false
	w.apply_damage(e, 20, a, Vector2.RIGHT, &"combo", e.center())
	for ev in w.events:
		if ev.type == "perfect_dodge" and ev.target == 3:
			saw_pd = true
	assert_true(saw_pd, "perfect_dodge olayı üretildi")
	assert_eq(e.hp, 100, "hasar almadı")
	assert_true(e.dash_cd < cd_before, "dash bekleme süresi kısaldı")


func test_melee_clash_prevents_blind_trade_and_recoils():
	make_world()
	var a := put(1, 0, &"blade", 400)
	var b := put(3, 1, &"blade", 470)
	w.step({1: press(true, false, Vector2.RIGHT), 3: press(true, false, Vector2.LEFT)})
	var clashed := false
	for i in ticks(0.25):
		w.step({})
		for ev in w.events:
			if ev.type == "clash":
				clashed = true
	assert_true(clashed, "aynı anda savrulan iki kılıç çarpıştı")
	assert_eq(a.hp, 100, "çarpışmada hasar yok (a)")
	assert_eq(b.hp, 100, "çarpışmada hasar yok (b)")


func test_aerial_melee_hit_lifts_both_fighters():
	make_world()
	var a := put(1, 0, &"blade", 400, FLOOR_Y - 180)
	var e := put(3, 1, &"chain", 460, FLOOR_Y - 180)
	a.on_floor = false
	e.on_floor = false
	a.vel.y = 300.0
	e.vel.y = 300.0
	w.apply_damage(e, 14, a, Vector2.RIGHT, &"combo", e.center())
	assert_true(a.vel.y < 0.0 and e.vel.y < 0.0, "havada yakın vuruş ikisini de havada tuttu")


func test_blade_finisher_detonates_bleed():
	make_world()
	var a := put(1, 0, &"blade", 400)
	var e := put(3, 1, &"chain", 460)
	Combat.apply_bleed(e, a)
	a.combo_step = 2
	a.combo_timer = 0.5
	var detonated := false
	w.step({1: press(true, false, Vector2.RIGHT)})
	for i in ticks(0.3):
		w.step({})
		for ev in w.events:
			if ev.type == "bleed_detonate" and ev.target == 3:
				detonated = true
	assert_true(detonated, "bitirici kanamayı patlattı")
	assert_eq(e.bleed_time, 0.0, "kanama tüketildi")
	assert_true(e.hp < 100 - a.def.combo_damage[2], "kanama patlaması ek hasar verdi")


func test_blade_crescent_hits_and_slices_enemy_rock():
	make_world()
	var a := put(1, 0, &"blade", 400)
	var e := put(3, 1, &"earth", 520)
	# Rakip kaya fırlatsın, Kılıççı Hilal Süpürmesi (Özel 2) kullansın
	w.projectiles.append({
		"id": w.new_entity_id(), "kind": "rock", "owner_id": 3, "team": 1,
		"pos": Vector2(490, a.center().y), "vel": Vector2(-50, 0), "radius": 18.0,
		"traveled": 0.0, "max_range": 900.0, "damage": 20,
	})
	w.step({1: press(false, false, Vector2.RIGHT, Vector2.ZERO, false, true)})
	var deflected := false
	for i in ticks(0.35):
		w.step({})
		for ev in w.events:
			if ev.type == "deflect":
				deflected = true
	assert_true(deflected, "Hilal Süpürmesi rakip kayayı kesti")
	assert_eq(w.projectiles.size(), 0, "kaya yok edildi")
	assert_eq(e.hp, e.def.hp - a.def.crescent_damage, "rakibe hilal hasarı vuruldu")


func test_blade_echo_cut_leaves_delayed_burst():
	make_world()
	var a := put(1, 0, &"blade", 300)
	a.set_loadout(&"lunge", &"echo")
	var e := put(3, 1, &"chain", 440)
	w.step({1: press(false, false, Vector2.RIGHT, Vector2.ZERO, false, true)})
	run(0.28)  # ilk geçiş vurdu, echo_line bekliyor
	var hp_after_dash := e.hp
	assert_eq(hp_after_dash, 100 - a.def.echo_damage, "ilk geçiş hasarı")
	assert_true(w.hazards.size() == 1, "gecikmeli yankı çizgisi oluştu")
	run(0.55)  # yankı patlar!
	assert_eq(e.hp, hp_after_dash - a.def.echo_burst_damage, "gecikmeli yankı patlaması vurdu")
	assert_eq(w.hazards.size(), 0)


func test_chain_whirl_moves_freely_and_damages():
	make_world()
	var a := put(1, 0, &"chain", 350)
	var e := put(3, 1, &"chain", 470)
	w.step({1: press(false, false, Vector2.RIGHT, Vector2.ZERO, false, true)})
	run(0.12)
	assert_true(a.whirl_timer > 0.0, "Zincir Girdabı başladı")
	var x0 := a.pos.x
	run(0.35, {1: press(false, false, Vector2.RIGHT, Vector2.RIGHT)})
	assert_true(a.pos.x > x0 + 60.0, "girdap sırasında serbestçe yürüyebildi")
	assert_true(e.hp < 100, "girdap yakındaki rakibe vurdu")


func test_chain_anchor_tethers_and_blocks_dash_escape():
	make_world()
	var a := put(1, 0, &"chain", 250)
	a.set_loadout(&"hook", &"anchor")
	var e := put(3, 1, &"blade", 450)
	w.step({1: press(false, false, Vector2.RIGHT, Vector2.ZERO, false, true)})
	run(0.35)
	assert_true(e.tether_timer > 0.0, "rakip çapaya bağlandı")
	var anchor_pos := e.tether_pos
	# Rakip sağa dash atıp kaçmaya çalışır
	w.step({3: press(false, false, Vector2.RIGHT, Vector2.RIGHT, true)})
	run(0.35, {3: press(false, false, Vector2.RIGHT, Vector2.RIGHT)})
	assert_true(e.center().distance_to(anchor_pos) <= e.tether_radius + 4.0, "çapa yarıçapını aşamadı")


func test_chain_wall_hook_slingshot_jump():
	make_world(true)
	var a := put(1, 0, &"chain", 350)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.24)  # kanca duvara takılıp çekmeye başladı
	assert_eq(a.pull_kind, &"hook_wall", "duvar çekişi aktif")
	var j := InputFrame.new()
	j.jump = true
	w.step({1: j})
	assert_eq(a.pull_timer, 0.0, "zıplama duvar çekişini sapanla kırdı")
	assert_true(a.vel.y < -500.0, "sapan yukarı fırlattı")


func test_earth_own_rock_shatters_own_wall_into_shards():
	make_world()
	put(1, 0, &"earth", 300)
	var e := put(3, 1, &"chain", 620)
	w.step({1: press(false, true, Vector2.RIGHT)})
	run(0.25)
	assert_eq(w.walls.size(), 1, "duvar örüldü")
	w.step({1: press(true, false, Vector2.RIGHT)})
	var shattered := false
	for i in ticks(0.6):
		w.step({})
		for ev in w.events:
			if ev.type == "wall_shatter":
				shattered = true
	assert_true(shattered, "kendi kayası kendi duvarını şarapnele patlattı")
	assert_eq(w.walls.size(), 0, "duvar parçalandı")
	assert_true(e.hp < 100, "şarapnel rakibe vurdu")


func test_earth_fissure_slam_and_ground_waves_launch_enemy():
	make_world()
	var a := put(1, 0, &"earth", 400, FLOOR_Y - 140)
	a.on_floor = false
	var e := put(3, 1, &"chain", 560)
	w.step({1: press(false, false, Vector2.RIGHT, Vector2.ZERO, false, true)})
	run(0.55)
	assert_true(a.on_floor, "havadan yere çakıldı")
	assert_eq(e.hp, 100 - a.def.fissure_damage, "yer yarığı rakibe vurdu")
	assert_true(e.pos.y < FLOOR_Y - 20.0, "yer yarığı rakibi havaya fırlattı")


func test_earth_orbit_damages_nearby_enemy():
	make_world()
	var a := put(1, 0, &"earth", 400)
	a.set_loadout(&"wall", &"orbit")
	var e := put(3, 1, &"blade", 495)
	w.step({1: press(false, false, Vector2.RIGHT, Vector2.ZERO, false, true)})
	run(0.7)
	assert_true(a.orbit_timer > 0.0, "taş çemberi aktif")
	assert_true(e.hp < 100, "dönen taşlar yakındaki rakibe vurdu")


func test_loadout_selection_assigns_two_independent_slots():
	make_world()
	var a := w.add_fighter(1, 0, &"chain", [&"anchor", &"whirl"])
	assert_eq(a.special1_id, &"anchor")
	assert_eq(a.special2_id, &"whirl")
	w.step({1: press(false, true, Vector2.RIGHT)})
	assert_true(a.special_cd > 0.0 and a.special2_cd == 0.0, "Yuva 1 ve Yuva 2 bağımsız beklemede")
