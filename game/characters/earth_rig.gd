class_name EarthRig
extends RefCounted
## Toprakçı: alçak, geniş trapez silüet; omuzları sivri, yere doğru genişleyen kepenek (keçe pelerin),
## başta peribacası şapkası gibi yassı, geniş, hafif eğik taş başlık, aşırı büyük yuvarlak taş yumruklar,
## göğüs ortasında küçük açık taş göz (vurgu). Sağa bakar; köken ayak ortası.
## Pozlar DÜNYA açılarıyla yazılır (derece; 0 = ileri, 90 = aşağı, -90 = yukarı, 180 = geri),
## _pose() bunları kemik başına göreli dönüşe çevirir. Bacaklar yerde ayak hedefiyle (iki kemik IK).

const HIP_Y := -13.0  ## bel (kalça kemiği) yüksekliği
const NECK := Vector2(1.5, -19.0)  ## gövde yerel boyun dibi
const CLOAK_PIVOT := Vector2(0, -12.0)  ## gövde yerel kepenek askısı (omuz hattının altı)
const SHOULDER_F := Vector2(6.0, -16.0)  ## gövde yerel ön omuz
const SHOULDER_B := Vector2(-5.0, -16.0)  ## gövde yerel arka omuz
const UPPER_ARM := 8.0
const FORE_ARM := 7.0
const FIST_R := 4.6  ## yumruk yarıçapı (baş kadar iri)
const GRIP := Vector2(0, 3.0)  ## yumruk ortası (el yerel)
const THIGH := 6.0
const SHIN := 4.0  ## dizden bileğe
const SOLE := 2.0  ## bilekten taban çizgisine
const LEG_X := 3.5  ## bacakların bel ortasından yana uzaklığı
const LEG_DROP := 1.0  ## bacakların belden aşağı kayması
const CAP_Y := -7.5  ## baş yerel taş başlık oturağı
const CAP_TILT := -7.0  ## taş başlığın dinlenme eğimi (derece; eksi = önü yukarı)
const STONE_OUT := Vector2(0, 6.5)  ## taş bloğun tutulduğundaki yeri (el yerel, yumruğun dışında)
const RUN_STRIDE := 96.0  ## koşu döngüsü başına yol (piksel; iki ağır adım)


static func build() -> RigDef:
	var rig := RigDef.new()
	var def := CharacterDefs.get_def(&"earth")
	rig.body_size = def.body_size
	rig.attack_anims.assign(CharacterRigs.ATTACK_ANIMS[&"earth"])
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
	_bone(rig, &"cloak", &"torso", CLOAK_PIVOT, 0)  # kepenek
	_bone(rig, &"head", &"torso", NECK, 1)
	_bone(rig, &"cap", &"head", Vector2(0, CAP_Y), 0)  # taş başlık
	_bone(rig, &"upper_arm_b", &"torso", SHOULDER_B, -3)
	_bone(rig, &"lower_arm_b", &"upper_arm_b", Vector2(0, UPPER_ARM), 0)
	_bone(rig, &"hand_b", &"lower_arm_b", Vector2(0, FORE_ARM), 0)
	_bone(rig, &"upper_leg_b", &"hip", Vector2(-LEG_X, LEG_DROP), -2)
	_bone(rig, &"lower_leg_b", &"upper_leg_b", Vector2(0, THIGH), 0)
	_bone(rig, &"foot_b", &"lower_leg_b", Vector2(0, SHIN), 0)
	_bone(rig, &"upper_leg_f", &"hip", Vector2(LEG_X, LEG_DROP), -1)
	_bone(rig, &"lower_leg_f", &"upper_leg_f", Vector2(0, THIGH), 0)
	_bone(rig, &"foot_f", &"lower_leg_f", Vector2(0, SHIN), 0)
	_bone(rig, &"upper_arm_f", &"torso", SHOULDER_F, 4)
	_bone(rig, &"lower_arm_f", &"upper_arm_f", Vector2(0, UPPER_ARM), 0)
	_bone(rig, &"hand", &"lower_arm_f", Vector2(0, FORE_ARM), 0)  # fırlatan el
	_bone(rig, &"stone", &"hand", GRIP, -1)  # koparılan taş blok: dinlenmede yumruğun içinde gizli


# --- Parçalar (düz çokgenler) -------------------------------------------------

