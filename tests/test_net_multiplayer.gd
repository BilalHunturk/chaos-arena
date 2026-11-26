extends CombatTestCase
## Çok oyunculu ağ katmanı testleri: NetCodec, NetRoom ve gerçek localhost WebSocket sunucu-istemci bağlantısı.


func test_codec_input_roundtrip():
	var inp := InputFrame.new()
	inp.move = Vector2(-0.75, 0.5)
	inp.aim = Vector2(0.6, -0.8)
	inp.jump = true
	inp.dash = false
	inp.attack = true
	inp.special = false
	inp.special2 = true
	var bytes := NetCodec.encode({"i": NetCodec.pack_input(42, inp)})
	var dec := NetCodec.decode(bytes)
	var out := NetCodec.unpack_input(dec.i)
	assert_eq(int(dec.i[0]), 42)
	assert_near(out.move.x, -0.75, 0.02)
	assert_near(out.aim.y, -0.8, 0.02)
	assert_true(out.jump and not out.dash and out.attack and not out.special and out.special2)


func test_codec_world_snapshot_roundtrip():
	var m := MapData.load_file("res://maps/arena_04.txt")
	var srv := World.new(m)
	var f1 := srv.add_fighter(1, 0, &"blade", [&"lunge", &"echo"])
	var f2 := srv.add_fighter(2, 1, &"chain", [&"hook", &"whirl"])
	f1.hp = 64
	f1.buff_timer = 5.5
	f2.stealthed = true
	srv.ctf.score = [2, 1]
	srv.barricades[0].hp = 15
	srv.step({})
	var snap := NetCodec.decode(NetCodec.encode(NetCodec.pack_world(srv, [{"type": "dash", "target": 1, "dir": Vector2.RIGHT}], {2: 19})))

	var cli := World.new(m)
	var evs := NetCodec.apply_snapshot(cli, snap)
	assert_eq(cli.fighters.size(), 2)
	assert_eq((cli.fighters[1] as Fighter).hp, 64)
	assert_eq((cli.fighters[1] as Fighter).special2_id, &"echo")
	assert_near((cli.fighters[1] as Fighter).buff_timer, 5.5, 0.05)
	assert_eq(cli.ctf.score, [2, 1])
	assert_eq(cli.barricades[0].hp, 15)
	assert_eq(evs.size(), 1)
	assert_eq(int(snap.acks[2]), 19)


func test_room_code_format_and_team_balancing():
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for i in 20:
		var c := NetRoom.generate_code(rng)
		assert_eq(c.length(), 4)
		for bad in ["I", "O", "0", "1", "L"]:
			assert_true(not c.contains(bad), "karışan karakter yok: %s" % c)

	var room := NetRoom.new("k7pr")
	assert_eq(room.code, "K7PR")
	room.add_player(1, "Ali")
	room.add_player(2, "Veli")
	room.add_player(3, "Ayşe")
	room.add_player(4, "Ece")
	assert_eq(room.host_id, 1)
	assert_eq(room.team_count(0), 2)
	assert_eq(room.team_count(1), 2)
	room.remove_player(1)
	assert_eq(room.host_id, 2, "ev sahibi çıkınca sıradakine devredildi")

	var copy := NetRoom.new()
	copy.apply_dict(room.to_dict())
	assert_eq(copy.code, "K7PR")
	assert_eq(copy.player_count(), 3)
	assert_eq(copy.host_id, 2)


func test_live_websocket_server_client_join_and_sync():
	var port := 17789
	var srv := NetSession.new()
	var cli := NetSession.new()
	srv._ready()
	cli._ready()
	assert_eq(srv.host_room(port, "EvSahibi", 0, "K7PR"), OK, "WebSocket sunucu açıldı")
	assert_eq(cli.join_room("ws://127.0.0.1:%d" % port, "K7PR", "Misafir"), OK, "WebSocket istemci başladı")

	# El sıkışma + odaya katılım + ilk dünya senkronizasyonu (gerçek loopback TCP/WS)
	for i in 80:
		srv.step_network(InputFrame.empty())
		cli.step_network(InputFrame.empty())
		if cli.world != null and cli.room.player_count() == 2 and cli.world.fighters.size() == 2:
			break
		OS.delay_msec(8)

	assert_eq(srv.room.player_count(), 2, "sunucuda 2 oyuncu")
	assert_eq(cli.room.player_count(), 2, "istemci oda listesini aldı")
	assert_true(cli.world != null and cli.world.fighters.size() == 2, "istemci dünyayı kurdu")

	# Ev sahibi maçı başlatır, istemci sağa koşar ve sunucu konumunu günceller
	srv.request_start_match()
	var move_r := InputFrame.new()
	move_r.move = Vector2.RIGHT
	for i in 45:
		srv.step_network(InputFrame.empty())
		cli.step_network(move_r)
		OS.delay_msec(6)

	assert_eq(srv.room.state, NetRoom.STATE_MATCH, "sunucu maçta")
	assert_eq(cli.room.state, NetRoom.STATE_MATCH, "istemci maçta")
	var srv_guest: Fighter = srv.world.fighters.get(cli.local_id)
	assert_true(srv_guest != null, "sunucuda misafir dövüşçü var")

	cli.leave()
	srv.leave()
	cli.free()
	srv.free()
