extends TestCase
## SpriteSet kare eşlemesi (saf, ekransız) ve kare kümesi yükleme.

const COUNTS := {"idle": 4, "run": 8, "jump": 8, "fall": 4, "dash": 4,
	"combo1": 12, "combo2": 12, "combo3": 12, "lunge": 12}


func _m(clip: String, u: float) -> String:
	var r := SpriteSet.map_frame(clip, u, COUNTS)
	return "%s:%d" % [r.anim, r.index]


func test_frame_mapping():
	# döngü klipleri doğrudan
	assert_eq(_m("idle", 0.0), "idle:0")
	assert_eq(_m("idle", 0.99), "idle:3")
	assert_eq(_m("run", 0.5), "run:4")
	assert_eq(_m("run", 1.0), "run:7", "u=1 son kareye kırpılır")
	assert_eq(_m("fall", 0.3), "fall:1")
	assert_eq(_m("dash", 0.0), "dash:0")
	assert_eq(_m("dash", 0.8), "dash:3")
	# zıplama yükselişi: jump kareleri 1–4
	assert_eq(_m("jump", 0.0), "jump:1")
	assert_eq(_m("jump", 0.3), "jump:2")
	assert_eq(_m("jump", 0.6), "jump:3")
	assert_eq(_m("jump", 1.0), "jump:4")
	# saldırılar: 12 kare, evre başına dört (zamanlama tablosu)
	for anim in ["combo1", "combo2", "combo3", "lunge"]:
		assert_eq(_m(anim + "_windup", 0.0), "%s:0" % anim)
		assert_eq(_m(anim + "_windup", 0.99), "%s:3" % anim)
		assert_eq(_m(anim + "_active", 0.0), "%s:4" % anim)
		assert_eq(_m(anim + "_active", 0.2), "%s:5" % anim, "bulanık kare")
		assert_eq(_m(anim + "_active", 0.6), "%s:6" % anim)
		assert_eq(_m(anim + "_active", 0.95), "%s:7" % anim)
		assert_eq(_m(anim + "_recovery", 0.0), "%s:8" % anim)
		assert_eq(_m(anim + "_recovery", 1.0), "%s:11" % anim)
	# u aralık dışı kırpılır
	assert_eq(_m("combo2_active", 5.0), "combo2:7")
	assert_eq(_m("run", -1.0), "run:0")


func test_archer_shots_show_release_frames_in_recovery():
	# ok atışlarında vuruş evresi 0 sn: bırakma kareleri (4–7) toparlanmanın başında görünmeli
	for anim in ["arrow", "volley", "caltrop"]:
		assert_eq(SpriteSet.frame_index(anim, "recovery", 0.0), 4, anim)
		assert_eq(SpriteSet.frame_index(anim, "recovery", 1.0), 11, anim)
	assert_eq(SpriteSet.frame_index("vault", "recovery", 0.0), 4)
	assert_eq(SpriteSet.frame_index("vault", "recovery", 1.0), 7, "iniş kareleri havada gösterilmez")
	var prev := -1
	for i in 21:
		var k := SpriteSet.frame_index("arrow", "recovery", i / 20.0)
		assert_true(k >= prev, "kare geri gitmez")
		prev = k