static func _add_parts(rig: RigDef) -> void:
	# Gövde: kepeneğin altında kalan tıknaz beden (bacak kökünü örter)
	_part(rig, &"torso", [Vector2(-7.5, 2.5), Vector2(7.5, 2.5), Vector2(8.5, -8.0), Vector2(7.5, -17.0),
		Vector2(-7.0, -17.0), Vector2(-8.5, -8.0)], "body", 0)
	# Kepenek: sivri keçe omuzlar, önü açık ve kısa, arkası yere doğru genişleyen çan; arka etekte keçe çentiği
	_part(rig, &"cloak", [Vector2(7.5, -6.6), Vector2(12.8, -7.0), Vector2(11.2, -3.6), Vector2(11.8, 3.0),
		Vector2(12.6, 10.0), Vector2(13.6, 16.4), Vector2(9.0, 16.8), Vector2(2.0, 17.6), Vector2(-5.0, 18.0),
		Vector2(-9.5, 18.6), Vector2(-11.0, 16.8), Vector2(-13.5, 19.0), Vector2(-22.0, 19.6), Vector2(-18.4, 12.0),
		Vector2(-14.6, 3.0), Vector2(-13.4, -2.8), Vector2(-15.0, -7.4), Vector2(-9.0, -6.8),
		Vector2(-3.5, -7.8), Vector2(2.5, -8.0)], "body", 0)
	# Taş göz: göğüs ortasında küçük, yontulmuş açık taş (vurgu)
	_part(rig, &"torso", [Vector2(2.6, -12.6), Vector2(4.4, -11.4), Vector2(4.6, -9.4), Vector2(2.8, -7.8),
		Vector2(1.0, -9.0), Vector2(0.8, -11.2)], "accent", 2)
	# Baş: profil; geniş burun, kısa küt sakal
	_part(rig, &"head", [Vector2(-3.4, 1.6), Vector2(2.2, 1.6), Vector2(4.6, 0.8), Vector2(5.4, -1.6),
		Vector2(4.7, -3.0), Vector2(6.0, -4.4), Vector2(4.9, -5.4), Vector2(4.8, -8.2), Vector2(-4.2, -8.2),
		Vector2(-4.8, -4.2), Vector2(-3.8, -1.0)], "body", 0)
	# Taş başlık: altı düz, sırtı basık kubbe, kenarları sarkık; hafif eğik oturur
	var cap := [Vector2(11.8, 0.2), Vector2(12.8, -1.8), Vector2(11.6, -4.0), Vector2(6.4, -5.6),
		Vector2(0.5, -6.2), Vector2(-4.0, -6.0), Vector2(-5.2, -5.2), Vector2(-8.4, -5.0), Vector2(-12.2, -3.6),
		Vector2(-13.2, -1.6), Vector2(-12.4, 0.4), Vector2(-7.0, 1.0), Vector2(0.0, 1.4), Vector2(7.0, 1.0)]
	var tilted := PackedVector2Array()
	for v in cap:
		tilted.append((v as Vector2).rotated(deg_to_rad(CAP_TILT)))
	_part(rig, &"cap", tilted, "body", 0)
	# Kollar: kalın keçe kollu, aşırı büyük yontma taş yumruklar
	for s in ["b", "f"]:
		_part(rig, StringName("upper_arm_" + s), [Vector2(-3.0, -1.8), Vector2(3.0, -1.8), Vector2(2.7, UPPER_ARM + 0.5),
			Vector2(-2.5, UPPER_ARM + 0.5)], "body", 0)
		_part(rig, StringName("lower_arm_" + s), [Vector2(-2.4, -0.4), Vector2(2.4, -0.4), Vector2(2.3, FORE_ARM),
			Vector2(-2.3, FORE_ARM)], "body", 0)
		_part(rig, (&"hand" if s == "f" else &"hand_b"), _stone(GRIP, FIST_R), "body", 1)
	# Taş blok: küçük T biçimli (Göbeklitepe esinli) açık taş; yumruktan küçük, poz kaydırınca görünür
	_part(rig, &"stone", [Vector2(-3.3, -2.4), Vector2(3.3, -2.4), Vector2(3.3, -0.5), Vector2(1.5, -0.5),
		Vector2(1.5, 2.7), Vector2(-1.5, 2.7), Vector2(-1.5, -0.5), Vector2(-3.3, -0.5)], "light", 0)
	# Bacaklar: bol şalvarlı kısa uyluk, kalın baldır, küt çizme
	for s in ["b", "f"]:
		_part(rig, StringName("upper_leg_" + s), [Vector2(-3.4, -1.5), Vector2(3.4, -1.5), Vector2(3.8, THIGH * 0.6),
			Vector2(2.8, THIGH + 0.6), Vector2(-2.8, THIGH + 0.6), Vector2(-3.8, THIGH * 0.5)], "body", 0)
		_part(rig, StringName("lower_leg_" + s), [Vector2(-2.7, -0.5), Vector2(2.7, -0.5), Vector2(2.5, SHIN + 0.6),
			Vector2(-2.5, SHIN + 0.6)], "body", 0)
		_part(rig, StringName("foot_" + s), [Vector2(-2.8, -1.4), Vector2(2.6, -1.4), Vector2(3.8, 0.2),
			Vector2(5.6, 0.8), Vector2(6.0, SOLE), Vector2(-3.2, SOLE)], "body", 0)


