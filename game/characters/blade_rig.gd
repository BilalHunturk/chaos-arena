class_name BladeRig
extends RefCounted
## Kılıççı: dar, öne eğik üçgen silüet; uzun daralan börk + kısa arka kanat, çapraz kesik kaftan
## eteği, kavisli ve ucu genişleyen kılıç, belden geriye akan şal ucu (vurgu). Sağa bakar; köken ayak ortası.
## Pozlar DÜNYA açılarıyla yazılır (derece; 0 = ileri, 90 = aşağı, -90 = yukarı, 180 = geri),
## _pose() bunları kemik başına göreli dönüşe çevirir. Bacaklar yerde ayak hedefiyle (iki kemik IK).

const HIP_Y := -20.0  ## bel (kalça kemiği) yüksekliği
const TORSO_LEN := 15.0  ## belden boyun dibine
const SHOULDER_Y := -12.5  ## gövde yerel omuz yüksekliği
const UPPER_ARM := 8.5
const FORE_ARM := 7.5
const THIGH := 10.0
const SHIN := 6.6  ## dizden bileğe
const SOLE := 2.4  ## bilekten taban çizgisine
const LEG_ATTACH := 1.0  ## bacakların belden aşağı ve yana kayması
const GRIP := Vector2(0, 1.2)  ## yumruk ortası (el yerel)
const SWORD_REST_DEG := -60.0  ## dinlenme pozunda kılıç yönü (dünya): öne-yukarı
const SWORD_TIP := 34.0  ## kabza ortasından uca
const RUN_STRIDE := 90.0  ## koşu döngüsü başına yol (piksel; iki adım)

## Kılıcın ön kola göre dinlenme açısı (ön kol dinlenmede aşağı = 90°).
const _SWORD_REL := SWORD_REST_DEG - 90.0


static func build() -> RigDef:
	var rig := RigDef.new()
	var def := CharacterDefs.get_def(&"blade")
	rig.body_size = def.body_size
	rig.attack_anims.assign(CharacterRigs.ATTACK_ANIMS[&"blade"])
	rig.run_stride = RUN_STRIDE
	_add_bones(rig)
	_add_parts(rig)
	_add_base_clips(rig, def)
	_add_attack_clips(rig, def)
	return rig


# --- Kemikler -----------------------------------------------------------------

static func _add_bones(rig: RigDef) -> void:
	_bone(rig, &"root", &"", Vector2.ZERO, 0)
	_bone(rig, &"hip", &"root", Vector2(0, HIP_Y), 0)
	_bone(rig, &"torso", &"hip", Vector2.ZERO, 0)
	_bone(rig, &"head", &"torso", Vector2(1.5, -TORSO_LEN), 1)
	_bone(rig, &"flap", &"head", Vector2(-3.0, -19.0), -1)  # börkün arka kanadı
	_bone(rig, &"skirt", &"hip", Vector2.ZERO, -1)  # kaftan eteği
	_bone(rig, &"sash", &"hip", Vector2(-3.4, 0.0), 3)  # şal düğümü (bel arkası)
	_bone(rig, &"sash_tip", &"sash", _SASH_SEG1, 0)
	_bone(rig, &"upper_arm_b", &"torso", Vector2(-1.5, SHOULDER_Y), -3)
	_bone(rig, &"lower_arm_b", &"upper_arm_b", Vector2(0, UPPER_ARM), 0)
	_bone(rig, &"hand_b", &"lower_arm_b", Vector2(0, FORE_ARM), 0)
	_bone(rig, &"upper_leg_b", &"hip", Vector2(-LEG_ATTACH, LEG_ATTACH), -2)
	_bone(rig, &"lower_leg_b", &"upper_leg_b", Vector2(0, THIGH), 0)
	_bone(rig, &"foot_b", &"lower_leg_b", Vector2(0, SHIN), 0)
	_bone(rig, &"upper_leg_f", &"hip", Vector2(LEG_ATTACH, LEG_ATTACH), 1)
	_bone(rig, &"lower_leg_f", &"upper_leg_f", Vector2(0, THIGH), 0)
	_bone(rig, &"foot_f", &"lower_leg_f", Vector2(0, SHIN), 0)
	_bone(rig, &"upper_arm_f", &"torso", Vector2(1.0, SHOULDER_Y), 4)
	_bone(rig, &"lower_arm_f", &"upper_arm_f", Vector2(0, UPPER_ARM), 0)
	_bone(rig, &"hand", &"lower_arm_f", Vector2(0, FORE_ARM), 0)


