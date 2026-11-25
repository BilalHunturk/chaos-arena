extends TestCase
## Bayrak kapma kuralları. Harita: 40x14, zemin üstü y=416; mavi üs x=112, kırmızı üs x=1168.

var w: World
var blue: Fighter
var red: Fighter
var blue_base: Vector2
var red_base: Vector2


func _make_map() -> String:
	var rows: Array[String] = []
	for y in 14:
		var row := ""
		for x in 40:
			var c := "."
			if y == 0 or y == 13 or x == 0 or x == 39:
				c = "#"
			elif y == 12 and x == 3:
				c = "B"
			elif y == 12 and x == 36:
				c = "R"
			elif y == 12 and x == 12:
				c = "b"
			elif y == 12 and x == 27:
				c = "r"
			row += c
		rows.append(row)
	return "\n".join(rows)


func _setup() -> void:
	w = World.new(MapData.from_text(_make_map()))
	blue = w.add_fighter(1, 0, &"chain")
	red = w.add_fighter(2, 1, &"chain")
	blue_base = w.map.base_pos[0]
	red_base = w.map.base_pos[1]
	_place(blue, Vector2(640, 416))
	_place(red, Vector2(745, 416))


func _place(f: Fighter, p: Vector2) -> void:
	f.pos = p
	f.invuln = 0.0
	f.on_floor = true


func _run(seconds: float) -> void:
	for i in ticks(seconds):
		w.step({})


func _has_event(type: String) -> bool:
	for e in w.events:
		if e.type == type:
			return true
	return false


func _kill(f: Fighter) -> void:
	w.apply_damage(f, 1000, null, Vector2.ZERO)


func test_pickup_enemy_flag_only():
	_setup()
	_place(blue, blue_base)
	w.step({})
	assert_eq(w.ctf.flags[0].state, FlagState.AT_BASE, "kendi bayrağı alınmaz")
	assert_eq(blue.carrying, -1)
	_place(blue, red_base)
	w.step({})
	assert_eq(w.ctf.flags[1].state, FlagState.CARRIED)
	assert_eq(blue.carrying, 1)
	assert_eq(w.ctf.flags[1].carrier_id, 1)
	assert_true(_has_event("pickup"))


func test_dead_fighter_does_not_pick_up():
	_setup()
	_place(blue, red_base)
	_kill(blue)
	w.step({})
	assert_eq(w.ctf.flags[1].state, FlagState.AT_BASE)


func test_capture_scores_and_resets():
	_setup()
	_place(blue, red_base)
	w.step({})
	_place(blue, blue_base)
	w.step({})
	assert_eq(w.ctf.score, [1, 0])
	assert_eq(w.ctf.flags[1].state, FlagState.AT_BASE)
	assert_vec_near(w.ctf.flags[1].pos, red_base)
	assert_eq(blue.carrying, -1)
	assert_true(_has_event("capture"))


func test_capture_without_own_flag_home():
	_setup()
	_place(blue, red_base)
	w.step({})
	_place(red, blue_base)
	w.step({})
	assert_eq(w.ctf.flags[0].state, FlagState.CARRIED)
	_place(blue, blue_base)
	w.step({})
	assert_eq(w.ctf.score, [1, 0], "kendi bayrağı rakipteyken de sayı")


func test_drop_on_death_and_enemy_continues():
	_setup()
	_place(blue, red_base)
	w.step({})
	_place(blue, Vector2(640, 416))
	w.step({})
	_kill(blue)
	assert_eq(w.ctf.flags[1].state, FlagState.DROPPED)
	assert_eq(blue.carrying, -1)
	assert_true(_has_event("drop"))
	# kırmızı bayrağı kendi bayrağıdır -> dokununca üsse döner; mavi takım arkadaşı alır
	var mate := w.add_fighter(3, 0, &"chain")
	_place(mate, Vector2(640, 416))
	w.step({})
	assert_eq(w.ctf.flags[1].state, FlagState.CARRIED)
	assert_eq(mate.carrying, 1)


func test_owner_touch_returns():
	_setup()
	_place(blue, red_base)
	w.step({})
	_place(blue, Vector2(640, 416))
	w.step({})
	_kill(blue)
	_place(red, Vector2(640, 416))
	w.step({})
	assert_eq(w.ctf.flags[1].state, FlagState.AT_BASE)
	assert_vec_near(w.ctf.flags[1].pos, red_base)
	assert_true(_has_event("return"))
	assert_eq(w.stats_of(red.id).returns, 1, "dokunarak geri getirme istatistiğe yazıldı")
	assert_eq(w.stats_of(blue.id).pickups, 1)


