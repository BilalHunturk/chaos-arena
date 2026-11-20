class_name PlaceholderRig
extends RefCounted
## Basit ama eksiksiz insansı iskelet + tüm klipler. Yan görünüm, sağa bakar; köken ayak ortası.
## Açı kuralı (Godot, y aşağı): aşağı uzanan uzuvda NEGATİF derece = ileri (sağ), pozitif = geri.
## Yukarı uzanan gövdede pozitif = öne eğilme.
## Kemikler: root torso head ve her iki yan (_b arka, _f ön) için upper_arm lower_arm hand upper_leg lower_leg.


static func build(body_size: Vector2, attack_anims: Array[String]) -> RigDef:
	var rig := RigDef.new()
	rig.body_size = body_size
	rig.attack_anims = attack_anims
	var w := body_size.x
	var h := body_size.y
	var limb := maxf(w * 0.28, 5.0)

	var hip_y := -h * 0.44
	var torso_len := h * 0.34
	var thigh := h * 0.22
	var shin := h * 0.22
	var upper := h * 0.15
	var lower := h * 0.15
	var head_r := h * 0.11

	# Kemikler (ebeveyn önce). Arka uzuvlar gövdenin gerisinde, ön uzuvlar önünde çizilir.
	_bone(rig, &"root", &"", Vector2.ZERO, 0)
	_bone(rig, &"torso", &"root", Vector2(0, hip_y), 0)
	_bone(rig, &"head", &"torso", Vector2(0, -torso_len), 1)
	for s in ["b", "f"]:
		var zs := -2 if s == "b" else 2
		_bone(rig, StringName("upper_arm_" + s), &"torso", Vector2(0, -torso_len + limb * 0.6), zs)
		_bone(rig, StringName("lower_arm_" + s), StringName("upper_arm_" + s), Vector2(0, upper), 0)
		_bone(rig, (&"hand" if s == "f" else &"hand_b"), StringName("lower_arm_" + s), Vector2(0, lower), 0)
		_bone(rig, StringName("upper_leg_" + s), &"root", Vector2(0, hip_y), -1 if s == "b" else 1)
		_bone(rig, StringName("lower_leg_" + s), StringName("upper_leg_" + s), Vector2(0, thigh), 0)

	# Parçalar (düz, tek renk çokgenler)
	_part(rig, &"torso", _box(-w * 0.36, -torso_len, w * 0.36, 0.0), "body", 0)
	_part(rig, &"torso", _box(-w * 0.36, -torso_len, w * 0.36, -torso_len + limb * 0.8), "accent", 1)  # omuz bandı
	_part(rig, &"head", _box(-head_r, -head_r * 2.0, head_r, 0.0), "body", 0)
	_part(rig, &"head", _box(head_r * 0.1, -head_r * 1.4, head_r * 1.05, -head_r * 0.8), "accent", 1)  # yüz şeridi
	for s in ["b", "f"]:
		_part(rig, StringName("upper_arm_" + s), _box(-limb * 0.5, 0, limb * 0.5, upper), "body", 0)
		_part(rig, StringName("lower_arm_" + s), _box(-limb * 0.45, 0, limb * 0.45, lower), "accent", 0)
		_part(rig, (&"hand" if s == "f" else &"hand_b"), _box(-limb * 0.5, 0, limb * 0.5, limb * 0.7), "light", 0)
		_part(rig, StringName("upper_leg_" + s), _box(-limb * 0.55, 0, limb * 0.55, thigh), "body", 0)
		_part(rig, StringName("lower_leg_" + s), _box(-limb * 0.5, 0, limb * 0.5, shin), "body", 0)
		_part(rig, StringName("lower_leg_" + s), _box(-limb * 0.5, shin - limb * 0.5, limb * 1.2, shin), "accent", 1)  # ayak

	_add_base_clips(rig)
	for a in attack_anims:
		_add_attack(rig, a)
	return rig


static func _bone(rig: RigDef, n: StringName, parent: StringName, pos: Vector2, z: int) -> void:
	rig.bones.append({"name": n, "parent": parent, "pos": pos, "z": z})


static func _part(rig: RigDef, bone: StringName, pts: PackedVector2Array, color: String, z: int) -> void:
	rig.parts.append({"bone": bone, "points": pts, "color": color, "z": z})