# --- Parçalar (düz çokgenler) -------------------------------------------------

## Şal ucu parçaları: dinlenmede aşağı-geri sarkar.
const _SASH_SEG1 := Vector2(-2.4, 7.0)
const _SASH_SEG2 := Vector2(-1.8, 8.8)


static func _add_parts(rig: RigDef) -> void:
	# Gövde: göğsü öne itik, beli dar ters üçgen
	_part(rig, &"torso", [Vector2(-3.6, 0.6), Vector2(3.2, 0.6), Vector2(4.4, -4.5), Vector2(5.6, -10.0),
		Vector2(5.2, -13.0), Vector2(3.4, -15.2), Vector2(-0.6, -15.6), Vector2(-4.6, -14.2),
		Vector2(-5.8, -12.2), Vector2(-4.8, -6.0)], "body", 0)
	# Bel kuşağı (vurgu)
	_part(rig, &"torso", [Vector2(-4.1, -2.0), Vector2(3.7, -2.0), Vector2(3.6, 0.6), Vector2(-3.9, 0.6)], "accent", 1)
	# Baş: profil, burun ve kısa sivri sakal
	_part(rig, &"head", [Vector2(-1.6, 0.6), Vector2(1.4, 0.8), Vector2(3.4, 1.8), Vector2(3.6, -0.6),
		Vector2(4.3, -2.6), Vector2(5.5, -4.0), Vector2(4.5, -4.8), Vector2(4.6, -6.6),
		Vector2(-3.8, -6.6), Vector2(-4.1, -3.4), Vector2(-2.8, -1.0)], "body", 0)
	# Börk: tepeye doğru daralan, hafif geriye yatık uzun külah
	_part(rig, &"head", [Vector2(5.2, -5.6), Vector2(4.4, -9.5), Vector2(3.1, -14.5), Vector2(1.5, -19.2),
		Vector2(0.0, -22.0), Vector2(-1.6, -22.6), Vector2(-2.9, -21.4), Vector2(-3.5, -17.0),
		Vector2(-4.4, -11.0), Vector2(-5.1, -5.6)], "body", 0)
	# Börk kanadı: arkadan sarkan kısa sivri dil
	_part(rig, &"flap", [Vector2(2.2, -1.6), Vector2(-1.4, 0.6), Vector2(-4.0, 4.4), Vector2(-5.6, 8.6),
		Vector2(-3.4, 7.4), Vector2(-1.2, 4.6), Vector2(2.0, 2.8)], "body", 0)
	# Kaftan eteği: önü kısa, arkaya doğru keskin çapraz kesik, sivri arka uç
	_part(rig, &"skirt", [Vector2(3.4, -0.6), Vector2(4.6, 3.8), Vector2(5.4, 7.4), Vector2(-10.6, 15.0),
		Vector2(-7.6, 9.6), Vector2(-5.4, 3.8), Vector2(-4.0, -0.6)], "body", 0)
	# Şal: düğüm + iki parçalı uzun uç (vurgu)
	_part(rig, &"sash", [Vector2(1.0, -1.8), Vector2(-1.8, -2.4), Vector2(-2.4, 1.4), Vector2(0.6, 1.6)], "accent", 0)
	_part(rig, &"sash", _ribbon(_SASH_SEG1, 3.0, 2.6, 0.8, false), "accent", 0)
	_part(rig, &"sash_tip", _ribbon(_SASH_SEG2, 2.6, 2.2, -0.9, true), "accent", 0)
	# Kollar
	for s in ["b", "f"]:
		_part(rig, StringName("upper_arm_" + s), [Vector2(-2.0, -1.2), Vector2(2.0, -1.2), Vector2(1.7, UPPER_ARM + 0.4),
			Vector2(-1.6, UPPER_ARM + 0.4)], "body", 0)
		_part(rig, StringName("lower_arm_" + s), [Vector2(-1.6, -0.4), Vector2(1.6, -0.4), Vector2(1.4, FORE_ARM),
			Vector2(-1.3, FORE_ARM)], "body", 0)
		_part(rig, (&"hand" if s == "f" else &"hand_b"), _circle(GRIP, 1.9, 8), "body", 1)
	# Kılıç (el yerel): kanonik şekil dinlenme yönüne döndürülür
	for shape in _sword_shapes():
		var pts := PackedVector2Array()
		for v in shape:
			pts.append((v as Vector2).rotated(deg_to_rad(SWORD_REST_DEG)) + GRIP)
		_part(rig, &"hand", pts, "body", 0)
	# Bacaklar: ince baldır, ucu kalkık çizme
	for s in ["b", "f"]:
		_part(rig, StringName("upper_leg_" + s), [Vector2(-2.1, -1.0), Vector2(2.1, -1.0), Vector2(1.8, THIGH + 0.4),
			Vector2(-1.7, THIGH + 0.4)], "body", 0)
		_part(rig, StringName("lower_leg_" + s), [Vector2(-1.7, -0.3), Vector2(1.7, -0.3), Vector2(1.6, SHIN + 0.6),
			Vector2(-1.7, SHIN + 0.6)], "body", 0)
		_part(rig, StringName("foot_" + s), [Vector2(-1.7, -1.6), Vector2(1.6, -1.6), Vector2(2.6, 0.3),
			Vector2(5.0, 0.9), Vector2(6.0, -0.3), Vector2(5.8, 1.5), Vector2(5.0, SOLE), Vector2(-1.9, SOLE)], "body", 0)