## Yontma taş: hafif düzensiz yarıçaplı çokgen.
static func _stone(c: Vector2, r: float) -> PackedVector2Array:
	var k := [1.0, 0.93, 1.02, 0.95, 1.0, 0.9, 1.03, 0.94, 0.98, 0.92]
	var pts := PackedVector2Array()
	for i in k.size():
		pts.append(c + Vector2.from_angle(TAU * (i + 0.3) / k.size()) * r * float(k[i]))
	return pts


# --- Klipler ------------------------------------------------------------------

## Ağır duruş: ayaklar geniş açık, bel aşağıda, yumruklar gövdenin önünde ve arkasında sarkık.
const GUARD := {
	"lean": 5.0, "hip": Vector2(0, 2.5), "head": 0.0,
	"arm": [64.0, 30.0], "arm_b": [114.0, 138.0],
	"feet": [Vector2(9, 0), Vector2(-9, 0)],
	"cloak": 4.0, "cap": 0.0,
}


static func _add_base_clips(rig: RigDef, def: Dictionary) -> void:
	# Bekleme: ağır, yavaş nefes — göğüs kalkar, omuzlar açılır, sonra çöker
	var breath := _with(GUARD, {"lean": 1.5, "hip": Vector2(0, 1.5), "head": -3.0,
		"arm": [58.0, 22.0], "arm_b": [118.0, 146.0], "cloak": 2.0, "cap": -1.5})
	rig.clips[&"idle"] = _clip(AnimSelect.IDLE_PERIOD, true, [_key(0.0, GUARD), _key(0.45, breath),
		_key(0.6, breath), _key(1.0, GUARD)])

	# Koşu: ağır tepinen adımlar; temasta bel çöker (az iniş-çıkış), yumruklar iri yaylarla sallanır
	var run_a := {"lean": 12.0, "hip": Vector2(1, 4.0), "head": 4.0,
		"arm": [32.0, -8.0], "arm_b": [160.0, 172.0],
		"feet": [Vector2(10, 0), Vector2(-10, -4)],
		"cloak": 9.0, "cap": 3.0}
	var pass_a := {"lean": 10.0, "hip": Vector2(1, 2.4), "head": 1.0,
		"arm": [60.0, 30.0], "arm_b": [135.0, 150.0],
		"feet": [Vector2(0, 0), Vector2(-3, -7)],
		"cloak": 13.0, "cap": -2.0}
	var run_b := _with(run_a, {"arm": [82.0, 45.0], "arm_b": [125.0, 115.0],
		"feet": [Vector2(-10, -4), Vector2(10, 0)]})
	var pass_b := _with(pass_a, {"arm": [55.0, 15.0], "arm_b": [145.0, 155.0],
		"feet": [Vector2(-3, -7), Vector2(0, 0)]})
	rig.clips[&"run"] = _clip(RUN_STRIDE / (def.run_speed / Tuning.CHAR_SCALE), true, [_key(0.0, run_a, "linear"),
		_key(0.25, pass_a, "linear"), _key(0.5, run_b, "linear"), _key(0.75, pass_b, "linear"), _key(1.0, run_a, "linear")])

	# Zıplama: u 0 = ağır itiş (bacaklar gergin, kollar yukarı savrulur), 1 = tepe (dizler toplanmış)
	var takeoff := {"lean": 4.0, "hip": Vector2(0, -0.5), "head": -8.0,
		"arm": [-55.0, -80.0], "arm_b": [-120.0, -105.0],
		"legs": [96.0, 92.0, 106.0, 100.0],
		"cloak": 8.0, "cap": 6.0}
	var apex := {"lean": 6.0, "hip": Vector2(0, 0), "head": 0.0,
		"arm": [20.0, -10.0], "arm_b": [160.0, 185.0],
		"legs": [35.0, 105.0, 115.0, 125.0],
		"cloak": -4.0, "cap": -3.0}
	rig.clips[&"jump"] = _clip(0.4, false, [_key(0.0, takeoff), _key(1.0, apex, "out")])

	# Düşüş: yumruklar yanlara açılır, kepenek eteği yukarı savrulur
	var fall_a := {"lean": 2.0, "head": -2.0,
		"arm": [-20.0, -50.0], "arm_b": [-150.0, -130.0],
		"legs": [70.0, 100.0, 108.0, 100.0],
		"cloak": 18.0, "cap": -5.0}
	var fall_b := _with(fall_a, {"arm": [-35.0, -65.0], "arm_b": [-140.0, -115.0],
		"legs": [78.0, 95.0, 100.0, 92.0], "cloak": 30.0, "cap": -9.0})
	rig.clips[&"fall"] = _clip(0.5, false, [_key(0.0, fall_a), _key(1.0, fall_b, "linear")])

	# Dash: alçak omuz hücumu — gövde öne yatık, baş gömülü, ön yumruk göğüs önünde kalkan gibi,
	# arka kol geride, kepenek geriye uçar
	var dash_a := {"lean": 38.0, "hip": Vector2(3, 1.5), "head": 24.0,
		"arm": [100.0, -35.0], "arm_b": [160.0, 175.0],
		"legs": [45.0, 100.0, 140.0, 145.0],
		"cloak": 54.0, "cap": 10.0}
	var dash_b := _with(dash_a, {"lean": 34.0, "cloak": 50.0, "cap": 6.0})
	rig.clips[&"dash"] = _clip(Tuning.DASH_TIME, false, [_key(0.0, dash_a, "out"), _key(1.0, dash_b, "linear")])


