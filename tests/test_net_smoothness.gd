extends TestCase
## Ağ akıcılığı: gerçek NetSession sunucu + istemci, bellek içi gecikmeli hat (NetLoopback) üzerinde.
## Ölçülen: yerel tahminin sunucuyla uzlaşırken geri çekilmesi (düzeltme, px) ve uzaktaki oyuncunun ekranda donup
## sıçraması. LAN Wi-Fi koşulu: tek yön 1 tick ± 1 (0–33 ms).

const TICKS := 900


func _run(one_way: int, jitter: int) -> Dictionary:
	var hub := NetLoopback.Hub.new(one_way, jitter, 7)
	var srv := NetSession.new()
	var cli := NetSession.new()
	srv.transport = hub.endpoint()
	cli.transport = hub.endpoint()
	srv._ready()
	cli._ready()
	srv.host_room(0, "EvSahibi", 0, "TEST")
	cli.join_room("loop", "TEST", "Misafir")
	for i in 20:
		_tick(hub, srv, cli, InputFrame.empty(), InputFrame.empty())
	var lo := CharacterDefs.default_loadout(&"blade")
	cli.request_loadout(&"blade", lo[0], lo[1])
	for i in 10:
		_tick(hub, srv, cli, InputFrame.empty(), InputFrame.empty())
	srv.request_start_match()
	for i in 10:
		_tick(hub, srv, cli, InputFrame.empty(), InputFrame.empty())
	cli.debug_corrections.clear()

	var frozen := 0
	var moving := 0
	var host_prev: Vector2 = srv.world.fighters[1].pos
	var steady := 0  ## ev sahibinin kesintisiz hareket ettiği ardışık tick (dönüş/iniş anları sayılmaz)
	var shown_prev := _shown(cli, 1)
	for t in TICKS:
		var h := InputFrame.new()
		h.move = Vector2(1.0 if (t / 70) % 2 == 0 else -1.0, 0.0)
		h.jump = t % 53 == 0
		var c := InputFrame.new()
		c.move = Vector2(1.0 if (t / 90) % 2 == 0 else -1.0, 0.0)
		c.aim = Vector2(c.move.x, 0.0)
		c.jump = t % 47 == 0
		c.dash = t % 113 == 0
		c.attack = t % 37 == 0
		_tick(hub, srv, cli, h, c)
		var host_now: Vector2 = srv.world.fighters[1].pos
		var shown := _shown(cli, 1)
		steady = steady + 1 if host_now.distance_to(host_prev) > 0.5 else 0
		if t > 30 and steady > 12:  # çizim ~1–8 tick geriden: o an da hareket ediyor olmalı
			moving += 1
			if shown.distance_to(shown_prev) < 0.01:
				frozen += 1
		host_prev = host_now
		shown_prev = shown
	var corr: Array = cli.debug_corrections.duplicate()
	corr.sort()
	var res := {
		"frozen": float(frozen) / maxi(moving, 1),
		"corr_max": corr[-1] if not corr.is_empty() else 0.0,
		"corr_p95": corr[int(corr.size() * 0.95)] if not corr.is_empty() else 0.0,
		"n": corr.size(),
	}
	cli.leave()
	srv.leave()
	cli.free()
	srv.free()
	return res


func _tick(hub: NetLoopback.Hub, srv: NetSession, cli: NetSession, h: InputFrame, c: InputFrame) -> void:
	srv.step_network(h)
	cli.step_network(c)
	if cli.render_interp != null and cli.world != null:
		cli.render_interp.capture(cli.world)
	hub.advance()


func _shown(cli: NetSession, id: int) -> Vector2:
	if cli.render_interp != null and cli.world != null and cli.world.fighters.has(id):
		return cli.render_interp.pos_of("f%d" % id, 0.0)
	return Vector2.ZERO


func test_lan_wifi_remote_player_moves_every_frame():
	var r := _run(1, 1)
	print("  LAN Wi-Fi: uzak donuk kare %.1f%%, düzeltme %%95 %.1f px, en çok %.1f px (%d snapshot)" % [
		r.frozen * 100.0, r.corr_p95, r.corr_max, r.n])
	assert_true(r.n > 300, "snapshot'lar uygulandı")
	assert_true(r.frozen < 0.03, "uzak oyuncu ekranda donmuyor (%.1f%%)" % (r.frozen * 100.0))


func test_lan_wifi_local_prediction_matches_server():
	var r := _run(1, 1)
	assert_true(r.corr_p95 < 2.0, "düzeltmelerin %%95'i 2 px altında (%.1f)" % r.corr_p95)
	assert_true(r.corr_max < 24.0, "en büyük düzeltme 24 px altında (%.1f)" % r.corr_max)


func test_internet_latency_still_smooth():
	var r := _run(5, 2)
	print("  İnternet (83±33 ms): uzak donuk kare %.1f%%, düzeltme %%95 %.1f px, en çok %.1f px" % [
		r.frozen * 100.0, r.corr_p95, r.corr_max])
	assert_true(r.frozen < 0.05, "yüksek gecikmede de uzak oyuncu akıcı (%.1f%%)" % (r.frozen * 100.0))
	assert_true(r.corr_p95 < 4.0, "düzeltmelerin %%95'i 4 px altında (%.1f)" % r.corr_p95)
