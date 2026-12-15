extends TestCase

const FLOOR_Y := 17 * 32   # 40x20 harita, 17. satırdan itibaren zemin
const LEDGE_Y := 13 * 32   # x < 10 bölgesinde yüksek çıkıntı (ledge haritası)


static func _map(with_ledge := false) -> MapData:
	var rows: Array[String] = []
	for y in 20:
		var row := ""
		for x in 40:
			var solid := y == 0 or y >= 17 or x == 0 or x == 39
			if with_ledge and x < 10 and y >= 13:
				solid = true
			row += "#" if solid else "."
		rows.append(row)
	return MapData.from_text("\n".join(rows))


func _fighter(char_id := &"chain", at := Vector2(200, FLOOR_Y)) -> Fighter:
	var f := Fighter.new(1, 0, char_id)
	f.spawn_at(at)
	f.invuln = 0.0
	return f


func _in(move := Vector2.ZERO, jump := false, dash := false) -> InputFrame:
	var i := InputFrame.new()
	i.move = move
	i.jump = jump
	i.dash = dash
	return i


func _run(f: Fighter, m: MapData, input: InputFrame, seconds: float) -> void:
	for i in ticks(seconds):
		f.step_movement(input, m, [], DT)


func _step(f: Fighter, m: MapData, input: InputFrame) -> void:
	f.step_movement(input, m, [], DT)


func test_runs_to_speed():
	var m := _map()
	var f := _fighter()
	_run(f, m, _in(Vector2(1, 0)), 1.0)
	assert_near(f.vel.x, f.def.run_speed * Tuning.RUN_SPEED_MULT, 1.0)
	assert_true(f.on_floor)


func test_facing_follows_input():
	var m := _map()
	var f := _fighter()
	_step(f, m, _in(Vector2(-1, 0)))
	assert_eq(f.facing, -1)
	_step(f, m, _in())
	assert_eq(f.facing, -1, "girdi yokken yön korunur")


func test_double_jump_then_no_more():
	var m := _map()
	var f := _fighter()
	_step(f, m, _in())  # yere otur
	_step(f, m, _in(Vector2.ZERO, true))
	assert_true(f.vel.y < 0, "ilk zıplama")
	_run(f, m, _in(), 0.15)
	_step(f, m, _in(Vector2.ZERO, true))
	assert_true(f.vel.y < -Tuning.JUMP_VELOCITY * 0.9, "ikinci zıplama hızı yeniler")
	_run(f, m, _in(), 0.15)
	var before := f.vel.y
	_step(f, m, _in(Vector2.ZERO, true))
	assert_true(f.vel.y > before, "üçüncü zıplama yok")


func test_jumps_reset_on_landing():
	var m := _map()
	var f := _fighter()
	_step(f, m, _in())
	_step(f, m, _in(Vector2.ZERO, true))
	_run(f, m, _in(), 2.0)
	assert_true(f.on_floor)
	assert_eq(f.jumps_left, Tuning.MAX_JUMPS)


func test_walk_off_ledge_leaves_one_air_jump():
	var m := _map(true)
	var f := _fighter(&"chain", Vector2(280, LEDGE_Y))
	_step(f, m, _in())
	assert_true(f.on_floor)
	_run(f, m, _in(Vector2(1, 0)), 0.3)
	assert_true(not f.on_floor, "çıkıntıdan düştü")
	assert_eq(f.jumps_left, Tuning.MAX_JUMPS - 1)


func test_coyote_jump_after_walking_off_ledge():
	var m := _map(true)
	var f := _fighter(&"chain", Vector2(280, LEDGE_Y))
	_step(f, m, _in())
	while f.on_floor:
		_step(f, m, _in(Vector2(1, 0)))
	assert_eq(f.jumps_left, Tuning.MAX_JUMPS, "coyote payı: yer zıplaması hâlâ var")
	_run(f, m, _in(Vector2(1, 0)), Tuning.COYOTE_TIME * 0.5)
	_step(f, m, _in(Vector2(1, 0), true))
	assert_true(f.vel.y < 0.0, "coyote zıplaması")
	assert_eq(f.jumps_left, Tuning.MAX_JUMPS - 1, "hava zıplaması duruyor")