func test_nonlinear_timing_holds_key_poses():
	for anim in ["combo1", "combo3", "lunge", "swing", "rock", "wall", "hook", "chain_x"]:
		# hazırlık son pozda durur: son kare süresinin >= %35'i
		assert_eq(SpriteSet.frame_index(anim, "windup", 0.0), 0)
		assert_eq(SpriteSet.frame_index(anim, "windup", 0.6), 3, anim)
		assert_eq(SpriteSet.frame_index(anim, "windup", 1.0), 3)
		# vuruş: bulanık kare (5) en kısa, temas karesi (6) en uzun
		assert_eq(SpriteSet.frame_index(anim, "active", 0.0), 4)
		assert_eq(SpriteSet.frame_index(anim, "active", 0.25), 5)
		assert_eq(SpriteSet.frame_index(anim, "active", 0.35), 6)
		assert_eq(SpriteSet.frame_index(anim, "active", 1.0), 7)
		assert_eq(SpriteSet.frame_index(anim, "recovery", 0.0), 8)
		assert_eq(SpriteSet.frame_index(anim, "recovery", 1.0), 11)
	# combo3 tepe pozunu daha uzun tutar
	assert_eq(SpriteSet.frame_index("combo3", "windup", 0.55), 3)
	assert_eq(SpriteSet.frame_index("combo1", "windup", 0.55), 2)
	# her tablo için u arttıkça indeks azalmaz, evre kendi kare aralığında kalır, her kare görünür
	for anim in ["combo1", "combo3", "swing", "rock", "wall", "lunge", "hook"]:
		var pi := 0
		for phase in SpriteSet.PHASE_ORDER:
			var prev := -1
			var seen := {}
			for k in 101:
				var i := SpriteSet.frame_index(anim, phase, k / 100.0)
				assert_true(i >= prev and i >= pi * 4 and i < pi * 4 + 4, "%s %s monoton" % [anim, phase])
				prev = i
				seen[i] = true
			assert_eq(seen.size(), 4, "%s %s dört kare" % [anim, phase])
			pi += 1
	# sığmayan kare sayısında eşit dilime düşer
	assert_eq(SpriteSet.frame_index("x", "active", 0.9, 3), 1)


func test_unknown_falls_back_idle():
	assert_eq(_m("swing_windup", 0.5), "idle:2", "çizimi olmayan saldırı")
	assert_eq(_m("hook_active", 0.0), "idle:0")
	assert_eq(_m("zzz", 0.0), "idle:0")
	assert_eq(_m("", 0.0), "idle:0", "ölü/boş ad")
	assert_eq(_m("combo4_windup", 0.0), "idle:0", "kare sayısı bilinmeyen saldırı")
	var r := SpriteSet.map_frame("run", 0.5, {})
	assert_eq(r.index, 0, "boş küme güvenli")


func test_blade_set_loads_and_frames_resolve():
	assert_true(SpriteSet.exists(&"blade"))
	assert_true(not SpriteSet.exists(&"nonexistent"))
	assert_true(SpriteSet.for_char(&"nonexistent") == null)
	var s := SpriteSet.for_char(&"blade")
	assert_true(s != null)
	for clip in ["idle", "run", "jump", "fall", "dash", "combo3_recovery", "lunge_active", "swing_windup"]:
		var f := s.frame_for(clip, 0.5)
		assert_true(f.texture != null, clip)
	assert_true(RigCache.view_kind(&"blade") == RigCache.KIND_SPRITE and RigCache.view_kind(&"chain") == RigCache.KIND_SPRITE and RigCache.view_kind(&"earth") == RigCache.KIND_SPRITE and RigCache.view_kind(&"nonexistent") == RigCache.KIND_RIG)


func test_blade_slash_fx_loads():
	var s := SpriteSet.for_char(&"blade")
	assert_true(s != null)
	var fx: Array = s.fx.get(&"slash", [])
	assert_eq(fx.size(), SpriteSet.SLASH_FRAMES, "kılıç izi kare sayısı")
	for e in fx:
		assert_true(e.texture != null, "kılıç izi dokusu")
		assert_true((e.anchor as Vector2).x >= 0.0 and (e.anchor as Vector2).y >= 0.0)
	assert_true(s.fx_length(&"slash") > 0.0, "tam hilal uzunluğu")
	assert_eq(SpriteSet.fx_frame_index(0.0, 4), 0)
	assert_eq(SpriteSet.fx_frame_index(0.5, 4), 2)
	assert_eq(SpriteSet.fx_frame_index(1.0, 4), 3, "k=1 son kareye kırpılır")
	assert_eq(SpriteSet.fx_frame_index(-1.0, 4), 0)


