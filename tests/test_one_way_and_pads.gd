extends CombatTestCase

# 20x13. Zemin satır 11 (üst kenar y=352), satır 12 alt kenar.
# Satır 8'de x=5..10 tek yönlü platform (üst kenar y=256). Zeminde x=14,15 ped.
const MAP := """
####################
#..................#
#..................#
#..................#
#..................#
#..................#
#..................#
#..................#
#....------........#
#..................#
#..................#
##############^^####
####################
"""
const SIZE := Vector2(24, 40)
const PLATFORM_TOP := 8 * 32
const FLOOR_TOP := 11 * 32
const PX := 7 * 32 + 16  # platformun üstündeki x


func _map() -> MapData:
	return MapData.from_text(MAP)


func _fighter(at: Vector2, char_id := &"chain") -> Fighter:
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


func _settle(m: MapData, f: Fighter) -> void:
	for i in ticks(0.5):
		f.step_movement(_in(), m, [], DT)


func test_one_way_pass_from_below():
	var m := _map()
	var pos := Vector2(PX, FLOOR_TOP)
	var vel := Vector2(0, -sqrt(Tuning.GRAVITY * 210.0))  # tepe ≈105 px: platformu geçer, tavana değmez
	var passed := false
	for i in ticks(1.0):
		vel.y = minf(vel.y + Tuning.GRAVITY * DT, Tuning.MAX_FALL)
		var r := GridPhysics.move_box(m, pos, SIZE, vel, DT)
		assert_true(not r.hit_ceiling, "tavan sayılmadı")
		pos = r.pos
		vel = r.vel
		if pos.y - SIZE.y < PLATFORM_TOP - 40:
			passed = true
	assert_true(passed, "alttan geçildi")
	# yandan yürürken tek yönlü karo duvar değil
	var side := GridPhysics.move_box(m, Vector2(3 * 32, PLATFORM_TOP + 30), SIZE, Vector2(600, 0), 0.2)
	assert_true(not side.hit_wall)


func test_one_way_land_from_above():
	var m := _map()
	var pos := Vector2(PX, 100)
	var vel := Vector2.ZERO
	var r: MoveResult
	for i in ticks(1.5):
		vel.y = minf(vel.y + Tuning.GRAVITY * DT, Tuning.MAX_FALL)
		r = GridPhysics.move_box(m, pos, SIZE, vel, DT)
		pos = r.pos
		vel = r.vel
	assert_true(r.on_floor)
	assert_near(pos.y, PLATFORM_TOP, 0.5)


func test_drop_through_with_down_jump():
	var m := _map()
	var f := _fighter(Vector2(PX, PLATFORM_TOP))
	_settle(m, f)
	assert_true(f.on_floor)
	assert_near(f.pos.y, PLATFORM_TOP, 0.5)
	f.step_movement(_in(Vector2(0, 1), true), m, [], DT)
	assert_near(f.drop_timer, Tuning.DROP_THROUGH_TIME, 0.001)
	assert_true(f.vel.y >= 0.0, "zıplama yok")
	assert_eq(f.jumps_left, Tuning.MAX_JUMPS - 1, "yürüyerek düşmeyle aynı: yalnızca hava zıplaması kalır")
	for i in ticks(1.0):
		f.step_movement(_in(), m, [], DT)
	assert_near(f.pos.y, FLOOR_TOP, 0.5)
	assert_near(f.drop_timer, 0.0)


func test_plain_jump_on_one_way_still_jumps():
	var m := _map()
	var f := _fighter(Vector2(PX, PLATFORM_TOP))
	_settle(m, f)
	f.step_movement(_in(Vector2.ZERO, true), m, [], DT)
	assert_true(f.vel.y < 0.0)
	assert_near(f.drop_timer, 0.0)


func test_down_dash_lands_on_one_way():
	var m := _map()
	var f := _fighter(Vector2(PX, 150))
	f.step_movement(_in(Vector2(0, 1), false, true), m, [], DT)
	for i in ticks(0.6):
		f.step_movement(_in(), m, [], DT)
	assert_near(f.pos.y, PLATFORM_TOP, 0.5, "dash platformun üstünde bitti")
	assert_true(f.on_floor)


func test_pull_does_not_pass_one_way_downward():
	var m := _map()
	var f := _fighter(Vector2(PX, 150))
	f.pull_vel = Vector2(0, 900)
	f.pull_timer = 0.4
	for i in ticks(0.8):
		f.step_movement(_in(), m, [], DT)
	assert_near(f.pos.y, PLATFORM_TOP, 0.5)
	assert_true(f.on_floor)


func test_rock_passes_one_way():
	# Düz zemin + x=15..17 arası, mermi yüksekliğinde tek yönlü karolar.
	var rows: Array[String] = []
	for y in 14:
		var row := ""
		for x in 40:
			var c := "."
			if y == 0 or y == 13 or x == 0 or x == 39:
				c = "#"
			elif y == 12 and x >= 15 and x <= 17:
				c = "-"
			row += c
		rows.append(row)
	w = World.new(MapData.from_text("\n".join(rows)))
	put(1, 0, &"earth", 300)
	var e := put(3, 1, &"chain", 700)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(1.0)
	assert_eq(e.hp, 100 - CharacterDefs.get_def(&"earth").rock_damage, "mermi tek yönlü karodan geçti")
	var no_walls: Array[Rect2] = []
	assert_true(not Combat._line_blocked(w, Vector2(300, 400), Vector2(700, 400), no_walls), "görüş hattı açık")
	# ped katı: mermiyi durdurur
	rows[12] = rows[12].replace("-", "^")
	w = World.new(MapData.from_text("\n".join(rows)))
	put(1, 0, &"earth", 300)
	e = put(3, 1, &"chain", 700)
	w.step({1: press(true, false, Vector2.RIGHT)})
	run(1.0)
	assert_eq(e.hp, 100, "ped mermiyi durdurur")
	assert_true(Combat._line_blocked(w, Vector2(300, 400), Vector2(700, 400), no_walls))


func test_pad_launches_and_resets_jumps():
	var m := _map()
	var f := _fighter(Vector2(15 * 32, 300))
	f.jumps_left = 0
	var launched := false
	for i in ticks(1.5):
		f.step_movement(_in(), m, [], DT)
		if f.vel.y < -100.0:
			launched = true
			assert_near(f.vel.y, -Tuning.PAD_VELOCITY, 0.01)
			assert_eq(f.jumps_left, Tuning.MAX_JUMPS)
			break
	assert_true(launched, "pede inince fırladı")


func test_tile_kinds():
	var m := _map()
	assert_eq(m.tile_at(5, 8), MapData.ONE_WAY)
	assert_eq(m.tile_at(14, 11), MapData.PAD)
	assert_eq(m.tile_at(0, 0), MapData.SOLID)
	assert_eq(m.tile_at(3, 3), MapData.EMPTY)
	assert_true(m.is_one_way(5, 8) and not m.is_solid(5, 8))
	assert_true(m.is_solid(14, 11), "ped katı karo")
	assert_true(not m.is_one_way(14, 11))
