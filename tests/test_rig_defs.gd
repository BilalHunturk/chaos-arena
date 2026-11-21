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


func test_hand_bone_required():
	for id in CharacterDefs.IDS:
		var has_hand := false
		for b in CharacterRigs.get_rig(id).bones:
			has_hand = has_hand or b.name == &"hand"
		assert_true(has_hand, "%s hand kemiği" % id)
	var rig := PlaceholderRig.build(Vector2(20, 48), ["swing", "hook"] as Array[String])
	assert_eq(rig.validate(), [] as Array[String])
	rig.bones = rig.bones.filter(func(b): return b.name != &"hand")
	rig.parts = rig.parts.filter(func(p): return p.bone != &"hand")
	var errs := rig.validate()
	assert_true(errs.any(func(e): return "hand" in e), "hand yoksa hata: %s" % str(errs))


func test_view_unknown_bone_does_not_error():
	var view := RigView.new()
	view.setup(CharacterRigs.get_rig(&"blade"), 0)
	view.position = Vector2(50, 60)
	assert_vec_near(view.bone_global_position(&"yok"), Vector2(50, 60), 0.001)
	assert_true(view.bone_global_position(&"hand") != Vector2(50, 60))
	view.free()


## Kemiklerin genel dönüşümleri (RigView ile aynı kural). pose: AnimClip.sample çıktısı; boş = dinlenme.
static func _bone_xforms(rig: RigDef, pose: Dictionary) -> Dictionary:
	var xf := {}
	for b in rig.bones:
		var off := Vector2.ZERO
		var rot := 0.0
		if pose.has(b.name):
			off = pose[b.name].off
			rot = pose[b.name].rot
		var local := Transform2D(rot, (b.pos as Vector2) + off)
		xf[b.name] = local if b.parent == &"" else (xf[b.parent] as Transform2D) * local
	return xf


## Silah elindeki parçaların el kökenine en uzak noktası (kılıç ucu), kemik yerel.
static func _weapon_tip(rig: RigDef) -> Vector2:
	var tip := Vector2.ZERO
	for p in rig.parts:
		if p.bone == &"hand":
			for v in p.points:
				if (v as Vector2).length() > tip.length():
					tip = v
	return tip


func test_blade_silhouette_bounds():
	var rig := CharacterRigs.get_rig(&"blade")
	var xf := _bone_xforms(rig, {})
	var box := Rect2()
	var first := true
	for p in rig.parts:
		for v in p.points:
			var g: Vector2 = (xf[p.bone] as Transform2D) * (v as Vector2)
			if first:
				box = Rect2(g, Vector2.ZERO)
				first = false
			else:
				box = box.expand(g)
	assert_true(box.size.x >= 16.0 and box.size.x <= 40.0, "genişlik 16–40: %s" % str(box))
	assert_true(box.size.y >= 50.0 and box.size.y <= 62.0, "yükseklik 50–62: %s" % str(box))
	assert_near(box.end.y, 0.0, 1.0, "ayak tabanı y=0")
	assert_true(box.position.y >= -58.5, "başlık en fazla -58: %s" % str(box))


func test_earth_silhouette_bounds():
	var rig := CharacterRigs.get_rig(&"earth")
	var box := _rest_box(rig)
	assert_true(box.size.x >= 34.0 and box.size.x <= 56.0, "genişlik 34–56: %s" % str(box))
	assert_true(box.size.y >= 40.0 and box.size.y <= 54.0, "yükseklik 40–54: %s" % str(box))
	assert_near(box.end.y, 0.0, 1.0, "ayak tabanı y=0")
	var has_hand_b := false
	for b in rig.bones:
		has_hand_b = has_hand_b or b.name == &"hand_b"
	assert_true(has_hand_b, "hand_b kemiği")


## Dinlenme pozunda tüm parça noktalarının sınır kutusu.
static func _rest_box(rig: RigDef) -> Rect2:
	var xf := _bone_xforms(rig, {})
	var box := Rect2()
	var first := true
	for p in rig.parts:
		for v in p.points:
			var g: Vector2 = (xf[p.bone] as Transform2D) * (v as Vector2)
			if first:
				box = Rect2(g, Vector2.ZERO)
				first = false
			else:
				box = box.expand(g)
	return box


