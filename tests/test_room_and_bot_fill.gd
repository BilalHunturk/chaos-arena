extends CombatTestCase


func test_net_room_roundtrip_metadata_and_codec_countdown_swap_window():
	var r := NetRoom.new("K7PR")
	r.room_name = "Akşam Maçı"
	r.is_private = true
	r.fill_bots = true
	r.bot_names = {101: "Bot Zincirci"}
	var r2 := NetRoom.new()
	r2.apply_dict(r.to_dict())
	assert_eq(r2.room_name, "Akşam Maçı")
	assert_true(r2.is_private and r2.fill_bots)
	assert_eq(r2.bot_names.get(101, ""), "Bot Zincirci")

	# Eski sürüm sözlüklerde (yeni anahtarlar yokken) geriye dönük güvenli varsayılanlar
	var r3 := NetRoom.new()
	r3.apply_dict({"code": "ABCD", "host_id": 1, "state": 0, "map_index": 0, "mode_index": 0, "players": []})
	assert_eq(r3.room_name, "")
	assert_true(not r3.is_private and not r3.fill_bots)
	assert_true(r3.bot_names.is_empty())

	var m := MapData.load_file("res://maps/arena_04.txt")
	var srv := World.new(m)
	var f := srv.add_fighter(1, 0, &"archer")
	f.swap_window = 1.75
	srv.start_countdown(2.5)
	var snap := NetCodec.decode(NetCodec.encode(NetCodec.pack_world(srv, [], {})))
	var cli := World.new(m)
	NetCodec.apply_snapshot(cli, snap)
	assert_near(cli.countdown_timer, 2.5, 0.02)
	assert_near((cli.fighters[1] as Fighter).swap_window, 1.75, 0.05)


func test_fill_bots_mid_match_dropin_evicts_bot_drops_flag_and_backfills_on_disconnect():
	var srv := NetSession.new()
	srv._ready()
	var err := srv.host_room(17810, "Host", 0, "BOT1", "Bot Odası", CtfRules.MODE_CTF, false)
	assert_eq(err, OK)
	srv.request_fill_bots(true)
	srv.request_start_match()
	assert_eq(srv.world.fighters.size(), 6, "3v3 dolu")
	assert_eq(srv.net_bot_ids.size(), 5)
	assert_true(srv.world.countdown_timer > 2.5)
	# Geri sayımı bitir ve Takım 1'deki bir bota bayrak ver
	srv.world.countdown_timer = 0.0
	var red_bot: Fighter = null
	for bid in srv.net_bot_ids:
		var bf: Fighter = srv.world.fighters[bid]
		if bf.team == 1:
			red_bot = bf
			break
	assert_true(red_bot != null)
	red_bot.pos = srv.world.ctf.flags[0].pos
	srv.step_network(InputFrame.empty())
	assert_eq(red_bot.carrying, 0, "bot mavi bayrağı aldı")
	# Yeni insan (peer 42) maç ortasında katılıyor -> Takım 1'e atanmalı, bayraklı bot seçilse bile bayrak düşmeli, toplam 6 kalmalı
	srv._handle_server_packet(42, "join", {"code": "BOT1", "name": "GeçGelen"})
	assert_eq(srv.world.fighters.size(), 6, "4v3 olmadı, hâlâ 6 kişi")
	assert_true(srv.world.fighters.has(42))
	if not srv.world.fighters.has(red_bot.id):
		assert_eq(srv.world.ctf.flags[0].state, FlagState.DROPPED, "çıkarılan botun bayrağı düştü")
	# Gerçek oyuncu kopunca yerine bot doldurulur
	srv._on_peer_disconnected(42)
	assert_eq(srv.world.fighters.size(), 6, "kopan oyuncunun yerine bot geldi")
	assert_eq(srv.net_bot_ids.size(), 5)
	srv.leave()
	srv.free()


func test_dedicated_idle_exit_timer_and_dynamic_port_fallback():
	var s1 := NetSession.new()
	var s2 := NetSession.new()
	s1._ready()
	s2._ready()
	assert_eq(s1.start_dedicated(17820, 0, "ID01", "Test", 0, false, 0.25), OK)
	assert_eq(s2.start_dedicated(17820, 0, "ID02", "Test2", 0, false, 0.25), OK)
	assert_true(s2.active_port != s1.active_port, "dolu portta otomatik sonraki porta geçti")
	var fired := [false]
	s1.idle_timeout_reached.connect(func(): fired[0] = true)
	for i in 20:
		s1.step_network(InputFrame.empty())
	assert_true(fired[0], "boş sunucu idle_exit sonunda sinyal verdi")
	s1.leave()
	s2.leave()
	s1.free()
	s2.free()


