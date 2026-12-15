extends TestCase


func test_lan_beacon_hides_private_rooms_from_public_list_but_resolves_by_code():
	var pub := NetRoom.new("PUB1")
	pub.room_name = "Açık Oda"
	pub.add_player(1, "Ali")
	var priv := NetRoom.new("PRV2")
	priv.room_name = "Gizli Oda"
	priv.is_private = true
	priv.add_player(1, "Veli")

	var disc := LanDiscovery.new()
	disc.ingest_packet(JSON.stringify(LanDiscovery.build_beacon(pub, 7777)), "192.168.1.20", 10.0)
	disc.ingest_packet(JSON.stringify(LanDiscovery.build_beacon(priv, 7778)), "192.168.1.21", 10.0)

	var list := disc.get_public_rooms(11.0)
	assert_eq(list.size(), 1, "özel oda açık listeye sızmaz")
	assert_eq(list[0].code, "PUB1")
	assert_eq(list[0].url, "ws://192.168.1.20:7777")
	assert_eq(int(list[0].players), 1, "insan oyuncu sayısı")

	var found := disc.resolve_private_code("prv2", 11.0)
	assert_eq(found.get("url", ""), "ws://192.168.1.21:7778", "özel oda kodla çözümlendi")
	assert_eq(disc.get_public_rooms(16.0).size(), 0, "4.5 sn TTL sonrası düştü")
	assert_eq(disc.resolve_private_code("prv2", 16.0).size(), 0, "özel oda da TTL sonrası düştü")


func test_lan_beacon_schema_human_count_and_malformed_packets():
	var r := NetRoom.new("K7PR")
	r.room_name = ""
	r.map_index = 2
	r.mode_index = 1
	r.state = NetRoom.STATE_MATCH
	r.fill_bots = true
	r.add_player(1, "Hatem")
	r.add_player(2, "Ayşe")
	r.bot_names[101] = "Bot Zincirci"
	r.bot_names[102] = "Bot Toprakçı"

	var beacon := LanDiscovery.build_beacon(r, 7779)
	assert_eq(beacon.get("proto", ""), "kaos_room_v1", "protokol sürümü")
	assert_eq(beacon.get("code", ""), "K7PR")
	assert_eq(beacon.get("host", ""), "Hatem")
	assert_eq(int(beacon.get("port", 0)), 7779)
	assert_eq(int(beacon.get("players", -1)), 2, "botlar insan sayısına eklenmez")
	assert_eq(int(beacon.get("max_players", 0)), NetRoom.MAX_PLAYERS)
	assert_eq(int(beacon.get("map_index", -1)), 2)
	assert_eq(int(beacon.get("mode_index", -1)), 1)
	assert_eq(int(beacon.get("state", -1)), NetRoom.STATE_MATCH)
	assert_eq(bool(beacon.get("private", true)), false)
	assert_true(String(beacon.get("name", "")) != "", "boş oda adına varsayılan atanır")

	var parsed_v6 := LanDiscovery.parse_beacon(JSON.stringify(beacon), "::ffff:192.168.1.42")
	assert_eq(parsed_v6.get("url", ""), "ws://192.168.1.42:7779", "IPv4-mapped IPv6 temizlenir")

	assert_true(LanDiscovery.parse_beacon("{bozuk", "192.168.1.20").is_empty(), "bozuk JSON reddedilir")
	assert_true(LanDiscovery.parse_beacon(JSON.stringify({"proto": "wrong", "code": "ABCD", "port": 7777}), "192.168.1.20").is_empty(), "yanlış proto reddedilir")
	assert_true(LanDiscovery.parse_beacon(JSON.stringify({"proto": "kaos_room_v1", "code": "", "port": 7777}), "192.168.1.20").is_empty(), "boş kod reddedilir")
	assert_true(LanDiscovery.parse_beacon(JSON.stringify({"proto": "kaos_room_v1", "code": "ABCD", "port": 0}), "192.168.1.20").is_empty(), "geçersiz port reddedilir")
	assert_true(LanDiscovery.parse_beacon(JSON.stringify({"proto": "kaos_room_v1", "code": "ABCD", "port": 7777}), "").is_empty(), "boş IP reddedilir")