func test_coyote_expires():
	var m := _map(true)
	var f := _fighter(&"chain", Vector2(280, LEDGE_Y))
	_step(f, m, _in())
	while f.on_floor:
		_step(f, m, _in(Vector2(1, 0)))
	_run(f, m, _in(Vector2(1, 0)), Tuning.COYOTE_TIME + 0.05)
	assert_eq(f.jumps_left, Tuning.MAX_JUMPS - 1)
	_step(f, m, _in(Vector2(1, 0), true))
	assert_eq(f.jumps_left, 0, "geç basış hava zıplamasını harcar")


func test_dash_direction_8way():
	var m := _map()
	var f := _fighter()
	_step(f, m, _in(Vector2(0.7, -0.8), false, true))
	assert_vec_near(f.dash_dir, Vector2(0.7071, -0.7071), 0.01)
	var g := _fighter()
	g.facing = -1
	_step(g, m, _in(Vector2.ZERO, false, true))
	assert_vec_near(g.dash_dir, Vector2(-1, 0), 0.01)


func test_dash_moves_fast_and_ends():
	var m := _map()
	var f := _fighter()
	var x0 := f.pos.x
	_step(f, m, _in(Vector2(1, 0), false, true))
	_run(f, m, _in(Vector2(1, 0)), Tuning.DASH_TIME)
	assert_near(f.pos.x - x0, Tuning.DASH_SPEED * Tuning.DASH_TIME, 30.0)
	assert_true(f.dash_timer <= 0.0, "dash bitti")
	assert_true(absf(f.vel.x) < Tuning.DASH_SPEED * 0.5, "dash sonrası hız düştü")


func test_air_dash_and_iframes():
	var m := _map()
	var f := _fighter()
	_step(f, m, _in())
	_step(f, m, _in(Vector2.ZERO, true))
	_run(f, m, _in(), 0.1)
	assert_true(not f.on_floor)
	_step(f, m, _in(Vector2(1, 0), false, true))
	assert_true(f.dash_timer > 0.0, "havada dash başladı")
	assert_true(not f.can_be_hit(), "dash anında vurulamaz")
	for i in ticks(Tuning.DASH_IFRAMES) + 1:
		_step(f, m, _in())
	assert_true(f.can_be_hit(), "dokunulmazlık bitti")


func test_dash_charges_and_recharge():
	# Hak sayısı panelden değişebilir: 2 hakla sınanır, sonra eski değere dönülür.
	var old_charges := Tuning.DASH_CHARGES
	Tuning.DASH_CHARGES = 2
	var m := _map()
	var f := _fighter()
	var gap := Tuning.DASH_TIME + 0.05
	_step(f, m, _in())
	_step(f, m, _in(Vector2(1, 0), false, true))
	_run(f, m, _in(), gap)
	_step(f, m, _in(Vector2(1, 0), false, true))
	assert_true(f.dash_timer > 0.0, "ikinci hakla art arda dash")
	_run(f, m, _in(), gap)
	_step(f, m, _in(Vector2(1, 0), false, true))
	assert_true(f.dash_timer <= 0.0, "haklar bitti: üçüncü dash yok")
	# İlk hak ilk dash'ten DASH_COOLDOWN sonra dolar (2·gap geçti).
	_run(f, m, _in(), Tuning.DASH_COOLDOWN - 2.0 * gap - 0.1)
	assert_eq(f.dash_charges, 0, "henüz dolmadı")
	_run(f, m, _in(), 0.15)
	assert_eq(f.dash_charges, 1, "ilk hak doldu")
	_run(f, m, _in(), Tuning.DASH_COOLDOWN)
	assert_eq(f.dash_charges, 2, "haklar sırayla doldu")
	assert_eq(f.dash_cd, 0.0)
	Tuning.DASH_CHARGES = old_charges


func test_dash_ready_while_one_charge_left():
	var m := _map()
	var f := _fighter()
	_step(f, m, _in())
	_step(f, m, _in(Vector2(1, 0), false, true))
	assert_eq(f.dash_charges, Tuning.DASH_CHARGES - 1)
	assert_eq(f.dash_ready, Tuning.DASH_CHARGES > 1, "hak kaldıysa hazır")
	assert_near(f.dash_cd, Tuning.DASH_COOLDOWN, 0.001, "dolum ilk harcanan hakla başlar")


func test_air_dash_refills_on_landing():
	var m := _map()
	var f := _fighter()
	_step(f, m, _in())
	_step(f, m, _in(Vector2.ZERO, true))
	_run(f, m, _in(), 0.1)
	_step(f, m, _in(Vector2(1, 0), false, true))
	_run(f, m, _in(), Tuning.DASH_TIME + 0.8)
	assert_true(f.on_floor, "indi")
	assert_true(f.dash_ready, "inişte dash yenilendi (bekleme dolmadan)")