## Kombo vuruş anında kılıç ucu isabet yayını süpürür: menzile uzanır, en uzak an yay içinde, yayda açısı değişir.
func test_blade_combo_tip_sweeps_hit_arc():
	var rig := CharacterRigs.get_rig(&"blade")
	var def := CharacterDefs.get_def(&"blade")
	# İskelet yerel (ölçeksiz) uzayda; RigView CHAR_SCALE ile büyütür → sim değerleri ölçeğe bölünür.
	var reach: float = (def.combo_range + rig.body_size.x * 0.5) / Tuning.CHAR_SCALE
	var half_arc: float = def.combo_arc_deg * 0.5
	var center := Vector2(0, -rig.body_size.y * 0.5 / Tuning.CHAR_SCALE)
	var tip := _weapon_tip(rig)
	assert_true(tip.length() > 20.0, "kılıç el kemiğinde: %s" % str(tip))
	for n in ["combo1", "combo2", "combo3"]:
		var clip: AnimClip = rig.clips[StringName(n + "_active")]
		var far := Vector2.ZERO
		var min_a := 999.0
		var max_a := -999.0
		for i in 21:
			var xf := _bone_xforms(rig, clip.sample(i / 20.0))
			var d: Vector2 = (xf[&"hand"] as Transform2D) * tip - center
			if d.length() > far.length():
				far = d
			var a := rad_to_deg(d.angle())
			if d.length() >= reach * 0.6 and absf(a) <= half_arc + 15.0:
				min_a = minf(min_a, a)
				max_a = maxf(max_a, a)
		assert_true(far.length() >= reach * 0.75 and far.length() <= reach * 1.15, "%s uç menzili %.1f / %.1f" % [n, far.length(), reach])
		assert_true(absf(rad_to_deg(far.angle())) <= half_arc, "%s en uzak an yay içinde: %.0f°" % [n, rad_to_deg(far.angle())])
		assert_true(max_a - min_a >= 50.0, "%s yay süpürmesi %.0f..%.0f" % [n, min_a, max_a])


## Atılma vuruş anında kılıç düz ileri uzanır.
func test_blade_lunge_thrusts_forward():
	var rig := CharacterRigs.get_rig(&"blade")
	var tip := _weapon_tip(rig)
	var xf := _bone_xforms(rig, (rig.clips[&"lunge_active"] as AnimClip).sample(0.5))
	var hand: Transform2D = xf[&"hand"]
	var dir: Vector2 = hand * tip - hand.origin
	assert_true(absf(rad_to_deg(dir.angle())) <= 20.0, "kılıç ileri: %s" % str(dir))
	assert_true((hand * tip).x >= rig.body_size.x / Tuning.CHAR_SCALE * 2.0, "uç önde: %s" % str(hand * tip))


func test_chain_silhouette_bounds():
	var rig := CharacterRigs.get_rig(&"chain")
	var box := _rest_box(rig)
	assert_true(box.size.x >= 16.0 and box.size.x <= 34.0, "genişlik 16–34: %s" % str(box))
	assert_true(box.size.y >= 50.0 and box.size.y <= 62.0, "yükseklik 50–62: %s" % str(box))
	assert_near(box.end.y, 0.0, 1.0, "ayak tabanı y=0")
	var names := {}
	for b in rig.bones:
		names[b.name] = b.parent
	assert_true(names.has(&"hand_b") and names.has(&"mace"), "hand_b ve mace kemikleri")
	# Zincir: el kemiğinden topuza en az 5 parçalı kemik zinciri
	var links := 0
	var n: StringName = names.get(&"mace", &"")
	while n != &"" and n != &"hand":
		links += 1
		n = names.get(n, &"")
	assert_true(n == &"hand" and links >= 5, "el -> topuz zincir parçası: %d" % links)


## Topuzun kemik yereline göre gövde merkezinden en uzak noktası (dünya).
static func _mace_far(rig: RigDef, xf: Dictionary, center: Vector2) -> Vector2:
	var far := Vector2.ZERO
	for p in rig.parts:
		if p.bone == &"mace":
			for v in p.points:
				var d: Vector2 = (xf[&"mace"] as Transform2D) * (v as Vector2) - center
				if d.length() > far.length():
					far = d
	return far


