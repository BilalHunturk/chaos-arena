extends TestCase
## AnimClip: anahtar karelerinden poz örnekleme.


func _clip(ease_name := "linear") -> AnimClip:
	var c := AnimClip.new()
	c.length = 1.0
	c.keys = [
		{"t": 0.0, "pose": {&"arm": 0.0}, "ease": "linear"},
		{"t": 1.0, "pose": {&"arm": {"rot": 90.0, "off": Vector2(10, 4)}}, "ease": ease_name},
	]
	return c


func test_sample_interpolates():
	var p := _clip().sample(0.5)
	assert_near(p[&"arm"].rot, deg_to_rad(45.0), 0.0001)
	assert_vec_near(p[&"arm"].off, Vector2(5, 2), 0.001)
	assert_near(_clip().sample(0.0)[&"arm"].rot, 0.0, 0.0001)
	assert_near(_clip().sample(1.0)[&"arm"].rot, deg_to_rad(90.0), 0.0001)


func test_u_clamped():
	var c := _clip()
	assert_near(c.sample(-3.0)[&"arm"].rot, 0.0, 0.0001)
	assert_near(c.sample(7.0)[&"arm"].rot, deg_to_rad(90.0), 0.0001)


func test_missing_bone_is_rest():
	var c := AnimClip.new()
	c.keys = [
		{"t": 0.0, "pose": {&"a": 40.0}, "ease": "linear"},
		{"t": 0.5, "pose": {&"b": 20.0}, "ease": "linear"},
		{"t": 1.0, "pose": {}, "ease": "linear"},
	]
	var p := c.sample(0.5)
	assert_near(p[&"a"].rot, 0.0, 0.0001, "anahtarda olmayan kemik 0")
	assert_vec_near(p[&"a"].off, Vector2.ZERO, 0.0001)
	assert_near(p[&"b"].rot, deg_to_rad(20.0), 0.0001)
	assert_true(not p.has(&"zzz"))


func test_ease_modes_monotonic():
	for mode in ["linear", "in", "out", "inout"]:
		var c := _clip(mode)
		var prev := -1.0
		for i in 21:
			var r: float = c.sample(i / 20.0)[&"arm"].rot
			assert_true(r >= prev - 0.000001, "%s monoton" % mode)
			prev = r
		assert_near(c.sample(0.0)[&"arm"].rot, 0.0, 0.0001, mode)
		assert_near(c.sample(1.0)[&"arm"].rot, deg_to_rad(90.0), 0.0001, mode)
	# "in" ortada doğrusaldan geride, "out" önde
	assert_true(_clip("in").sample(0.5)[&"arm"].rot < deg_to_rad(45.0))
	assert_true(_clip("out").sample(0.5)[&"arm"].rot > deg_to_rad(45.0))


func test_unknown_clip_falls_back():
	var rig := RigDef.new()
	var idle := AnimClip.new()
	rig.clips[&"idle"] = idle
	assert_true(rig.clip("yok_boyle_klip") == idle)
	assert_true(rig.clip("idle") == idle)