## Saldırı klipleri. Her evre 0..1 normalize; uzunluklar CharacterDefs süreleri (önizleme için).
## Vuruş evresi süresiz (anında): seçici onu u = 1'de, yani son pozunda gösterir.
static func _add_attack_clips(rig: RigDef, def: Dictionary) -> void:
	# Kaya — hazırlık: çömelip ön el yere uzanır, bloğu yerden koparır; sonra baş arkasına kaldırır (blok elde görünür).
	# Vuruş: kol tam uzanmış öne fırlatma. Toparlanma: kol çaprazlama aşağı savrulur, ağır duruşa döner.
	var r_tear := {"lean": 28.0, "hip": Vector2(-1, 7.0), "head": 22.0,
		"arm": [48.0, 72.0], "arm_b": [150.0, 130.0],
		"feet": [Vector2(10, 0), Vector2(-10, 0)],
		"cloak": 22.0, "cap": 5.0}
	var r_cock := {"lean": -22.0, "hip": Vector2(-3, 3.0), "head": -4.0,
		"arm": [-150.0, -165.0], "arm_b": [-10.0, -20.0],
		"feet": [Vector2(10, 0), Vector2(-10, 0)],
		"cloak": -6.0, "cap": -5.0, "stone": STONE_OUT}
	var r_throw := {"lean": 24.0, "hip": Vector2(4, 4.0), "head": 6.0,
		"arm": [-8.0, -6.0], "arm_b": [155.0, 170.0],
		"feet": [Vector2(14, 0), Vector2(-9, 0)],
		"cloak": 26.0, "cap": 7.0}
	var r_follow := {"lean": 30.0, "hip": Vector2(4, 5.5), "head": 10.0,
		"arm": [52.0, 48.0], "arm_b": [140.0, 150.0],
		"feet": [Vector2(14, 0), Vector2(-9, 0)],
		"cloak": 28.0, "cap": 3.0}
	_attack(rig, "rock", [def.rock_windup, def.rock_active, def.rock_recovery],
		[_key(0.0, GUARD), _key(0.4, r_tear, "out"), _key(0.6, r_tear), _key(1.0, r_cock, "inout")],
		[_key(0.0, r_cock), _key(1.0, r_throw, "out")],
		[_key(0.0, r_throw), _key(0.4, r_follow, "out"), _key(1.0, GUARD, "inout")])

	# Duvar — hazırlık: gövde dikilir, iki yumruk baş üstüne kalkar. Vuruş: yere çakılır.
	# Toparlanma başı: derin çömelme, iki yumruk yerde; sonra ağır duruşa kalkar.
	var w_raise := {"lean": -10.0, "hip": Vector2(-1, 0.5), "head": -14.0,
		"arm": [-62.0, -88.0], "arm_b": [-78.0, -96.0],
		"feet": [Vector2(9, 0), Vector2(-9, 0)],
		"cloak": -5.0, "cap": -6.0}
	var w_slam := {"lean": 30.0, "hip": Vector2(2, 9.0), "head": 22.0,
		"arm": [72.0, 88.0], "arm_b": [42.0, 72.0],
		"feet": [Vector2(12, 0), Vector2(-11, 0)],
		"cloak": 16.0, "cap": 9.0}
	var w_settle := _with(w_slam, {"lean": 26.0, "hip": Vector2(2, 8.0), "cloak": 10.0, "cap": 4.0})
	_attack(rig, "wall", [def.wall_windup, def.wall_active, def.wall_recovery],
		[_key(0.0, GUARD), _key(0.55, w_raise, "out"), _key(1.0, w_raise)],
		[_key(0.0, w_raise), _key(1.0, w_slam, "in")],
		[_key(0.0, w_slam), _key(0.4, w_settle, "out"), _key(1.0, GUARD, "inout")])


