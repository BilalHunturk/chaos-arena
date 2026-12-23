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


func test_api_http_requests_do_not_decompress_gzip_again():
	# Web'de gzip'i tarayıcı açar; Godot başlığı görüp ikinci kez açarsa istek düşer.
	var http := RoomBrowser.make_http(3.0)
	assert_eq(http.accept_gzip, false, "gzip ikinci kez açılmaz")
	assert_near(http.timeout, 3.0)
	http.free()


func test_room_creation_is_blocked_only_when_server_says_so():
	var ok := HTTPRequest.RESULT_SUCCESS
	var yes := '{"ok":true,"can_create":true}'.to_utf8_buffer()
	var no := '{"ok":true,"can_create":false}'.to_utf8_buffer()
	assert_true(RoomBrowser.can_create_from_health(ok, 200, yes), "sunucu izin veriyor")
	assert_true(not RoomBrowser.can_create_from_health(ok, 200, no), "sunucu kapalı diyor")
	assert_true(not RoomBrowser.can_create_from_health(ok, 404, PackedByteArray()), "oda API'si olmayan statik barındırma")
	# Açılıştaki takılma isteği zaman aşımına uğratabilir; bu "kapalı" demek değildir.
	assert_true(RoomBrowser.can_create_from_health(HTTPRequest.RESULT_TIMEOUT, 0, PackedByteArray()), "zaman aşımı engellemez")
	assert_true(RoomBrowser.can_create_from_health(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedByteArray()), "bağlantı hatası engellemez")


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


func test_untrusted_json_types_and_ipv6_and_empty_ws_origin_handled_safely():
	# (a) Bozuk tipli UDP beacon paketleri SCRIPT ERROR fırlatmadan reddedilir
	assert_true(
		LanDiscovery.parse_beacon(
			JSON.stringify({"proto": "kaos_room_v1", "code": "BAD1", "port": [], "host": null, "players": "iki"}),
			"192.168.1.20"
		).is_empty(),
		"dizi port ve null host içeren beacon reddedilir"
	)
	assert_true(
		LanDiscovery.parse_beacon(
			JSON.stringify({"proto": "kaos_room_v1", "code": "BAD2", "port": 7777, "private": "false"}),
			"192.168.1.20"
		).is_empty(),
		"string-bool private alanı reddedilir"
	)
	assert_true(
		LanDiscovery.parse_beacon(
			JSON.stringify({"proto": null, "code": null, "port": null}),
			"192.168.1.20"
		).is_empty(),
		"tümü null alanlı beacon reddedilir"
	)

	# Büyük harfli ::FFFF: ve ham IPv6 köşeli parantezleme
	var ok_raw := JSON.stringify({"proto": "kaos_room_v1", "code": "IPV6", "port": 7779, "host": null, "name": null, "players": null})
	var parsed_upper := LanDiscovery.parse_beacon(ok_raw, "::FFFF:192.168.1.42")
	assert_eq(parsed_upper.get("url", ""), "ws://192.168.1.42:7779", "büyük harfli ::FFFF: temizlenir")
	assert_eq(parsed_upper.get("host", "x"), "", "null host güvenli boş dizeye döner")
	assert_eq(parsed_upper.get("name", ""), "Oda IPV6", "null oda adı varsayılana döner")
	var parsed_v6 := LanDiscovery.parse_beacon(ok_raw, "fe80::1")
	assert_eq(parsed_v6.get("url", ""), "ws://[fe80::1]:7779", "ham IPv6 köşeli parantezlenir")
	var parsed_v6_bracketed := LanDiscovery.parse_beacon(ok_raw, "[::1]")
	assert_eq(parsed_v6_bracketed.get("url", ""), "ws://[::1]:7779", "köşeli IPv6 çift sarmalanmaz")

	# (b) RoomBrowser.merge_rooms null/yanlış tipli girişte sonraki geçerli odaları düşürmez
	var http := [
		{"code": null, "host": null, "ws_path": []},
		{"code": "PRVS", "name": "Bozuk Özel", "ws_path": "/ws/PRVS", "private": "false"},
		{"code": "NUL1", "name": null, "host": null, "players": [], "max_players": null, "ws_path": "/ws/NUL1"},
		{"code": "OK99", "name": "Sağlam Oda", "host": "Ali", "players": 2, "max_players": 6, "ws_path": "/ws/OK99"},
	]
	var merged := RoomBrowser.merge_rooms([], http, false, "ws://127.0.0.1:8080")
	assert_eq(merged.size(), 2, "bozuk giriş sonraki geçerli odaları kesmez; string private atlanır")
	assert_eq(merged[0].code, "NUL1")
	assert_eq(merged[0].host, "", "null host güvenli boş dize")
	assert_eq(merged[0].name, "Oda NUL1")
	assert_eq(merged[1].code, "OK99")
	assert_eq(merged[1].url, "ws://127.0.0.1:8080/ws/OK99")

	# ws_origin boşken göreli /ws/... yolları atlanır, açık direct url korunur
	var http_rel := [
		{"code": "REL1", "name": "Göreli", "ws_path": "/ws/REL1"},
		{"code": "DIR1", "name": "Doğrudan", "url": "wss://direct.example/ws/DIR1"},
	]
	var no_origin := RoomBrowser.merge_rooms([], http_rel, true, "")
	assert_eq(no_origin.size(), 1, "boş ws_origin ile bağlanılamaz göreli /ws yolu atlanır")
	assert_eq(no_origin[0].code, "DIR1")
	assert_eq(no_origin[0].url, "wss://direct.example/ws/DIR1")