func test_evict_bot_prefers_non_carrier_then_drops_flag_when_only_carrier_left():
	var srv := NetSession.new()
	srv._ready()
	assert_eq(srv.host_room(17830, "Host", 0, "FLG1", "Bayrak Testi", CtfRules.MODE_CTF, false), OK)
	srv.request_fill_bots(true)
	srv.request_start_match()
	srv.world.countdown_timer = 0.0
	var red_bots: Array[int] = []
	for bid in srv.net_bot_ids:
		if (srv.world.fighters[bid] as Fighter).team == 1:
			red_bots.append(bid)
	assert_eq(red_bots.size(), 3, "Takım 1'de 3 bot var")
	var carrier_bot: Fighter = srv.world.fighters[red_bots[0]]
	carrier_bot.pos = srv.world.ctf.flags[0].pos
	srv.step_network(InputFrame.empty())
	assert_eq(carrier_bot.carrying, 0, "ilk bot mavi bayrağı aldı")

	# İlk iki insan katılınca bayrak taşımayan botlar çıkmalı; bayrakçı korunmalı
	srv._handle_server_packet(21, "join", {"code": "FLG1", "name": "İnsan1"})
	assert_true(srv.world.fighters.has(carrier_bot.id), "bayrak taşımayan bot tercih edildi (1)")
	# İkinci insan Takım 0'a, üçüncü Takım 1'e, dördüncü Takım 0'a, beşinci Takım 1'e katılır
	srv._handle_server_packet(22, "join", {"code": "FLG1", "name": "İnsan2"})
	srv._handle_server_packet(23, "join", {"code": "FLG1", "name": "İnsan3"})
	assert_true(srv.world.fighters.has(carrier_bot.id), "bayrak taşımayan bot tercih edildi (2)")
	srv._handle_server_packet(24, "join", {"code": "FLG1", "name": "İnsan4"})
	srv._handle_server_packet(25, "join", {"code": "FLG1", "name": "İnsan5"})
	assert_true(not srv.world.fighters.has(carrier_bot.id), "son bot çıkınca bayrakçı çıkarıldı")
	assert_eq(srv.world.ctf.flags[0].state, FlagState.DROPPED, "bayrakçı çıkınca bayrak düştü")
	assert_eq(srv.world.fighters.size(), 6)
	srv.leave()
	srv.free()


func test_fill_bots_host_only_all_names_and_loadout_feedback_loopback():
	var hub := NetLoopback.Hub.new(1, 0, 11)
	var srv := NetSession.new()
	var cli := NetSession.new()
	srv.transport = hub.endpoint()
	cli.transport = hub.endpoint()
	srv._ready()
	cli._ready()
	assert_eq(srv.host_room(0, "EvSahibi", 0, "FB01", "Oda Adı", CtfRules.MODE_CTF, true), OK)
	assert_eq(cli.join_room("loop", "FB01", "Misafir"), OK)
	for i in 15:
		srv.step_network(InputFrame.empty())
		cli.step_network(InputFrame.empty())
		hub.advance()

	# Ev sahibi olmayan istemci fill_bots açamaz (hem istemci hem sunucu koruması)
	cli.request_fill_bots(true)
	srv._handle_server_packet(cli.local_id, "fill_bots", {"v": true})
	for i in 10:
		srv.step_network(InputFrame.empty())
		cli.step_network(InputFrame.empty())
		hub.advance()
	assert_true(not srv.room.fill_bots, "misafir fill_bots değiştiremez")

	# Ev sahibi açınca botlar maçta gelir ve all_fighter_names hem insanları hem botları içerir
	srv.request_fill_bots(true)
	srv.request_start_match()
	for i in 10:
		srv.step_network(InputFrame.empty())
		cli.step_network(InputFrame.empty())
		hub.advance()
	assert_eq(srv.net_bot_ids.size(), 4, "2 insan + 4 bot = 6")
	var names := cli.all_fighter_names()
	assert_eq(names.size(), 6, "istemcide tüm 6 dövüşçünün adı var")
	assert_eq(names.get(1, ""), "EvSahibi")
	assert_eq(names.get(cli.local_id, ""), "Misafir")
	for bid in srv.net_bot_ids:
		assert_true(String(names.get(bid, "")).begins_with("Bot "), "bot adı Türkçe: %s" % names.get(bid, ""))

	# Maç sırasında spawn swap_window açıkken anında, kapandıktan sonra sıraya alınarak loadout feedback döner
	var fb: Array = []
	cli.loadout_feedback.connect(func(applied: bool, queued: bool, cid: StringName):
		fb.append({"applied": applied, "queued": queued, "char_id": cid})
	)
	var lo_arch := CharacterDefs.default_loadout(&"archer")
	cli.request_loadout(&"archer", lo_arch[0], lo_arch[1])
	for i in 10:
		srv.step_network(InputFrame.empty())
		cli.step_network(InputFrame.empty())
		hub.advance()
	assert_eq(fb.size(), 1, "anında değişim geri bildirimi geldi")
	assert_true(fb[0].applied and not fb[0].queued and fb[0].char_id == &"archer")

	# swap_window bittikten sonra istemci tekrar değiştirir -> queued=true
	(srv.world.fighters[cli.local_id] as Fighter).swap_window = 0.0
	var lo_earth := CharacterDefs.default_loadout(&"earth")
	cli.request_loadout(&"earth", lo_earth[0], lo_earth[1])
	for i in 10:
		srv.step_network(InputFrame.empty())
		cli.step_network(InputFrame.empty())
		hub.advance()
	assert_eq(fb.size(), 2, "sıralı değişim geri bildirimi geldi")
	assert_true(not fb[1].applied and fb[1].queued and fb[1].char_id == &"earth")

	cli.leave()
	srv.leave()
	cli.free()
	srv.free()