## Kılıç +x yönünde: kabza, balçak, kavisli ve ucu genişleyen (yelmanlı) namlu. Ağız +y, sırt -y.
static func _sword_shapes() -> Array:
	var grip := PackedVector2Array([Vector2(-3.6, 0.0), Vector2(-3.0, -1.3), Vector2(3.0, -1.0),
		Vector2(3.0, 1.0), Vector2(-3.0, 1.3)])
	var guard := PackedVector2Array([Vector2(3.0, -2.7), Vector2(4.7, -2.4), Vector2(4.7, 2.6), Vector2(3.0, 2.9)])
	var x0 := 4.6
	var bend := 5.5  ## uçtaki sırt yönü sapma (kavis)
	# s: namlu boyunca 0..1; e: ağız tarafı, p: sırt tarafı yarı genişlik
	var prof := [[0.0, 1.4, 1.2], [0.3, 1.2, 1.0], [0.55, 1.15, 0.9], [0.72, 1.4, 1.0],
		[0.8, 2.0, 1.6], [0.9, 1.6, 0.7]]
	var edge := PackedVector2Array()
	var spine := PackedVector2Array()
	for e in prof:
		var s: float = e[0]
		var c := Vector2(x0 + (SWORD_TIP - x0) * s, -bend * s * s)
		var t := Vector2(SWORD_TIP - x0, -2.0 * bend * s).normalized()
		var n := Vector2(-t.y, t.x)
		edge.append(c + n * float(e[1]))
		spine.append(c - n * float(e[2]))
	var blade := PackedVector2Array(edge)
	blade.append(Vector2(SWORD_TIP, -bend - 0.4))  # uç sırta doğru
	spine.reverse()
	blade.append_array(spine)
	return [grip, guard, blade]


# --- Klipler ------------------------------------------------------------------