## Üç evre klibi: anahtar dizileri hazır (_key) verilir.
static func _attack(rig: RigDef, anim: String, durs: Array, windup: Array, active: Array, recovery: Array) -> void:
	rig.clips[StringName(anim + "_windup")] = _clip(float(durs[0]) * Tuning.ATTACK_TIME_SCALE, false, windup)
	rig.clips[StringName(anim + "_active")] = _clip(float(durs[1]) * Tuning.ATTACK_TIME_SCALE, false, active)
	rig.clips[StringName(anim + "_recovery")] = _clip(float(durs[2]) * Tuning.ATTACK_TIME_SCALE, false, recovery)


# --- Poz çevirici -------------------------------------------------------------

## Dünya açılı poz tanımını kemik dönüşlerine çevirir. Tanım anahtarları:
##   lean: gövde öne eğimi; hip: bel kayması (Vector2); head: baş eğimi
##   arm: [üst kol, ön kol] yönleri (fırlatan el); arm_b: [üst kol, ön kol] yönleri
##   feet: [ön, arka] taban ortası hedefi (yerde IK, taban düz) ya da legs: [ön uyluk, ön baldır, arka uyluk, arka baldır] yönleri
##   cloak: kepeneğin dünya eğimi (0 = dik sarkar, + = etek geriye); cap: başlığın başa göre ek eğimi
##   stone: taş bloğun yumruktan kayması (el yerel; yok = yumruğun içinde gizli)
static func _pose(s: Dictionary) -> Dictionary:
	var lean: float = s.get("lean", 0.0)
	var hip: Vector2 = s.get("hip", Vector2.ZERO)
	var p := {}
	p[&"hip"] = {"rot": 0.0, "off": hip}
	p[&"torso"] = lean
	p[&"head"] = float(s.get("head", 0.0)) - lean
	p[&"cap"] = float(s.get("cap", 0.0))
	p[&"cloak"] = float(s.get("cloak", 0.0)) - lean
	p[&"stone"] = {"rot": 0.0, "off": s.get("stone", Vector2.ZERO)}
	var arm: Array = s.get("arm", GUARD.arm)
	p[&"upper_arm_f"] = float(arm[0]) - 90.0 - lean
	p[&"lower_arm_f"] = float(arm[1]) - float(arm[0])
	var arm_b: Array = s.get("arm_b", GUARD.arm_b)
	p[&"upper_arm_b"] = float(arm_b[0]) - 90.0 - lean
	p[&"lower_arm_b"] = float(arm_b[1]) - float(arm_b[0])
	var legs: Array
	var planted := not s.has("legs")
	if planted:
		var feet: Array = s.get("feet", GUARD.feet)
		legs = _leg_ik(hip, LEG_X, feet[0]) + _leg_ik(hip, -LEG_X, feet[1])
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
	return p


## İki kemikli bacak: kalça ekleminden düz tabanlı ayağın bileğine; diz öne bükülür. [uyluk, baldır] dünya yönü.
static func _leg_ik(hip_off: Vector2, side_x: float, foot: Vector2) -> Array:
	var joint := Vector2(side_x, HIP_Y + LEG_DROP) + hip_off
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


## Anahtar; dünya açılı poz tanımı (_pose).
static func _key(t: float, spec: Dictionary, ease_mode := "inout") -> Dictionary:
	return {"t": t, "pose": _pose(spec), "ease": ease_mode}


static func _clip(length: float, loop: bool, keys: Array) -> AnimClip:
	var c := AnimClip.new()
	c.length = length
	c.loop = loop
	c.keys = keys
	return c
