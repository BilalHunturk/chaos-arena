extends CombatTestCase


func test_swap_window_allows_within_3s_and_queues_after_expiry():
	make_world()
	var f := put(1, 0, &"blade", 300)
	assert_near(f.swap_window, 3.0, 0.01)
	var r1 := w.request_fighter_loadout(1, &"archer", &"volley", &"vault", false)
	assert_true(r1.applied and not r1.queued)
	assert_eq(f.char_id, &"archer")
	assert_near(f.pos.x, 300.0, 1.0)
	run(3.1)
	assert_near(f.swap_window, 0.0, 0.01)
	var r2 := w.request_fighter_loadout(1, &"earth", &"wall", &"orbit", false)
	assert_true(not r2.applied and r2.queued)
	assert_eq(f.char_id, &"archer")
	assert_eq(f.pending_char_id, &"earth")
	# Ölüm sonrası yeniden doğuşta bekleyen karakter uygulanır ve fermanlar korunur
	f.add_ferman(&"iron_body")
	w.apply_damage(f, 999, null, Vector2.RIGHT, &"combo")
	assert_true(not f.alive)
	run(Tuning.RESPAWN_TIME + 0.1)
	assert_true(f.alive)
	assert_eq(f.char_id, &"earth")
	assert_eq(f.special2_id, &"orbit")
	assert_true(f.has_ferman(&"iron_body"))
	assert_eq(f.pending_char_id, &"")
	assert_near(f.swap_window, 3.0, 0.15)


func test_swap_window_locks_on_attack_damage_or_flag_and_halftime_applies_pending():
	var m := MapData.load_file("res://maps/arena_04.txt")
	w = World.new(m, CtfRules.MODE_CTF)
	var f1 := w.add_fighter(1, 0, &"blade")
	var f2 := w.add_fighter(2, 1, &"chain")
	# 1) Saldırı anında kilit
	w.step({1: press(true, false, Vector2.RIGHT)})
	assert_near(f1.swap_window, 0.0, 0.001, "saldırı swap_window'u kilitler")
	# 2) Hasar alma anında kilit
	f2.invuln = 0.0
	w.apply_damage(f2, 10, f1, Vector2.RIGHT, &"combo")
	assert_near(f2.swap_window, 0.0, 0.001, "hasar alma swap_window'u kilitler")
	# 3) Bayrak alma anında kilit
	f1.spawn_at(w.ctf.flags[1].pos)
	assert_near(f1.swap_window, 3.0, 0.01)
	w.step({})
	assert_eq(f1.carrying, 1)
	assert_near(f1.swap_window, 0.0, 0.001, "bayrak alma swap_window'u kilitler")
	# 4) Devre arası bekleyen seçimi uygular ve 3 sn pencereyi açar
	w.request_fighter_loadout(1, &"archer", &"volley", &"caltrop", false)
	assert_eq(f1.pending_char_id, &"archer")
	w.ctf.trigger_halftime(w)
	assert_eq(f1.char_id, &"archer")
	assert_near(f1.swap_window, 3.0, 0.01)


func test_match_countdown_freezes_world_preserves_swap_window_and_emits_match_start():
	make_world()
	var f := put(1, 0, &"blade", 300)
	w.start_countdown(1.0)
	var start_pos := f.pos
	var start_time := w.ctf.time_left
	var move_inp := InputFrame.new()
	move_inp.move = Vector2.RIGHT
	for i in 30:
		w.step({1: move_inp})
	assert_near(f.pos.x, start_pos.x, 0.01, "geri sayımda hareket kilitli")
	assert_near(w.ctf.time_left, start_time, 0.001, "geri sayımda maç saati akmaz")
	assert_near(f.swap_window, 3.0, 0.01, "geri sayımda swap_window azalmaz")
	var started := false
	for i in 40:
		w.step({})
		for ev in w.events:
			if ev.type == "match_start":
				started = true
	assert_true(started, "geri sayım bitince match_start olayı")
	assert_near(w.countdown_timer, 0.0, 0.001)


func test_allow_anytime_invalid_requests_and_center_flag_lock():
	make_world()
	var f := put(1, 0, &"blade", 300)
	f.add_ferman(&"iron_body")
	run(3.1)
	assert_near(f.swap_window, 0.0, 0.01)
	# Geçersiz kimlik veya karakter reddedilir
	var bad_id := w.request_fighter_loadout(999, &"chain", &"hook", &"whirl", false)
	assert_true(not bad_id.applied and not bad_id.queued)
	var bad_char := w.request_fighter_loadout(1, &"unknown", &"hook", &"whirl", true)
	assert_true(not bad_char.applied and not bad_char.queued)
	assert_eq(f.char_id, &"blade")
	# Önce sıraya al, sonra allow_anytime ile anında uygula (bekleyen temizlenir, ferman ve konum korunur)
	w.request_fighter_loadout(1, &"earth", &"wall", &"orbit", false)
	assert_eq(f.pending_char_id, &"earth")
	f.special_cd = 4.0
	var r_any := w.request_fighter_loadout(1, &"chain", &"hook", &"anchor", true)
	assert_true(r_any.applied and not r_any.queued)
	assert_eq(f.char_id, &"chain")
	assert_eq(f.special2_id, &"anchor")
	assert_eq(f.pending_char_id, &"")
	assert_near(f.special_cd, 0.0, 0.001)
	assert_eq(f.hp, f.max_hp())
	assert_true(f.has_ferman(&"iron_body"))
	assert_near(f.pos.x, 300.0, 1.0)
	# Sancak Topu (MODE_CENTER_FLAG) Altın Sancak alımı da swap_window'u kilitler
	var m := MapData.load_file("res://maps/arena_04.txt")
	w = World.new(m, CtfRules.MODE_CENTER_FLAG)
	var cf := w.add_fighter(1, 0, &"blade")
	cf.spawn_at(w.ctf.flags[0].pos)
	assert_near(cf.swap_window, 3.0, 0.01)
	w.step({})
	assert_eq(cf.carrying, CtfRules.NEUTRAL_FLAG)
	assert_near(cf.swap_window, 0.0, 0.001, "Altın Sancak alımı swap_window'u kilitler")
	# Varsayılan start_countdown() süresi MATCH_COUNTDOWN (3.0) olur
	w.start_countdown()
	assert_near(w.countdown_timer, Tuning.MATCH_COUNTDOWN, 0.001)

