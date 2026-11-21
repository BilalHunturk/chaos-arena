extends TestCase
## SpriteSet kare eşlemesi (saf, ekransız) ve kare kümesi yükleme.

const COUNTS := {"idle": 4, "run": 8, "jump": 8, "fall": 4, "dash": 4,
	"combo1": 6, "combo2": 6, "combo3": 6, "lunge": 6}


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
	# saldırılar: 6 kare, evre başına iki
	for anim in ["combo1", "combo2", "combo3", "lunge"]:
		assert_eq(_m(anim + "_windup", 0.0), "%s:0" % anim)
		assert_eq(_m(anim + "_windup", 0.9), "%s:1" % anim)
		assert_eq(_m(anim + "_active", 0.1), "%s:2" % anim)
		assert_eq(_m(anim + "_active", 0.7), "%s:3" % anim)
		assert_eq(_m(anim + "_recovery", 0.1), "%s:4" % anim)
		assert_eq(_m(anim + "_recovery", 1.0), "%s:5" % anim)
	# u aralık dışı kırpılır
	assert_eq(_m("combo2_active", 5.0), "combo2:3")
	assert_eq(_m("run", -1.0), "run:0")


func test_nonlinear_timing_holds_key_poses():
	# hazırlık: son kare süresinin ~%40'ı bekler
	for anim in ["combo1", "combo3", "lunge", "chain_x"]:
		assert_eq(SpriteSet.frame_index(anim, "windup", 0.0), 0)
		assert_eq(SpriteSet.frame_index(anim, "windup", 0.59), 0)
		assert_eq(SpriteSet.frame_index(anim, "windup", 0.61), 1)
		assert_eq(SpriteSet.frame_index(anim, "windup", 1.0), 1)
		# vuruş: ilk kare çok kısa (≤%25), vuruş karesi çoğunluk
		assert_eq(SpriteSet.frame_index(anim, "active", 0.0), 2)
		assert_eq(SpriteSet.frame_index(anim, "active", 0.26), 3)
		assert_eq(SpriteSet.frame_index(anim, "active", 1.0), 3)
		assert_eq(SpriteSet.frame_index(anim, "recovery", 0.0), 4)
		assert_eq(SpriteSet.frame_index(anim, "recovery", 1.0), 5)
	# zincirci vuruşu üç kare, toparlanma tek kare; Toprakçı atışı sonrası kare 3 → 4 → 5
	assert_eq(SpriteSet.frame_index("swing", "active", 0.1), 2)
	assert_eq(SpriteSet.frame_index("swing", "active", 0.5), 3)
	assert_eq(SpriteSet.frame_index("swing", "active", 0.95), 4)
	assert_eq(SpriteSet.frame_index("swing", "recovery", 0.0), 5)
	assert_eq(SpriteSet.frame_index("rock", "recovery", 0.0), 3)
	assert_eq(SpriteSet.frame_index("rock", "recovery", 0.4), 4)
	assert_eq(SpriteSet.frame_index("rock", "recovery", 1.0), 5)
	assert_eq(SpriteSet.frame_index("rock", "windup", 0.5), 0)
	# her tablo için u arttıkça indeks azalmaz ve aralık içinde kalır
	for anim in ["combo1", "swing", "rock", "wall", "lunge"]:
		for phase in SpriteSet.PHASE_ORDER:
			var prev := -1
			for k in 101:
				var i := SpriteSet.frame_index(anim, phase, k / 100.0)
				assert_true(i >= prev and i >= 0 and i < 6, "%s %s monoton" % [anim, phase])
				prev = i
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
	var want := {"idle": 4, "fall": 4, "dash": 4, "run": 8, "jump": 8, "hook": 6, "swing": 6, "swing_short": 6, "swing_long": 6}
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
	assert_eq(s.frame_for("swing_active", 0.2).index, 2)
	assert_eq(s.frame_for("hook_recovery", 0.1).index, 4)


func test_earth_set_loads_all_anims():
	assert_true(SpriteSet.exists(&"earth"))
	var s := SpriteSet.for_char(&"earth")
	assert_true(s != null)
	var want := {"idle": 4, "fall": 4, "dash": 4, "run": 8, "jump": 8, "rock": 6, "wall": 6}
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
	assert_eq(s.frame_for("rock_active", 0.2).index, 2)
	assert_eq(s.frame_for("wall_recovery", 0.9).index, 5)
	var blk: Array = s.fx.get(&"rock_block", [])
	assert_eq(blk.size(), 1, "taş bloğu")
	assert_true(blk[0].texture != null)


func test_chain_swing_frames_have_hand_points_and_no_painted_chain():
	var s := SpriteSet.for_char(&"chain")
	for i in 6:
		var f := s.frame_for("swing_active", 0.0) if i == 0 else s.frame_for("swing_recovery", 0.0)
		assert_true((f.hand as Vector2).is_finite(), "swing karesi el noktası")
	for e in s.anims[&"swing"]:
		assert_true((e.hand as Vector2).is_finite())
		# zincir silindi: tuval küçük (boyalı zincir ~200 px uzatıyordu)
		assert_true(e.texture.get_width() < 130, "swing karesinde boyalı zincir yok")
	assert_true(not (s.frame_for("idle", 0.0).hand as Vector2).is_finite(), "diğer karelerde el verisi yok")
	var b := SpriteSet.for_char(&"blade").frame_for("idle", 0.0)
	assert_true(not (b.hand as Vector2).is_finite())


func test_earth_rock_frame_after_spawn_has_no_block():
	# kare 3 (fırlatış sonrası) bloksuz kesildi: ilk kareden (bloklu) belirgin dar
	var s := SpriteSet.for_char(&"earth")
	var rock: Array = s.anims[&"rock"]
	assert_eq(rock.size(), 6)
	assert_eq(SpriteSet.frame_index("rock", "recovery", 0.0), 3, "toparlanma bloksuz kareyle açılır")