func test_auto_return_after_return_time():
	assert_true(Tuning.FLAG_RETURN_TIME >= 15.0, "bayrak çevresinde kapışma olsun diye uzun")
	_setup()
	_place(blue, red_base)
	w.step({})
	_place(blue, Vector2(640, 416))
	w.step({})
	_kill(blue)
	_place(red, Vector2(100, 416))
	_run(Tuning.FLAG_RETURN_TIME - 0.5)
	assert_eq(w.ctf.flags[1].state, FlagState.DROPPED)
	_run(1.0)
	assert_eq(w.ctf.flags[1].state, FlagState.AT_BASE)


func test_dropped_flag_falls_to_floor():
	_setup()
	_place(blue, red_base)
	w.step({})
	_place(blue, Vector2(640, 200))
	w.step({})
	_kill(blue)
	_place(red, Vector2(100, 416))
	_run(2.0)
	var fl := w.ctf.flags[1]
	assert_eq(fl.state, FlagState.DROPPED)
	assert_near(fl.pos.y, 416.0, 1.0, "zeminde")
	var box := Rect2(fl.pos.x - Tuning.FLAG_SIZE.x * 0.5, fl.pos.y - Tuning.FLAG_SIZE.y, Tuning.FLAG_SIZE.x, Tuning.FLAG_SIZE.y)
	assert_true(not w.map.rect_hits_solid(box), "katı karonun içinde değil")


## Taşıyıcı bu adımda kendi üssünün menziline girer; aynı adımda düşman onu öldürür.
## Sıra: hareket -> saldırı/ölüm -> bayrak kapma. Ölü taşıyıcı sayı yapamaz.
## Düşmanın saldırısı hazırlığı önceden başlar; vuruş anı tam bu adımda açılır.
func _setup_capture_race(enemy_attacks: bool) -> void:
	_setup()
	_place(blue, red_base)
	w.step({})
	assert_eq(blue.carrying, 1, "bayrak alındı")
	var start := Vector2(blue_base.x + Tuning.FLAG_PICKUP_RADIUS + blue.size().x * 0.5 + 0.8, 416)
	blue.hp = 1
	_place(blue, start)
	blue.vel = Vector2.ZERO
	_place(red, Vector2(start.x + 40 * Tuning.CHAR_SCALE, 416))
	var foe := InputFrame.new()
	foe.attack = enemy_attacks
	foe.aim = Vector2.LEFT
	# Hazırlık: saldırı başlar, taşıyıcı henüz yerinde (kapma menzili dışında).
	var windup_steps := ceili(Combat.phase_duration(red, &"swing", Combat.PHASE_WINDUP) * Tuning.TICK_RATE - 0.001)
	w.step({2: foe})
	for i in windup_steps - 1:
		_place(blue, start)
		blue.vel = Vector2.ZERO
		w.step({})
	assert_eq(blue.hp, 1, "hazırlıkta hasar yok")
	# Son adım: taşıyıcı menzile girer, vuruş anı da bu adımda açılır.
	_place(blue, start)
	blue.vel.x = -300.0
	var move := InputFrame.new()
	move.move = Vector2(-1, 0)
	w.step({1: move})


func test_killed_on_capture_tick_does_not_score():
	_setup_capture_race(true)
	assert_eq(w.ctf.score, [0, 0])
	assert_eq(w.ctf.flags[1].state, FlagState.DROPPED)


func test_capture_tick_control_scores_without_attack():
	_setup_capture_race(false)
	assert_eq(w.ctf.score, [1, 0])


func test_three_captures_win():
	_setup()
	for n in Tuning.CAPTURES_TO_WIN:
		_place(blue, red_base)
		w.step({})
		_place(blue, blue_base)
		w.step({})
	assert_eq(w.ctf.score, [3, 0])
	assert_eq(w.ctf.winner, 0)
	assert_true(_has_event("match_end"))


func test_time_up_leader_wins():
	_setup()
	_place(blue, red_base)
	w.step({})
	_place(blue, blue_base)
	w.step({})
	_place(blue, Vector2(640, 416))
	w.ctf.time_left = 0.5
	_run(0.6)
	assert_eq(w.ctf.winner, 0)


func test_tie_goes_to_overtime_then_first_score_wins():
	_setup()
	w.ctf.time_left = 0.5
	_run(0.6)
	assert_true(w.ctf.overtime)
	assert_eq(w.ctf.winner, -1)
	assert_near(w.ctf.time_left, Tuning.OVERTIME_TIME, 1.0)
	_place(red, blue_base)
	w.step({})
	_place(red, red_base)
	w.step({})
	assert_eq(w.ctf.winner, 1)


func test_overtime_expiry_is_draw():
	_setup()
	w.ctf.time_left = 0.5
	_run(0.6)
	w.ctf.time_left = 0.5
	_run(0.6)
	assert_eq(w.ctf.winner, 2)


func test_world_frozen_after_win():
	_setup()
	w.ctf.winner = 0
	var t := w.tick
	var p := red.pos
	var i := InputFrame.new()
	i.move = Vector2(-1, 0)
	for k in ticks(0.5):
		w.step({2: i})
	assert_eq(w.tick, t)
	assert_vec_near(red.pos, p)