func test_chain_set_loads_all_anims():
	assert_true(SpriteSet.exists(&"chain"))
	var s := SpriteSet.for_char(&"chain")
	assert_true(s != null)
	var want := {"idle": 4, "fall": 4, "dash": 4, "run": 8, "jump": 8, "hook": 12, "swing": 12, "swing_short": 6, "swing_long": 6}
	for anim in want:
		var frames: Array = s.anims.get(StringName(anim), [])
		assert_eq(frames.size(), want[anim], "kare sayısı " + anim)
		for e in frames:
			assert_true(e.texture != null, "doku " + anim)
	for clip in ["idle", "run", "jump", "fall", "dash", "swing_windup", "swing_active", "swing_recovery", "hook_windup", "hook_active", "hook_recovery"]:
		var f := s.frame_for(clip, 0.5)
		assert_true(f.texture != null, clip)
		if clip.begins_with("swing") or clip.begins_with("hook"):
			assert_eq(f.anim, clip.split("_")[0], clip + " eşlendi")
	assert_eq(s.frame_for("swing_active", 0.2).index, 5)
	assert_eq(s.frame_for("hook_recovery", 0.1).index, 8)


func test_earth_set_loads_all_anims():
	assert_true(SpriteSet.exists(&"earth"))
	var s := SpriteSet.for_char(&"earth")
	assert_true(s != null)
	var want := {"idle": 4, "fall": 4, "dash": 4, "run": 8, "jump": 8, "rock": 12, "wall": 12}
	for anim in want:
		var frames: Array = s.anims.get(StringName(anim), [])
		assert_eq(frames.size(), want[anim], "kare sayısı " + anim)
		for e in frames:
			assert_true(e.texture != null, "doku " + anim)
	for clip in ["idle", "run", "jump", "fall", "dash", "rock_windup", "rock_active", "rock_recovery", "wall_windup", "wall_active", "wall_recovery"]:
		var f := s.frame_for(clip, 0.5)
		assert_true(f.texture != null, clip)
		if clip.begins_with("rock") or clip.begins_with("wall"):
			assert_eq(f.anim, clip.split("_")[0], clip + " eşlendi")
	assert_eq(s.frame_for("rock_active", 0.2).index, 5)
	assert_eq(s.frame_for("wall_recovery", 0.9).index, 11)
	var blk: Array = s.fx.get(&"rock_block", [])
	assert_eq(blk.size(), 1, "taş bloğu")
	assert_true(blk[0].texture != null)


func test_chain_swing_frames_have_hand_points_and_no_painted_chain():
	var s := SpriteSet.for_char(&"chain")
	assert_eq((s.anims[&"swing"] as Array).size(), 12)
	for e in s.anims[&"swing"]:
		assert_true((e.hand as Vector2).is_finite())
		# zincir silindi: tuval küçük (boyalı zincir ~200 px uzatıyordu)
		assert_true(e.texture.get_width() < 130, "swing karesinde boyalı zincir yok")
	assert_true(not (s.frame_for("idle", 0.0).hand as Vector2).is_finite(), "diğer karelerde el verisi yok")
	var b := SpriteSet.for_char(&"blade").frame_for("idle", 0.0)
	assert_true(not (b.hand as Vector2).is_finite())


func test_earth_rock_frames_after_release_have_no_block():
	# kare 6–9 (fırlatış sonrası) bloksuz kesildi: bloklu kare 4'ten belirgin dar
	var s := SpriteSet.for_char(&"earth")
	var rock: Array = s.anims[&"rock"]
	assert_eq(rock.size(), 12)
	var held: int = rock[4].texture.get_image().get_used_rect().size.x
	for i in [6, 7, 8, 9]:
		var w: int = rock[i].texture.get_image().get_used_rect().size.x
		assert_true(w < held - 10, "kare %d bloksuz (%d < %d)" % [i, w, held])