## Koruma duruşu: hafif öne eğik, kılıç öne-yukarı, boş el geride denge tutar.
const GUARD := {
	"lean": 10.0, "hip": Vector2(0, 1.0), "head": 0.0,
	"arm": [62.0, 4.0, -24.0], "arm_b": [138.0, 112.0],
	"feet": [Vector2(7, 0), Vector2(-6, 0)],
	"skirt": 8.0, "sash": [10.0, 14.0], "flap": 0.0,
}


static func _add_base_clips(rig: RigDef, def: Dictionary) -> void:
	var breath := _with(GUARD, {"lean": 11.5, "hip": Vector2(0, 1.7), "arm": [64.0, 7.0, -21.0],
		"arm_b": [141.0, 116.0], "sash": [18.0, 26.0], "flap": 7.0, "skirt": 10.0})
	rig.clips[&"idle"] = _clip(AnimSelect.IDLE_PERIOD, true, [_key(0.0, GUARD), _key(0.5, breath), _key(1.0, GUARD)])

	# Koşu: ~22° öne eğik; temas (ayak yerde) ve geçiş (gövde yüksek) pozları, etek ve şal geride
	var run_a := {"lean": 22.0, "hip": Vector2(1, 1.6), "head": -6.0,
		"arm": [62.0, 18.0, -14.0], "arm_b": [100.0, 55.0],
		"feet": [Vector2(10, 0), Vector2(-12, -6)],
		"skirt": 40.0, "sash": [62.0, 14.0], "flap": 28.0}
	var pass_a := {"lean": 20.0, "hip": Vector2(1, -0.8), "head": -6.0,
		"arm": [68.0, 22.0, -10.0], "arm_b": [125.0, 85.0],
		"feet": [Vector2(1, 0), Vector2(-4, -10)],
		"skirt": 48.0, "sash": [70.0, 32.0], "flap": 36.0}
	var run_b := _with(run_a, {"arm": [72.0, 26.0, -6.0], "arm_b": [155.0, 120.0],
		"feet": [Vector2(-12, -6), Vector2(10, 0)], "sash": [66.0, 26.0]})
	var pass_b := _with(pass_a, {"arm": [66.0, 20.0, -12.0], "arm_b": [130.0, 90.0],
		"feet": [Vector2(-4, -10), Vector2(1, 0)], "sash": [74.0, 40.0]})
	rig.clips[&"run"] = _clip(RUN_STRIDE / (def.run_speed / Tuning.CHAR_SCALE), true, [_key(0.0, run_a, "linear"),
		_key(0.25, pass_a, "linear"), _key(0.5, run_b, "linear"), _key(0.75, pass_b, "linear"), _key(1.0, run_a, "linear")])

	# Zıplama: u 0 = kalkış (gergin), 1 = tepe (dizler toplanmış)
	var takeoff := {"lean": 12.0, "hip": Vector2(0, -1), "head": -4.0,
		"arm": [-20.0, -40.0, -70.0], "arm_b": [160.0, 150.0],
		"legs": [100.0, 100.0, 118.0, 125.0],
		"skirt": 22.0, "sash": [45.0, 20.0], "flap": 15.0}
	var apex := {"lean": 8.0, "hip": Vector2(0, -1), "head": 0.0,
		"arm": [20.0, -25.0, -55.0], "arm_b": [168.0, 140.0],
		"legs": [25.0, 110.0, 80.0, 150.0],
		"skirt": 30.0, "sash": [75.0, 40.0], "flap": 30.0}
	rig.clips[&"jump"] = _clip(0.4, false, [_key(0.0, takeoff), _key(1.0, apex, "out")])

	# Düşüş: kollar yukarı, etek ve şal yukarı savrulur
	var fall_a := {"lean": 6.0, "head": 0.0,
		"arm": [-10.0, -40.0, -65.0], "arm_b": [-150.0, -130.0],
		"legs": [55.0, 105.0, 100.0, 130.0],
		"skirt": 35.0, "sash": [95.0, 30.0], "flap": 40.0}
	var fall_b := _with(fall_a, {"arm": [-25.0, -55.0, -80.0], "arm_b": [-135.0, -115.0],
		"legs": [70.0, 95.0, 95.0, 115.0], "skirt": 65.0, "sash": [135.0, 35.0], "flap": 70.0})
	rig.clips[&"fall"] = _clip(0.5, false, [_key(0.0, fall_a), _key(1.0, fall_b, "linear")])

	# Dash: gövde neredeyse yatay, arka bacak gergin geride, kılıç geride
	var dash_a := {"lean": 58.0, "hip": Vector2(2, 3.5), "head": 42.0,
		"arm": [150.0, 168.0, 172.0], "arm_b": [140.0, 165.0],
		"legs": [35.0, 100.0, 160.0, 168.0],
		"skirt": 85.0, "sash": [95.0, 10.0], "flap": 40.0}
	var dash_b := _with(dash_a, {"lean": 52.0, "sash": [100.0, 25.0], "skirt": 80.0})
	rig.clips[&"dash"] = _clip(Tuning.DASH_TIME, false, [_key(0.0, dash_a, "out"), _key(1.0, dash_b, "linear")])


