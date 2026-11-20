extends TestCase

# 20x12. x=10 sütununda 5-7. satırlarda ince duvar; 9. satırda x=12..15 ince platform.
const MAP := """
####################
#..................#
#..................#
#..................#
#..................#
#.........#........#
#.........#........#
#.........#........#
#..................#
#...........####...#
#..................#
####################
"""
const SIZE := Vector2(24, 40)  # geometri testi: sabit örnek kutu


func _fall(m: MapData, pos: Vector2, seconds: float, dt: float) -> MoveResult:
	var vel := Vector2.ZERO
	var r: MoveResult
	for i in roundi(seconds / dt):
		vel.y = minf(vel.y + Tuning.GRAVITY * dt, Tuning.MAX_FALL)
		r = GridPhysics.move_box(m, pos, SIZE, vel, dt)
		pos = r.pos
		vel = r.vel
	return r


func _slide(m: MapData, pos: Vector2, vel: Vector2, seconds: float, dt: float, blockers: Array[Rect2] = []) -> MoveResult:
	var r: MoveResult
	for i in roundi(seconds / dt):
		r = GridPhysics.move_box(m, pos, SIZE, vel, dt, blockers)
		pos = r.pos
	return r


func test_falls_and_lands():
	var m := MapData.from_text(MAP)
	var r := _fall(m, Vector2(112, 100), 2.0, DT)
	assert_true(r.on_floor)
	assert_near(r.pos.y, 11 * 32, 0.5)
	assert_near(r.vel.y, 0.0)


func test_starting_overlap_does_not_teleport():
	# Kutunun üstü tavana gömülü başlıyor: geri ışınlanmamalı, normal düşmeli.
	var m := MapData.from_text(MAP)
	var r := _fall(m, Vector2(112, 64), 2.0, DT)
	assert_true(r.on_floor)
	assert_near(r.pos.y, 11 * 32, 0.5)


func test_stops_at_wall():
	var m := MapData.from_text(MAP)
	var r := _slide(m, Vector2(160, 256), Vector2(300, 0), 1.0, DT)
	assert_true(r.hit_wall)
	assert_near(r.pos.x + SIZE.x / 2, 320, 0.5)


func test_hits_ceiling():
	var m := MapData.from_text(MAP)
	var r := _slide(m, Vector2(112, 200), Vector2(0, -900), 0.5, DT)
	assert_true(r.hit_ceiling)
	assert_near(r.pos.y - SIZE.y, 32, 0.5)


func test_fast_box_does_not_tunnel():
	for dt in [DT, 1.0 / 30.0]:
		var m := MapData.from_text(MAP)
		var r := _slide(m, Vector2(280, 256), Vector2(1400, 0), 0.5, dt)
		assert_near(r.pos.x + SIZE.x / 2, 320, 0.5, "yatay dt=%f" % dt)
		r = _slide(m, Vector2(448, 100), Vector2(0, 1400), 0.5, dt)
		assert_near(r.pos.y, 288, 0.5, "dikey dt=%f" % dt)
		assert_true(r.on_floor, "platformda dt=%f" % dt)


func test_blocker_rect_blocks():
	var m := MapData.from_text(MAP)
	var blockers: Array[Rect2] = [Rect2(400, 40, 32, 60)]
	var r := _slide(m, Vector2(300, 90), Vector2(300, 0), 1.0, DT, blockers)
	assert_true(r.hit_wall)
	assert_near(r.pos.x + SIZE.x / 2, 400, 0.5)


func test_standing_still_on_floor_reports_floor():
	var m := MapData.from_text(MAP)
	var r := GridPhysics.move_box(m, Vector2(112, 352), SIZE, Vector2.ZERO, DT)
	assert_true(r.on_floor)
