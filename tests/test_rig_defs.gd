extends TestCase
## Karakter iskeletleri tutarlı ve eksiksiz mi.


func test_all_rigs_validate():
	for id in CharacterDefs.IDS:
		var rig := CharacterRigs.get_rig(id)
		assert_eq(rig.validate(), [] as Array[String], "%s" % id)


func test_rig_clips_and_size():
	var blade := CharacterRigs.get_rig(&"blade")
	for n in ["combo1_windup", "combo3_recovery", "lunge_active", "idle", "dash"]:
		assert_true(blade.clips.has(StringName(n)), n)
	assert_true(not blade.clips.has(&"swing_windup"))
	var chain := CharacterRigs.get_rig(&"chain")
	assert_true(chain.clips.has(&"hook_active") and chain.clips.has(&"swing_recovery"))
	var earth := CharacterRigs.get_rig(&"earth")
	assert_true(earth.clips.has(&"wall_windup") and earth.clips.has(&"rock_active"))
	assert_eq(earth.body_size, CharacterDefs.get_def(&"earth").body_size)
	assert_true(CharacterRigs.get_rig(&"blade") == blade, "önbellekli")


func test_validate_reports_errors():
	var rig := RigDef.new()
	rig.bones = [{"name": &"root", "parent": &"", "pos": Vector2.ZERO, "z": 0},
		{"name": &"a", "parent": &"yok", "pos": Vector2.ZERO, "z": 0}]
	rig.parts = [{"bone": &"zzz", "points": PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)]), "color": "body", "z": 0},
		{"bone": &"root", "points": PackedVector2Array(), "color": "body", "z": 0}]
	var errs := rig.validate()
	assert_true(errs.size() >= 4, "ebeveyn, kemik, boş çokgen, eksik klipler: %s" % str(errs))