## Saldırı klipleri. Her evre 0..1 normalize; uzunluklar CharacterDefs süreleri (önizleme için).
## Hazırlık: korumadan hazırlık pozuna hızla gidip tutar. Vuruş: ilk yarıda yayın çoğu süpürülür.
## Toparlanma: kısa bir yerleşme pozu, sonra koruma.
static func _add_attack_clips(rig: RigDef, def: Dictionary) -> void:
	var w: float = def.combo1_windup
	var a: float = def.combo1_active
	var r: float = def.combo1_recovery

	# Kombo 1 — yatay kesik: kılıç başın arkasında yatay geride (gövde sıkışık); tepeden öne savrulur,
	# kol ve kılıç omuz hizasında tam uzanır. Üst kol -195 = geri, korumadan yukarıdan dolaşarak varır.
	var c1_w := {"lean": -6.0, "hip": Vector2(-1.5, 2.2), "head": -4.0,
		"arm": [-195.0, -110.0, -170.0], "arm_b": [60.0, 20.0],
		"feet": [Vector2(7, 0), Vector2(-7, 0)],
		"skirt": 0.0, "sash": [12.0, 8.0], "flap": 4.0}
	var c1_m := {"lean": 14.0, "hip": Vector2(1, 2.0), "head": 0.0,
		"arm": [-55.0, -48.0, -60.0], "arm_b": [120.0, 140.0],
		"feet": [Vector2(10, 0), Vector2(-8, 0)],
		"skirt": 18.0, "sash": [30.0, 15.0], "flap": 12.0}
	var c1_a := {"lean": 22.0, "hip": Vector2(4, 1.0), "head": 4.0,
		"arm": [-3.0, 2.0, 8.0], "arm_b": [160.0, 175.0],
		"feet": [Vector2(13, 0), Vector2(-8, 0)],
		"skirt": 32.0, "sash": [55.0, 25.0], "flap": 25.0}
	var c1_r := _with(c1_a, {"lean": 20.0, "hip": Vector2(3, 2.0), "arm": [8.0, 14.0, 34.0],
		"arm_b": [150.0, 150.0], "skirt": 20.0, "sash": [40.0, 30.0]})
	_attack(rig, "combo1", [w, a, r], c1_w, 0.45, c1_m, c1_a, c1_r)

	# Kombo 2 — ters (yükselen) kesik: kılıç aşağıda geride, alttan öne-yukarı süpürür
	var c2_w := {"lean": 18.0, "hip": Vector2(-1, 3.2), "head": 6.0,
		"arm": [118.0, 150.0, -198.0], "arm_b": [40.0, 10.0],
		"feet": [Vector2(8, 0), Vector2(-8, 0)],
		"skirt": 4.0, "sash": [18.0, 10.0], "flap": 6.0}
	var c2_m := {"lean": 12.0, "hip": Vector2(1, 1.5), "head": 0.0,
		"arm": [30.0, 10.0, -342.0], "arm_b": [110.0, 120.0],
		"feet": [Vector2(10, 0), Vector2(-8, 0)],
		"skirt": 14.0, "sash": [30.0, 18.0], "flap": 10.0}
	var c2_a := {"lean": 3.0, "hip": Vector2(2, -1.2), "head": -10.0,
		"arm": [-48.0, -56.0, -408.0], "arm_b": [150.0, 160.0],
		"feet": [Vector2(10, 0), Vector2(-7, -1)],
		"skirt": 22.0, "sash": [42.0, 22.0], "flap": 10.0}
	var c2_r := _with(c2_a, {"lean": 6.0, "hip": Vector2(0, 0.5), "head": -4.0,
		"arm": [-30.0, -36.0, -405.0], "arm_b": [145.0, 130.0]})
	_attack(rig, "combo2", [w, a, r], c2_w, 0.4, c2_m, c2_a, c2_r)

	# Kombo 3 — tepeden bitiş: kılıç baş üstünde, çömelme; öne adımla aşağı çapraz güçlü yay
	var c3_w := {"lean": -14.0, "hip": Vector2(-2, 4.0), "head": -10.0,
		"arm": [-112.0, -95.0, -122.0], "arm_b": [-65.0, -85.0],
		"feet": [Vector2(8, 0), Vector2(-8, 0)],
		"skirt": -4.0, "sash": [10.0, 5.0], "flap": 18.0}
	var c3_m := {"lean": 14.0, "hip": Vector2(2, 3.5), "head": 0.0,
		"arm": [-62.0, -42.0, -32.0], "arm_b": [60.0, 80.0],
		"feet": [Vector2(13, 0), Vector2(-9, 0)],
		"skirt": 16.0, "sash": [30.0, 15.0], "flap": 10.0}
	var c3_a := {"lean": 40.0, "hip": Vector2(5, 6.0), "head": 14.0,
		"arm": [0.0, 10.0, 33.0], "arm_b": [165.0, 170.0],
		"feet": [Vector2(17, 0), Vector2(-11, 0)],
		"skirt": 40.0, "sash": [65.0, 30.0], "flap": 30.0}
	var c3_r := {"lean": 28.0, "hip": Vector2(4, 7.5), "head": 8.0,
		"arm": [45.0, 50.0, 18.0], "arm_b": [150.0, 140.0],
		"feet": [Vector2(15, 0), Vector2(-9, 0)],
		"skirt": 25.0, "sash": [40.0, 35.0], "flap": 15.0}
	_attack(rig, "combo3", [w, a, r], c3_w, 0.4, c3_m, c3_a, c3_r)

	# Atılma — alçak çömelme, kılıç geride; vuruşta gövde ok gibi yatay, kılıç düz ileri
	var lw: float = def.lunge_windup
	var la: float = def.lunge_time
	var lr: float = def.lunge_recovery
	var l_w := {"lean": 30.0, "hip": Vector2(-5, 8.0), "head": -6.0,
		"arm": [130.0, 165.0, -190.0], "arm_b": [-5.0, -10.0],
		"feet": [Vector2(11, 0), Vector2(-9, 0)],
		"skirt": 12.0, "sash": [28.0, 15.0], "flap": 10.0}
	var l_a := {"lean": 52.0, "hip": Vector2(6, 4.0), "head": 42.0,
		"arm": [-3.0, -1.0, -362.0], "arm_b": [175.0, 180.0],
		"feet": [Vector2(18, 0), Vector2(-15, -2)],
		"skirt": 72.0, "sash": [92.0, 18.0], "flap": 35.0}
	var l_a2 := _with(l_a, {"lean": 50.0, "sash": [96.0, 34.0], "skirt": 76.0, "flap": 42.0})
	var l_r := {"lean": 16.0, "hip": Vector2(3, 5.5), "head": 4.0,
		"arm": [50.0, 55.0, -332.0], "arm_b": [150.0, 150.0],
		"feet": [Vector2(14, 0), Vector2(-8, 0)],
		"skirt": 4.0, "sash": [40.0, 55.0], "flap": 20.0}
	# Atılmada kılıç arkadan alttan öne gelir; vuruş boyunca ok pozu tutulur
	_attack(rig, "lunge", [lw, la, lr], l_w, 0.18, l_a, l_a2, l_r, "linear")