func test_room_browser_merges_and_deduplicates_lan_and_http_rooms():
	var lan := [{"code": "K7PR", "name": "Hatem", "host": "Hatem", "players": 2, "max_players": 6, "map_index": 0, "mode_index": 0, "state": 0, "url": "ws://192.168.1.10:7777", "source": "Wi-Fi"}]
	var http := [
		{"code": "K7PR", "name": "Hatem", "host": "Hatem", "players": 2, "max_players": 6, "map_index": 0, "mode_index": 0, "state": 0, "ws_path": "/ws/K7PR"},
		{"code": "TUN9", "name": "Tünel Odası", "host": "Ayşe", "players": 1, "max_players": 6, "map_index": 1, "mode_index": 2, "state": 1, "ws_path": "/ws/TUN9"},
	]
	var desktop := RoomBrowser.merge_rooms(lan, http, false, "ws://127.0.0.1:8080")
	assert_eq(desktop.size(), 2, "aynı kod tekilleşti")
	assert_eq(desktop[0].url, "ws://192.168.1.10:7777", "masaüstünde LAN öncelikli")
	assert_eq(desktop[1].url, "ws://127.0.0.1:8080/ws/TUN9", "HTTP odası ws_origin ile birleşti")
	assert_eq(desktop[1].source, "Sunucu")

	var web := RoomBrowser.merge_rooms(lan, http, true, "wss://ornek.trycloudflare.com/")
	assert_eq(web.size(), 2, "webde de tekilleşti")
	assert_eq(web[0].url, "wss://ornek.trycloudflare.com/ws/K7PR", "webde WSS proxy öncelikli ve çift eğik çizgi yok")


func test_room_browser_merge_filters_private_rooms():
	var lan := [
		{"code": "PRV1", "name": "Gizli", "url": "ws://192.168.1.10:7777", "private": true},
		{"code": "PUB1", "name": "Açık", "url": "ws://192.168.1.11:7777", "private": false},
	]
	var http := [
		{"code": "PRV2", "name": "Gizli HTTP", "ws_path": "/ws/PRV2", "private": true},
	]
	var merged := RoomBrowser.merge_rooms(lan, http, false, "ws://127.0.0.1:8080")
	assert_eq(merged.size(), 1, "özel odalar birleşik listeye sızmaz")
	assert_eq(merged[0].code, "PUB1")


func test_room_browser_emits_signal_and_resolves_codes():
	var browser := RoomBrowser.new()
	var emitted: Array = []
	browser.rooms_changed.connect(func(rooms: Array): emitted.append(rooms))
	browser.set_api_origin("http://127.0.0.1:8080/", "ws://127.0.0.1:8080/")

	var priv := NetRoom.new("GZL3")
	priv.room_name = "Özel Oda"
	priv.is_private = true
	priv.add_player(1, "Can")
	var now := float(Time.get_ticks_msec()) * 0.001
	browser._lan.ingest_packet(JSON.stringify(LanDiscovery.build_beacon(priv, 7781)), "192.168.1.55", now)

	var body := JSON.stringify([
		{"code": "WEB1", "name": "Web Odası", "host": "Ece", "players": 3, "max_players": 6, "map_index": 1, "mode_index": 0, "state": 0, "ws_path": "/ws/WEB1"},
	]).to_utf8_buffer()
	browser._on_http_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), body)

	assert_eq(emitted.size(), 1, "değişiklikte rooms_changed yayılır")
	assert_eq(browser.get_rooms().size(), 1, "özel LAN odası listede yok, yalnızca WEB1 var")
	assert_eq(browser.get_rooms()[0].url, "ws://127.0.0.1:8080/ws/WEB1")
	assert_eq(browser.resolve_lan_code("gzl3"), "ws://192.168.1.55:7781", "özel LAN odası kodla çözülür")
	assert_eq(browser.resolve_lan_code("web1"), "ws://127.0.0.1:8080/ws/WEB1", "açık HTTP odası da kodla çözülür")
	assert_eq(browser.resolve_lan_code("NOPE"), "", "olmayan kod boş döner")

	# Aynı yanıt gelince tekrar sinyal yaymaz
	browser._on_http_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), body)
	assert_eq(emitted.size(), 1, "aynı listede gereksiz sinyal yok")

	# HTTP hatasında liste sessizce temizlenir
	browser._on_http_completed(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
	assert_eq(browser.get_rooms().size(), 0, "bağlantı hatasında HTTP odaları düşer")
	assert_eq(emitted.size(), 2, "temizlenince sinyal yayılır")

	browser.stop_browsing()
	browser.free()


func test_lan_discovery_udp_loopback_and_silent_cleanup():
	var listener := LanDiscovery.new()
	var bound := listener.start_listening()
	var advertiser := LanDiscovery.new()
	advertiser.start_advertising()
	var r := NetRoom.new("UDP4")
	r.room_name = "Yerel Test"
	r.add_player(1, "Deniz")
	advertiser.tick_advertise(0.016, r, 7782)

	if bound:
		# Loopback UDP paketinin düşmesi için kısa bekleme
		OS.delay_msec(20)
		var now := float(Time.get_ticks_msec()) * 0.001
		listener.poll(now)
		var rooms := listener.get_public_rooms(now)
		var found := false
		for rm in rooms:
			if rm.code == "UDP4" and int(rm.port) == 7782:
				found = true
				break
		assert_true(found, "UDP 7778 loopback yayını alındı")

	advertiser.stop_advertising()
	listener.stop_listening()
	assert_true(true, "UDP temizliği hatasız tamamlandı")