## Savurma vuruşunda topuz swing_range'e kadar uzanır ve nişan çevresinde geniş yay süpürür.
func test_chain_swing_mace_sweeps_range():
	var rig := CharacterRigs.get_rig(&"chain")
	# Zincirci artık çizimle gösterilir (vuruş alanı çizime uyarlandı); iskelet dosyası eski 110 px / 100° sayılarıyla sınanır.
	var reach := 110.0  # iskelet ölçeksiz uzayda
	var half_arc := 50.0
	var center := Vector2(0, -rig.body_size.y * 0.5 / Tuning.CHAR_SCALE)
	var clip: AnimClip = rig.clips[&"swing_active"]
	var far := Vector2.ZERO
	var min_a := 999.0
	var max_a := -999.0
	var lowest := -999.0  ## topuzun en alçak noktası (y aşağı +; zemin = 0)
	for i in 21:
		var xf := _bone_xforms(rig, clip.sample(i / 20.0))
		for p in rig.parts:
			if p.bone == &"mace":
				for v in p.points:
					lowest = maxf(lowest, ((xf[&"mace"] as Transform2D) * (v as Vector2)).y)
		var d := _mace_far(rig, xf, center)
		if d.length() > far.length():
			far = d
		var a := rad_to_deg(d.angle())
		if d.length() >= reach * 0.7 and absf(a) <= half_arc + 15.0:
			min_a = minf(min_a, a)
			max_a = maxf(max_a, a)
	assert_true(far.length() >= reach * 0.88 and far.length() <= reach * 1.1, "topuz menzili %.1f / %.1f" % [far.length(), reach])
	assert_true(absf(rad_to_deg(far.angle())) <= half_arc, "en uzak an yay içinde: %.0f°" % rad_to_deg(far.angle()))
	assert_true(min_a <= -35.0 and max_a >= 35.0, "yay iki ucu kapsar: %.0f..%.0f" % [min_a, max_a])
	# Yay ucu (+35°) gövde merkezinden (y=-24) >= 0.7*menzilde ölçüldüğü için alt sınır geometrik olarak
	# ~+20 px'tir; önceki ~+37'den aşağı çekildi, 26 px üstü gerileme sayılır.
	assert_true(lowest <= 26.0, "topuz zeminin en fazla 26 px altına iner: %.1f" % lowest)
	# Vuruş evresi zaten yayın içinde başlar (zincir gövdenin arkasında gergin değil)
	var start := _mace_far(rig, _bone_xforms(rig, clip.sample(0.0)), center)
	assert_true(start.length() >= reach * 0.7 and absf(rad_to_deg(start.angle())) <= half_arc + 10.0,
		"başlangıç yayda: %.1f px, %.0f°" % [start.length(), rad_to_deg(start.angle())])
	# Beklemede zincir elde toplu: topuz gövdeye yakın
	var rest := _mace_far(rig, _bone_xforms(rig, rig.clip("idle").sample(0.0)), center)
	assert_true(rest.length() <= 30.0, "beklemede topuz yakın: %s" % str(rest))


## Kanca toparlanmasında zincir eli önde uzanmış, topuz yumrukta (sarılı; fırlayan kancayı dünya görünümü çizer).
func test_chain_hook_recovery_hand_forward_mace_retracted():
	var rig := CharacterRigs.get_rig(&"chain")
	var xf := _bone_xforms(rig, (rig.clips[&"hook_recovery"] as AnimClip).sample(0.3))
	var hand: Vector2 = (xf[&"hand"] as Transform2D).origin
	var shoulder: Vector2 = (xf[&"upper_arm_f"] as Transform2D).origin
	assert_true(hand.x - shoulder.x >= 14.0 and absf(hand.y - shoulder.y) <= 6.0, "el önde uzanmış: %s / %s" % [str(hand), str(shoulder)])
	var mace: Vector2 = (xf[&"mace"] as Transform2D).origin
	assert_true(mace.distance_to(hand) <= 4.0, "topuz yumrukta: %s / %s" % [str(mace), str(hand)])