## Üç evre klibi kurar: hazırlık (koruma -> windup, hızla varıp tutar), vuruş (windup -> mid -> strike),
## toparlanma (strike -> settle -> koruma). Kılıç açıları, ara değerlemenin istenen yönde süpürmesi için seçilir
## (artan = saat yönü: geriden tepeden öne; azalan = alttan yukarı). Uzun kılıç yere gömülmesin diye
## alçak hazırlıklara kılıç tepeden ve arkadan dolaşarak gider.
static func _attack(rig: RigDef, anim: String, durs: Array, windup: Dictionary, mid_t: float, mid: Dictionary,
		strike: Dictionary, settle: Dictionary, strike_ease := "out") -> void:
	rig.clips[StringName(anim + "_windup")] = _clip(durs[0] * Tuning.ATTACK_TIME_SCALE, false,
		[_key(0.0, GUARD), _key(0.6, windup, "out"), _key(1.0, windup)])
	rig.clips[StringName(anim + "_active")] = _clip(durs[1] * Tuning.ATTACK_TIME_SCALE, false,
		[_key(0.0, windup), _key(mid_t, mid, "out"), _key(1.0, strike, strike_ease)])
	# Koruma pozu, kılıç açısı yerleşme pozuna en yakın tur katına kaydırılarak (görünüş aynı, geri sarma yok)
	var turn := roundf((float(settle.arm[2]) - float(GUARD.arm[2])) / 360.0) * 360.0
	var guard_end := _with(GUARD, {"arm": [GUARD.arm[0], GUARD.arm[1], float(GUARD.arm[2]) + turn]})
	rig.clips[StringName(anim + "_recovery")] = _clip(durs[2] * Tuning.ATTACK_TIME_SCALE, false,
		[_key(0.0, strike), _key(0.35, settle, "out"), _key(1.0, guard_end, "inout")])