static func _box(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


static func _key(t: float, pose: Dictionary, ease_mode := "inout") -> Dictionary:
	return {"t": t, "pose": pose, "ease": ease_mode}


static func _clip(length: float, loop: bool, keys: Array) -> AnimClip:
	var c := AnimClip.new()
	c.length = length
	c.loop = loop
	c.keys = keys
	return c


static func _add_base_clips(rig: RigDef) -> void:
	# Bekleme: hafif nefes, kollar sarkık
	var idle_a := {&"torso": {"rot": 0.0, "off": Vector2(0, 0)}, &"upper_arm_f": 6.0, &"upper_arm_b": -4.0, &"lower_arm_f": -8.0, &"lower_arm_b": -6.0}
	var idle_b := {&"torso": {"rot": 2.0, "off": Vector2(0, 1.5)}, &"head": -2.0, &"upper_arm_f": 9.0, &"upper_arm_b": -2.0, &"lower_arm_f": -12.0, &"lower_arm_b": -9.0}
	rig.clips[&"idle"] = _clip(AnimSelect.IDLE_PERIOD, true, [_key(0.0, idle_a), _key(0.5, idle_b), _key(1.0, idle_a)])
	# Koşu: bacaklar ve kollar ters yönde sallanır
	var run_a := {
		&"torso": {"rot": 9.0, "off": Vector2(0, 0)},
		&"upper_leg_f": -45.0, &"lower_leg_f": 15.0, &"upper_leg_b": 35.0, &"lower_leg_b": 70.0,
		&"upper_arm_f": 40.0, &"lower_arm_f": -50.0, &"upper_arm_b": -50.0, &"lower_arm_b": -60.0,
	}
	var run_b := {
		&"torso": {"rot": 9.0, "off": Vector2(0, -2)},
		&"upper_leg_f": 35.0, &"lower_leg_f": 70.0, &"upper_leg_b": -45.0, &"lower_leg_b": 15.0,
		&"upper_arm_f": -50.0, &"lower_arm_f": -60.0, &"upper_arm_b": 40.0, &"lower_arm_b": -50.0,
	}
	rig.clips[&"run"] = _clip(0.5, true, [_key(0.0, run_a, "linear"), _key(0.5, run_b, "linear"), _key(1.0, run_a, "linear")])
	rig.clips[&"jump"] = _clip(0.4, false, [_key(0.0, {
		&"torso": 0.0, &"upper_leg_f": -50.0, &"lower_leg_f": 80.0, &"upper_leg_b": 10.0, &"lower_leg_b": 50.0,
		&"upper_arm_f": -150.0, &"upper_arm_b": -120.0, &"lower_arm_f": -20.0, &"lower_arm_b": -20.0}, "out")])
	rig.clips[&"fall"] = _clip(0.5, false, [_key(0.0, {
		&"torso": 4.0, &"upper_leg_f": -20.0, &"lower_leg_f": 30.0, &"upper_leg_b": 15.0, &"lower_leg_b": 40.0,
		&"upper_arm_f": -110.0, &"upper_arm_b": -80.0, &"lower_arm_f": -10.0, &"lower_arm_b": -10.0}, "linear")])
	rig.clips[&"dash"] = _clip(0.14, false, [_key(0.0, {
		&"torso": 28.0, &"head": -10.0, &"upper_leg_f": -70.0, &"lower_leg_f": 20.0, &"upper_leg_b": 50.0, &"lower_leg_b": 15.0,
		&"upper_arm_f": 70.0, &"lower_arm_f": -10.0, &"upper_arm_b": 80.0, &"lower_arm_b": -10.0}, "linear")])


## Saldırı: hazırlık (nötr -> geri çekiş), vuruş (geri -> ileri), toparlanma (ileri -> nötr).
static func _add_attack(rig: RigDef, anim: String) -> void:
	var neutral := {&"torso": 0.0, &"upper_arm_f": 6.0, &"lower_arm_f": -8.0, &"upper_arm_b": -4.0, &"lower_arm_b": -6.0}
	var windup: Dictionary
	var active: Dictionary
	match anim:
		"combo1":  # yatay kesik, geriden öne
			windup = {&"torso": -8.0, &"upper_arm_f": 75.0, &"lower_arm_f": 10.0, &"upper_arm_b": -30.0, &"upper_leg_f": 15.0, &"upper_leg_b": -15.0}
			active = {&"torso": 14.0, &"upper_arm_f": -95.0, &"lower_arm_f": -5.0, &"upper_arm_b": 40.0, &"upper_leg_f": -25.0, &"upper_leg_b": 20.0}
		"combo2":  # ters kesik, yukarıdan çapraz
			windup = {&"torso": -6.0, &"upper_arm_f": -150.0, &"lower_arm_f": -30.0, &"upper_arm_b": -20.0, &"upper_leg_f": 10.0}
			active = {&"torso": 16.0, &"upper_arm_f": -40.0, &"lower_arm_f": -20.0, &"upper_arm_b": 50.0, &"upper_leg_f": -30.0, &"upper_leg_b": 25.0}
		"combo3":  # ağır, baş üstünden aşağı
			windup = {&"torso": -14.0, &"upper_arm_f": -175.0, &"lower_arm_f": -20.0, &"upper_arm_b": -150.0, &"upper_leg_f": 10.0, &"upper_leg_b": -10.0}
			active = {&"torso": 24.0, &"upper_arm_f": -70.0, &"lower_arm_f": -15.0, &"upper_arm_b": -60.0, &"upper_leg_f": -35.0, &"upper_leg_b": 30.0}
		"lunge":  # öne atılma, gövde yatık, kol ileri uzamış
			windup = {&"torso": -10.0, &"upper_arm_f": 60.0, &"lower_arm_f": 20.0, &"upper_leg_f": 20.0, &"lower_leg_f": 40.0, &"upper_leg_b": -20.0}
			active = {&"torso": 38.0, &"head": -12.0, &"upper_arm_f": -90.0, &"lower_arm_f": 0.0, &"upper_arm_b": 70.0, &"upper_leg_f": -60.0, &"upper_leg_b": 55.0, &"lower_leg_b": 30.0}
		"swing":  # geniş zincir savurma
			windup = {&"torso": -10.0, &"upper_arm_f": 100.0, &"lower_arm_f": 40.0, &"upper_arm_b": -20.0}
			active = {&"torso": 18.0, &"upper_arm_f": -100.0, &"lower_arm_f": -10.0, &"upper_arm_b": 30.0, &"upper_leg_f": -20.0, &"upper_leg_b": 20.0}
		"hook":  # kanca fırlatma: kol düz ileri
			windup = {&"torso": -6.0, &"upper_arm_f": 40.0, &"lower_arm_f": -90.0, &"upper_leg_f": 10.0, &"upper_leg_b": -10.0}
			active = {&"torso": 10.0, &"upper_arm_f": -88.0, &"lower_arm_f": 0.0, &"upper_arm_b": 20.0, &"upper_leg_f": -15.0, &"upper_leg_b": 15.0}
		"rock":  # iki elle taş fırlatma
			windup = {&"torso": -8.0, &"upper_arm_f": 60.0, &"lower_arm_f": -40.0, &"upper_arm_b": 50.0, &"lower_arm_b": -40.0}
			active = {&"torso": 12.0, &"upper_arm_f": -85.0, &"lower_arm_f": 0.0, &"upper_arm_b": -80.0, &"lower_arm_b": 0.0}
		"wall":  # kollar yukarı, sonra yere vurur
			windup = {&"torso": -12.0, &"upper_arm_f": -170.0, &"lower_arm_f": -10.0, &"upper_arm_b": -170.0, &"lower_arm_b": -10.0, &"upper_leg_f": 15.0, &"upper_leg_b": -10.0}
			active = {&"torso": 30.0, &"upper_arm_f": -20.0, &"lower_arm_f": 0.0, &"upper_arm_b": -10.0, &"lower_arm_b": 0.0, &"upper_leg_f": -20.0, &"lower_leg_f": 20.0, &"upper_leg_b": 25.0}
		_:
			windup = neutral
			active = neutral
	rig.clips[StringName(anim + "_windup")] = _clip(0.1, false, [_key(0.0, neutral, "out"), _key(1.0, windup, "out")])
	rig.clips[StringName(anim + "_active")] = _clip(0.1, false, [_key(0.0, windup, "in"), _key(1.0, active, "out")])
	rig.clips[StringName(anim + "_recovery")] = _clip(0.12, false, [_key(0.0, active, "inout"), _key(1.0, neutral, "inout")])
