extends CombatTestCase
## Mobil nişan yardımı (AimAssist) ve dokunmatik çubuk ölü bölge testleri.


func test_aim_assist_bends_toward_enemy_in_cone():
	make_world()
	var a := put(1, 0, &"earth", 300)
	var e := put(3, 1, &"chain", 550, FLOOR_Y - 70.0)
	var raw := Vector2.RIGHT
	var adj := AimAssist.adjust(w, a, raw, true, 600.0, false, 1.0)
	assert_true(adj.y < -0.08, "koni içindeki yukarıdaki rakibe yumuşakça yöneldi: %s" % str(adj))
	assert_true(adj.x > 0.85, "doğal bükülme, sert kilit değil")


func test_aim_assist_ignores_enemy_behind_wall_or_stealthed():
	make_world(true)
	var a := put(1, 0, &"earth", 500)
	put(3, 1, &"chain", 760, FLOOR_Y - 60.0)  # WALL_LEFT=640 arkasında
	var adj := AimAssist.adjust(w, a, Vector2.RIGHT, true, 600.0, false, 1.0)
	assert_vec_near(adj, Vector2.RIGHT, 0.001, "duvar arkasındaki rakibe yönelmez")

	make_world()
	a = put(1, 0, &"earth", 300)
	var hidden := put(3, 1, &"blade", 600, FLOOR_Y - 70.0)
	hidden.stealthed = true
	adj = AimAssist.adjust(w, a, Vector2.RIGHT, true, 600.0, false, 1.0)
	assert_vec_near(adj, Vector2.RIGHT, 0.001, "uzaktaki gizli rakibe yönelmez")


func test_aim_assist_off_returns_raw_direction():
	make_world()
	var a := put(1, 0, &"earth", 300)
	put(3, 1, &"chain", 500, FLOOR_Y - 70.0)
	var adj := AimAssist.adjust(w, a, Vector2.RIGHT, true, 600.0, false, 0.0)
	assert_vec_near(adj, Vector2.RIGHT, 0.001)


func test_touch_stick_deadzone_rescales_smoothly():
	assert_vec_near(TouchControls.rescale_stick(Vector2(5.0, 0.0), 68.0, 0.12), Vector2.ZERO, 0.001, "ölü bölge içi sıfır")
	var mid := TouchControls.rescale_stick(Vector2(38.0, 0.0), 68.0, 0.12)
	assert_true(mid.x > 0.4 and mid.x < 0.6, "ölü bölge sonrası 0..1 yeniden ölçekli: %.2f" % mid.x)
	var full := TouchControls.rescale_stick(Vector2(90.0, 0.0), 68.0, 0.12)
	assert_vec_near(full, Vector2.RIGHT, 0.001, "tavan 1.0")