# --- Poz çevirici -------------------------------------------------------------

## Dünya açılı poz tanımını kemik dönüşlerine çevirir. Tanım anahtarları:
##   lean: gövde öne eğimi; hip: bel kayması (Vector2); head: baş eğimi
##   arm: [üst kol, ön kol, kılıç] yönleri; arm_b: [üst kol, ön kol] yönleri
##   feet: [ön, arka] taban ortası hedefi (yerde IK, taban düz) ya da legs: [ön uyluk, ön baldır, arka uyluk, arka baldır] yönleri
##   skirt, flap: dinlenmeden dönüş (+ = geriye); sash: [kök, uç] dönüş
static func _pose(s: Dictionary) -> Dictionary:
	var lean: float = s.get("lean", 0.0)
	var hip: Vector2 = s.get("hip", Vector2.ZERO)
	var p := {}
	p[&"hip"] = {"rot": 0.0, "off": hip}
	p[&"torso"] = lean
	p[&"head"] = float(s.get("head", 0.0)) - lean
	var arm: Array = s.get("arm", GUARD.arm)
	p[&"upper_arm_f"] = float(arm[0]) - 90.0 - lean
	p[&"lower_arm_f"] = float(arm[1]) - float(arm[0])
	p[&"hand"] = float(arm[2]) - float(arm[1]) - _SWORD_REL
	var arm_b: Array = s.get("arm_b", GUARD.arm_b)
	p[&"upper_arm_b"] = float(arm_b[0]) - 90.0 - lean
	p[&"lower_arm_b"] = float(arm_b[1]) - float(arm_b[0])
	var legs: Array
	var planted := not s.has("legs")
	if planted:
		var feet: Array = s.get("feet", GUARD.feet)
		legs = _leg_ik(hip, LEG_ATTACH, feet[0]) + _leg_ik(hip, -LEG_ATTACH, feet[1])
	else:
		legs = s.legs
	p[&"upper_leg_f"] = float(legs[0]) - 90.0
	p[&"lower_leg_f"] = float(legs[1]) - float(legs[0])
	p[&"upper_leg_b"] = float(legs[2]) - 90.0
	p[&"lower_leg_b"] = float(legs[3]) - float(legs[2])
	# Yerdeki ayak tabanı düz kalır; kalkık ayakta çizme baldırı izler.
	var feet_on: Array = s.get("feet", GUARD.feet) if planted else [Vector2(0, -1), Vector2(0, -1)]
	p[&"foot_f"] = 90.0 - float(legs[1]) if (feet_on[0] as Vector2).y > -0.5 else 0.0
	p[&"foot_b"] = 90.0 - float(legs[3]) if (feet_on[1] as Vector2).y > -0.5 else 0.0
	p[&"skirt"] = float(s.get("skirt", 0.0))
	var sash: Array = s.get("sash", [0.0, 0.0])
	p[&"sash"] = float(sash[0])
	p[&"sash_tip"] = float(sash[1])
	p[&"flap"] = float(s.get("flap", 0.0))
	return p