func test_ground_dash_not_refilled_by_floor():
	var m := _map()
	var f := _fighter()
	_step(f, m, _in())
	_step(f, m, _in(Vector2(1, 0), false, true))
	_run(f, m, _in(), 0.7)
	assert_eq(f.dash_charges, Tuning.DASH_CHARGES - 1, "yerde dash, inişle yenilenmez")


func test_carrier_slower():
	var m := _map()
	var f := _fighter()
	f.carrying = 1
	_run(f, m, _in(Vector2(1, 0)), 1.0)
	assert_near(f.vel.x, f.def.run_speed * Tuning.RUN_SPEED_MULT * Tuning.CARRIER_SPEED_MULT, 1.0)
	_step(f, m, _in(Vector2(1, 0), false, true))
	assert_near(f.dash_cd, Tuning.DASH_COOLDOWN * Tuning.CARRIER_DASH_CD_MULT, 0.05)
	assert_eq(f.dash_charges, Tuning.DASH_CHARGES - 1)


func test_pull_overrides_input():
	var m := _map()
	var f := _fighter()
	f.pull_vel = Vector2(500, 0)
	f.pull_timer = 0.2
	_step(f, m, _in(Vector2(-1, 0)))
	assert_near(f.vel.x, 500, 0.01)


func test_blade_is_fastest():
	var c := CharacterDefs.get_def(&"chain")
	var e := CharacterDefs.get_def(&"earth")
	var b := CharacterDefs.get_def(&"blade")
	assert_true(b.run_speed > c.run_speed and b.run_speed > e.run_speed)
	assert_eq(e.hp, CharacterDefs.DEFS[&"earth"].hp)


func test_carrier_gets_no_landing_refill():
	# Bayrak taşıyıcı: hava dash'inden sonra yere inince yenilenme yok, tam bekleme geçmeli.
	var m := _map()
	var f := _fighter()
	f.carrying = 1
	_step(f, m, _in(Vector2.ZERO, true))
	_run(f, m, _in(), 0.3)  # zıplamanın tepesine yakın
	_step(f, m, _in(Vector2(1, 0), false, true))
	assert_true(not f.on_floor, "havada dash")
	var elapsed := 0.0
	while not f.on_floor and elapsed < 2.0:
		_step(f, m, _in())
		elapsed += DT
	assert_true(f.on_floor, "indi")
	assert_true(f.since_dash >= Tuning.DASH_LAND_REFILL_MIN, "iniş yenilenme eşiğinden sonra")
	_step(f, m, _in())
	assert_eq(f.dash_charges, Tuning.DASH_CHARGES - 1, "taşıyıcıda iniş yenilemesi yok")
	var full := Tuning.DASH_COOLDOWN * Tuning.CARRIER_DASH_CD_MULT
	_run(f, m, _in(), full - f.since_dash - 0.1)
	assert_eq(f.dash_charges, Tuning.DASH_CHARGES - 1, "tam bekleme dolmadan dolmadı")
	_run(f, m, _in(), 0.2)
	assert_eq(f.dash_charges, Tuning.DASH_CHARGES, "tam bekleme sonunda doldu")


func test_jump_pressed_during_dash_fires_after_dash():
	var m := _map()
	var f := _fighter()
	_step(f, m, _in(Vector2.ZERO, false, true))
	_step(f, m, _in(Vector2.ZERO, true))
	var jumped := false
	for i in ticks(Tuning.DASH_TIME + 0.2):
		_step(f, m, _in())
		if f.vel.y < 0.0:
			jumped = true
	assert_true(jumped, "dash sırasındaki zıplama tamponlandı")
	assert_eq(f.jumps_left, Tuning.MAX_JUMPS - 1)


func test_jump_buffer_expires_during_long_pull():
	var m := _map()
	var f := _fighter()
	f.pull_vel = Vector2(1100, 0)
	f.pull_timer = 0.4
	_step(f, m, _in())
	_step(f, m, _in(Vector2.ZERO, true))
	for i in ticks(0.8):
		_step(f, m, _in())
		assert_true(f.vel.y >= 0.0, "süresi dolan tampon zıplatmaz")
	assert_eq(f.jumps_left, Tuning.MAX_JUMPS)
