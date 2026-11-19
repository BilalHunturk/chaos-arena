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


func test_lerp_between_ticks():
	var w := _world()
	var f := w.add_fighter(1, 0, &"chain")
	f.pos = Vector2(100, 0)
	var ri := RenderInterp.new()
	ri.capture(w)
	f.pos = Vector2(110, 0)
	ri.capture(w)
	assert_vec_near(ri.pos_of("f1", 0.0), Vector2(100, 0))
	assert_vec_near(ri.pos_of("f1", 0.5), Vector2(105, 0))
	assert_vec_near(ri.pos_of("f1", 1.0), Vector2(110, 0))


func test_snaps_on_respawn():
	var w := _world()
	var f := w.add_fighter(1, 0, &"chain")
	var ri := RenderInterp.new()
	ri.capture(w)
	var spawn := f.pos
	f.pos = Vector2(spawn.x + 600.0, spawn.y)  # ölüp başka uçtaki üste doğma
	ri.capture(w)
	assert_vec_near(ri.pos_of("f1", 0.5), f.pos)


func test_new_projectile_no_prev():
	var w := _world()
	var ri := RenderInterp.new()
	ri.capture(w)
	w.projectiles.append({"id": 7, "pos": Vector2(50, 60)})
	ri.capture(w)
	assert_vec_near(ri.pos_of("p7", 0.5), Vector2(50, 60))


func test_removed_entity_forgotten():
	var w := _world()
	var ri := RenderInterp.new()
	w.projectiles.append({"id": 7, "pos": Vector2(50, 60)})
	ri.capture(w)
	assert_true(ri.has_key("p7"))
	w.projectiles.clear()
	ri.capture(w)
	assert_true(not ri.has_key("p7"))