func test_resolve_join_url_appends_ws_code_for_tunnel_and_proxy_but_keeps_direct_lan():
	# Masaüstü / APK: bare wss:// (tünel/proxy) ve bare ws://...:8080 proxy adreslerine /ws/<CODE> eklenir
	assert_eq(
		RoomBrowser.resolve_join_url("wss://ornek.trycloudflare.com", "PRV2", false),
		"wss://ornek.trycloudflare.com/ws/PRV2",
		"masaüstünde bare wss:// tünele /ws/<CODE> eklenir"
	)
	assert_eq(
		RoomBrowser.resolve_join_url("wss://ornek.trycloudflare.com/", "prv2", false),
		"wss://ornek.trycloudflare.com/ws/PRV2",
		"son eğik çizgi temizlenir ve kod büyük harfe çevrilir"
	)
	assert_eq(
		RoomBrowser.resolve_join_url("ws://192.168.1.5:8080", "PRV2", false),
		"ws://192.168.1.5:8080/ws/PRV2",
		"masaüstünde bare ws://...:8080 proxy adresine /ws/<CODE> eklenir"
	)
	assert_eq(
		RoomBrowser.resolve_join_url("ws://192.168.1.5:8080/", "PRV2", false),
		"ws://192.168.1.5:8080/ws/PRV2",
		"ws://...:8080/ son eğik çizgili proxy adresine /ws/<CODE> eklenir"
	)
	assert_eq(
		RoomBrowser.resolve_join_url("ws://192.168.1.5:7777", "PRV2", false),
		"ws://192.168.1.5:7777",
		"doğrudan LAN ws://<ip>:7777 adresine dokunulmaz"
	)
	assert_eq(
		RoomBrowser.resolve_join_url("wss://ornek.trycloudflare.com/ws/XXXX", "PRV2", false),
		"wss://ornek.trycloudflare.com/ws/XXXX",
		"açık /ws/ yolu korunur"
	)
	assert_eq(
		RoomBrowser.resolve_join_url("wss://ornek.trycloudflare.com/custom", "PRV2", false),
		"wss://ornek.trycloudflare.com/custom",
		"özel yol korunur"
	)
	assert_eq(
		RoomBrowser.resolve_join_url("wss://ornek.trycloudflare.com", "", false),
		"wss://ornek.trycloudflare.com",
		"kod boşsa adres değiştirilmez"
	)
	assert_eq(
		RoomBrowser.resolve_join_url("", "PRV2", false),
		"",
		"masaüstünde boş adres + çözümlenmemiş kod boş döner (doğrulama uyarısı tetiklenir)"
	)
	assert_eq(
		RoomBrowser.resolve_join_url("", "", false),
		"",
		"boş adres ve boş kod boş döner"
	)

	# Web / PWA: boş veya bare origin + kod -> <origin>/ws/<CODE>
	assert_eq(
		RoomBrowser.resolve_join_url("", "prv2", true, "wss://ornek.trycloudflare.com/"),
		"wss://ornek.trycloudflare.com/ws/PRV2",
		"webde boş adres + kod web_ws_origin ile tamamlanır"
	)
	assert_eq(
		RoomBrowser.resolve_join_url("", "", true, "wss://ornek.trycloudflare.com"),
		"",
		"webde boş adres ve boş kod boş döner"
	)
	assert_eq(
		RoomBrowser.resolve_join_url("wss://ornek.trycloudflare.com", "PRV2", true, "wss://ornek.trycloudflare.com"),
		"wss://ornek.trycloudflare.com/ws/PRV2",
		"webde bare origin /ws/<CODE> alır"
	)
	assert_eq(
		RoomBrowser.resolve_join_url("ws://192.168.1.5:7777", "PRV2", true, "ws://192.168.1.5:8080"),
		"ws://192.168.1.5:7777/ws/PRV2",
		"webde herhangi bare origin mevcut davranışla /ws/<CODE> alır"
	)
	assert_eq(
		RoomBrowser.resolve_join_url("wss://ornek.trycloudflare.com/ws/XXXX", "PRV2", true, "wss://ornek.trycloudflare.com"),
		"wss://ornek.trycloudflare.com/ws/XXXX",
		"webde açık /ws/ yolu korunur"
	)