## İki kemikli bacak: kalça ekleminden düz tabanlı ayağın bileğine; diz öne bükülür. [uyluk, baldır] dünya yönü.
static func _leg_ik(hip_off: Vector2, side_x: float, foot: Vector2) -> Array:
	var joint := Vector2(side_x, HIP_Y + LEG_ATTACH) + hip_off
	var d := foot - Vector2(0, SOLE) - joint
	var dist := clampf(d.length(), 1.0, THIGH + SHIN - 0.01)
	var base := d.angle()
	var c := clampf((THIGH * THIGH + dist * dist - SHIN * SHIN) / (2.0 * THIGH * dist), -1.0, 1.0)
	var thigh := base - acos(c)
	var knee := joint + Vector2.from_angle(thigh) * THIGH
	var shin := (joint + d.normalized() * dist - knee).angle()
	return [rad_to_deg(thigh), rad_to_deg(shin)]


static func _with(base: Dictionary, over: Dictionary) -> Dictionary:
	var d := base.duplicate()
	d.merge(over, true)
	return d


# --- Yardımcılar --------------------------------------------------------------

static func _bone(rig: RigDef, n: StringName, parent: StringName, pos: Vector2, z: int) -> void:
	rig.bones.append({"name": n, "parent": parent, "pos": pos, "z": z})


static func _part(rig: RigDef, bone: StringName, pts, color: String, z: int) -> void:
	rig.parts.append({"bone": bone, "points": PackedVector2Array(pts), "color": color, "z": z})


## Anahtar; spec dünya açılı poz tanımı (_pose).
static func _key(t: float, spec: Dictionary, ease_mode := "inout") -> Dictionary:
	return {"t": t, "pose": _pose(spec), "ease": ease_mode}


static func _clip(length: float, loop: bool, keys: Array) -> AnimClip:
	var c := AnimClip.new()
	c.length = length
	c.loop = loop
	c.keys = keys
	return c


## Kökten "to"ya hafif kavisli (bow: yanal sapma) kumaş şerit; forked: ucu çatallı.
static func _ribbon(to: Vector2, w0: float, w1: float, bow: float, forked: bool) -> PackedVector2Array:
	var dir := to.normalized()
	var n := dir.orthogonal()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 4:
		var t := i / 3.0
		var c := to * t + n * bow * 4.0 * t * (1.0 - t)
		var w := lerpf(w0, w1, t) * 0.5
		left.append(c + n * w)
		right.append(c - n * w)
	var pts := PackedVector2Array(left)
	if forked:
		pts.append(to + dir * 1.8 + n * w1 * 0.6)
		pts.append(to + dir * 0.3)
		pts.append(to + dir * 2.8 - n * w1 * 0.4)
	right.reverse()
	pts.append_array(right)
	return pts


static func _circle(c: Vector2, r: float, seg: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in seg:
		pts.append(c + Vector2.from_angle(TAU * i / seg) * r)
	return pts