func test_bot_auto_picks_ferman_on_offer():
	var srv := NetSession.new()
	srv._ready()
	assert_eq(srv.host_room(17835, "Host", 0, "FRM1", "Ferman Odası", CtfRules.MODE_CTF, false), OK)
	srv.request_fill_bots(true)
	srv.request_start_match()
	srv.world.countdown_timer = 0.0
	# Mavi takımdaki ev sahibine kırmızı bayrak verip kendi üssüne koy -> capture -> kırmızı takıma ferman_offer!
	var host_f: Fighter = srv.world.fighters[1]
	var red_flag: FlagState = srv.world.ctf.flags[1]
	red_flag.state = FlagState.CARRIED
	red_flag.carrier_id = host_f.id
	host_f.carrying = 1
	host_f.pos = srv.world.ctf.base_of(0)
	srv.step_network(InputFrame.empty())
	var picked := 0
	for bid in srv.net_bot_ids:
		var bf: Fighter = srv.world.fighters[bid]
		if bf.team == 1 and not bf.fermans.is_empty():
			picked += 1
	assert_eq(picked, 3, "tüm kırmızı botlar ferman_offer olayında ferman seçti")
	srv.leave()
	srv.free()


func test_zero_port_binds_in_port_range_and_mid_match_team_change_rejected():
	var s_host := NetSession.new()
	var s_ded := NetSession.new()
	s_host._ready()
	s_ded._ready()
	assert_eq(s_host.host_room(0, "Host", 0, "ZP01"), OK)
	assert_true(
		s_host.active_port >= NetSession.PORT_MIN and s_host.active_port <= NetSession.PORT_MAX,
		"host_room(0) PORT_MIN..PORT_MAX aralığında bağlandı (%d)" % s_host.active_port
	)
	assert_eq(s_ded.start_dedicated(0, 0, "ZP02"), OK)
	assert_true(
		s_ded.active_port >= NetSession.PORT_MIN and s_ded.active_port <= NetSession.PORT_MAX,
		"start_dedicated(0) PORT_MIN..PORT_MAX aralığında bağlandı (%d)" % s_ded.active_port
	)
	assert_true(s_ded.active_port != s_host.active_port, "iki 0-port sunucu farklı port aldı")

	# Maç sırasında "team" paketi reddedilmeli ve kopuşta dövüşçünün gerçek takımı doldurulmalı
	s_host.request_fill_bots(true)
	s_host.request_start_match()
	s_host._handle_server_packet(42, "join", {"code": "ZP01", "name": "GeçGelen"})
	assert_eq(int(s_host.room.players[42].team), 1)
	assert_eq((s_host.world.fighters[42] as Fighter).team, 1)

	# Maç ortasında takım değiştirme isteği (hem istemci paketi hem host çağrısı) reddedilir
	s_host._handle_server_packet(42, "team", {"team": 0})
	s_host.request_team(1)
	assert_eq(int(s_host.room.players[42].team), 1, "maç ortasında team paketi reddedildi")
	assert_eq(int(s_host.room.players[1].team), 0, "maç ortasında request_team reddedildi")

	# Olası tutarsızlıkta bile kopan oyuncunun dünyadaki gerçek takımı (Takım 1) doldurulur
	s_host.room.players[42].team = 0
	s_host._on_peer_disconnected(42)
	var team_counts := [0, 0]
	for id in s_host.world.fighters:
		team_counts[(s_host.world.fighters[id] as Fighter).team] += 1
	assert_eq(team_counts, [3, 3], "kopuşta dövüşçünün gerçek takımı backfill edildi")

	s_host.leave()
	s_ded.leave()
	s_host.free()
	s_ded.free()
