extends TestCase

const MAP := """
##############################
#............................#
#............................#
#............................#
#............................#
#............................#
#............................#
#............................#
#............................#
#............................#
#.b.B....................R.r.#
##############################
"""


func _world() -> World:
	return World.new(MapData.from_text(MAP))


func _has_event(w: World, type: String) -> bool:
	for e in w.events:
		if e.type == type:
			return true
	return false


func _dash_input() -> InputFrame:
	var i := InputFrame.new()
	i.move = Vector2(-1, 0)
	i.dash = true
	return i


func test_add_fighter_spawns_at_team_point():
	var w := _world()
	var a := w.add_fighter(1, 0, &"chain")
	var c := w.add_fighter(3, 1, &"earth")
	assert_true(a.alive and c.alive)
	assert_vec_near(a.pos, w.map.spawns[0][0])
	assert_vec_near(c.pos, w.map.spawns[1][0])
	assert_eq(w.fighters.size(), 2)


func test_no_friendly_fire():
	var w := _world()
	var a := w.add_fighter(1, 0, &"chain")
	var b := w.add_fighter(2, 0, &"chain")
	b.invuln = 0.0
	w.apply_damage(b, 10, a, Vector2.RIGHT)
	assert_eq(b.hp, 100)


func test_damage_no_knockback_and_hit_event():
	var w := _world()
	var a := w.add_fighter(1, 0, &"chain")
	var c := w.add_fighter(3, 1, &"chain")
	c.invuln = 0.0
	w.apply_damage(c, 10, a, Vector2.RIGHT)
	assert_eq(c.hp, 90)
	assert_eq(c.vel.x, 0.0, "savrulma yok")
	assert_true(_has_event(w, "hit"))


func test_damage_and_death_event():
	var w := _world()
	var a := w.add_fighter(1, 0, &"chain")
	var c := w.add_fighter(3, 1, &"chain")
	c.invuln = 0.0
	w.apply_damage(c, 200, a, Vector2.RIGHT)
	assert_true(not c.alive)
	assert_true(_has_event(w, "death"))
	w.apply_damage(c, 10, a, Vector2.RIGHT)
	assert_eq(c.hp, 0, "ölü yeniden hasar almaz / can eksiye düşmez")


func test_respawn_after_respawn_time_with_invuln():
	var w := _world()
	var a := w.add_fighter(1, 0, &"chain")
	var c := w.add_fighter(3, 1, &"chain")
	c.pos = Vector2(400, 352)
	c.invuln = 0.0
	w.apply_damage(c, 200, a, Vector2.RIGHT)
	for i in ticks(Tuning.RESPAWN_TIME - 0.05):
		w.step({})
	assert_true(not c.alive, "RESPAWN_TIME - 0.05 sn'de hâlâ ölü")
	for i in ticks(Tuning.RESPAWN_TIME + 0.05) - ticks(Tuning.RESPAWN_TIME - 0.05):
		w.step({})
	assert_true(c.alive, "RESPAWN_TIME + 0.05 sn'de doğdu")
	assert_eq(c.hp, 100)
	assert_vec_near(c.pos, w.map.spawns[1][0], 2.0)
	assert_true(not c.can_be_hit(), "doğunca dokunulmaz")
	for i in ticks(1.05):
		w.step({})
	assert_true(c.can_be_hit(), "1 sn sonra vurulabilir")


func test_dash_iframes_block_damage():
	var w := _world()
	var a := w.add_fighter(1, 0, &"chain")
	var c := w.add_fighter(3, 1, &"chain")
	for i in ticks(1.1):
		w.step({})
	assert_true(c.can_be_hit())
	w.step({3: _dash_input()})
	assert_true(_has_event(w, "dash"))
	w.apply_damage(c, 10, a, Vector2.RIGHT)
	assert_eq(c.hp, 100)


func test_dead_fighter_ignores_input():
	var w := _world()
	var a := w.add_fighter(1, 0, &"chain")
	var c := w.add_fighter(3, 1, &"chain")
	c.invuln = 0.0
	w.apply_damage(c, 200, a, Vector2.RIGHT)
	var p := c.pos
	var i := InputFrame.new()
	i.move = Vector2(-1, 0)
	for k in ticks(0.5):
		w.step({3: i})
	assert_vec_near(c.pos, p)


func test_step_advances_tick_and_clears_events():
	var w := _world()
	var a := w.add_fighter(1, 0, &"chain")
	var c := w.add_fighter(3, 1, &"chain")
	c.invuln = 0.0
	w.apply_damage(c, 10, a, Vector2.RIGHT)
	w.step({})
	assert_eq(w.tick, 1)
	assert_true(not _has_event(w, "hit"), "olaylar her adımda temizlenir")


func test_entity_ids_unique():
	var w := _world()
	var x := w.new_entity_id()
	var y := w.new_entity_id()
	assert_true(x != y)
