class_name ChainRig
extends RefCounted
## Zincirci: dikey, ince ve uzun silüet; uzun bacaklar, hafif geriye yaslı üst gövde, dar sarık (arkada
## kısa sarık ucu), omzu aşan zincir halkası (vurgu), belden sarkan S kıvrımlı halkalı zincir kuyruğu.
## Silah: ucunda topuz olan zincir — zincir ve topuz vurgu renginde, böylece zincirin yolu tek başına okunur.
## Zincir, `hand` altında LINK_COUNT parçalı kemik zinciridir; boşta elde toplu halkalar hâlinde sarkar,
## savurmada swing_range'e kadar açılır. Sağa bakar; köken ayak ortası.
## Pozlar DÜNYA açılarıyla yazılır (derece; 0 = ileri, 90 = aşağı, -90 = yukarı, 180 = geri),
## _pose() bunları kemik başına göreli dönüşe çevirir. Bacaklar yerde ayak hedefiyle (iki kemik IK).

const HIP_Y := -25.0  ## bel (kalça kemiği) yüksekliği — uzun bacak
const TORSO_LEN := 17.5  ## belden boyun dibine
const SHOULDER := Vector2(0.5, -15.4)  ## gövde yerel omuz
const UPPER_ARM := 9.0
const FORE_ARM := 8.5
const THIGH := 12.2
const SHIN := 9.6  ## dizden bileğe
const SOLE := 2.2  ## bilekten taban çizgisine
const LEG_ATTACH := 1.0  ## bacakların belden aşağı ve yana kayması
const GRIP := Vector2(0, 1.2)  ## yumruk ortası (el yerel)
const LINK_COUNT := 8  ## silah zincirinin kemik parçası sayısı
const LINK_LEN := 9.0  ## bir zincir parçasının boyu (tam açık zincir LINK_COUNT * LINK_LEN)
const LINK_BIND := 0.0  ## bağ (dinlenme) pozunda parça aralığı: zincir tamamen kısalmış, elden kısa sarkar
const LINKS_PER_SEG := 3  ## parça başına çizilen halka
const MACE_R := 3.4  ## topuz gövde yarıçapı (tırtıllar biraz dışarı taşar)
const MACE_C := Vector2(0, 3.5)  ## topuz ortası (topuz kemiği yerel; zincir ucunun hemen ötesi)
const RUN_STRIDE := 112.0  ## koşu döngüsü başına yol (piksel; iki uzun adım)

## Bel zinciri kuyruğu parçaları: dinlenmede aşağı-geri, sonra öne kıvrılır (S).
const _TAIL_SEG1 := Vector2(-4.8, 6.6)
const _TAIL_SEG2 := Vector2(2.2, 6.6)


static func build() -> RigDef:
	var rig := RigDef.new()
	var def := CharacterDefs.get_def(&"chain")
	rig.body_size = def.body_size
	rig.attack_anims.assign(CharacterRigs.ATTACK_ANIMS[&"chain"])
	rig.run_stride = RUN_STRIDE
	_add_bones(rig)
	_add_parts(rig)
	_add_base_clips(rig, def)
	_add_attack_clips(rig, def)
	return rig


static func _link(i: int) -> StringName:
	return StringName("link%d" % (i + 1))


# --- Kemikler -----------------------------------------------------------------

static func _add_bones(rig: RigDef) -> void:
	_bone(rig, &"root", &"", Vector2.ZERO, 0)
	_bone(rig, &"hip", &"root", Vector2(0, HIP_Y), 0)
	_bone(rig, &"torso", &"hip", Vector2.ZERO, 0)
	_bone(rig, &"head", &"torso", Vector2(1.0, -TORSO_LEN), 1)
	_bone(rig, &"flap", &"head", Vector2(-3.6, -9.0), -1)  # sarık ucu
	_bone(rig, &"tail", &"hip", Vector2(-3.6, 0.6), -3)  # bel zinciri kuyruğu
	_bone(rig, &"tail_tip", &"tail", _TAIL_SEG1, 0)
	_bone(rig, &"upper_arm_b", &"torso", SHOULDER + Vector2(-1.5, 0), -3)
	_bone(rig, &"lower_arm_b", &"upper_arm_b", Vector2(0, UPPER_ARM), 0)
	_bone(rig, &"hand_b", &"lower_arm_b", Vector2(0, FORE_ARM), 0)
	_bone(rig, &"upper_leg_b", &"hip", Vector2(-LEG_ATTACH, LEG_ATTACH), -2)
	_bone(rig, &"lower_leg_b", &"upper_leg_b", Vector2(0, THIGH), 0)
	_bone(rig, &"foot_b", &"lower_leg_b", Vector2(0, SHIN), 0)
	_bone(rig, &"upper_leg_f", &"hip", Vector2(LEG_ATTACH, LEG_ATTACH), 1)
	_bone(rig, &"lower_leg_f", &"upper_leg_f", Vector2(0, THIGH), 0)
	_bone(rig, &"foot_f", &"lower_leg_f", Vector2(0, SHIN), 0)
	_bone(rig, &"upper_arm_f", &"torso", SHOULDER, 4)
	_bone(rig, &"lower_arm_f", &"upper_arm_f", Vector2(0, UPPER_ARM), 0)
	_bone(rig, &"hand", &"lower_arm_f", Vector2(0, FORE_ARM), 0)  # zincir eli
	# Silah zinciri: yumruğun arkasından çıkar (z -2: kol önde kalır, gövdenin önünde çizilir)
	_bone(rig, _link(0), &"hand", GRIP, -2)
	for i in range(1, LINK_COUNT):
		_bone(rig, _link(i), _link(i - 1), Vector2(0, LINK_BIND), 0)
	_bone(rig, &"mace", _link(LINK_COUNT - 1), Vector2(0, LINK_LEN), 0)


# --- Parçalar (düz çokgenler) -------------------------------------------------

static func _add_parts(rig: RigDef) -> void:
	# Gövde: dar, uzun; göğüs hafif önde (geriye yaslı duruşu taşır)
	_part(rig, &"torso", [Vector2(-3.3, 1.0), Vector2(3.3, 1.0), Vector2(3.5, -4.2), Vector2(4.5, -10.2),
		Vector2(4.1, -14.5), Vector2(2.6, -17.0), Vector2(-1.2, -17.6), Vector2(-3.6, -16.2),
		Vector2(-4.2, -11.6), Vector2(-3.6, -5.2)], "body", 0)
	# Kısa entari eteği: önde kısa, arkada sivri (bacak köklerini örter)
	_part(rig, &"hip", [Vector2(3.6, -1.0), Vector2(4.0, 3.6), Vector2(1.0, 4.6), Vector2(-2.8, 5.6),
		Vector2(-5.4, 8.2), Vector2(-4.6, 3.6), Vector2(-3.9, -1.0)], "body", 2)
	# Omzu aşan zincir halkası (vurgu): sırttan omzun üstünü aşıp göğüs çaprazından bel önüne iner
	# (kolun üstünde çizilir); arkada sırttan sarkan kısa bir halka silüetten taşar
	_part(rig, &"torso", _strip([Vector2(-2.8, -17.0), Vector2(3.4, -11.0), Vector2(3.4, -1.6)], 5, 0.9, 0.4), "accent", 5)
	_part(rig, &"torso", _strip([Vector2(-2.8, -17.0), Vector2(-9.4, -13.4), Vector2(-3.9, -9.0)], 3, 0.9, 0.4), "accent", -1)
	# Baş: profil; ince yüz, öne sarkan uzun bıyık
	_part(rig, &"head", [Vector2(-1.8, 0.6), Vector2(1.6, 0.6), Vector2(2.8, -0.6), Vector2(3.2, -1.6),
		Vector2(4.5, -0.2), Vector2(4.0, -2.6), Vector2(3.9, -3.0), Vector2(4.8, -4.0), Vector2(3.8, -4.6),
		Vector2(3.7, -6.8), Vector2(-3.2, -6.8), Vector2(-3.6, -3.6), Vector2(-2.6, -1.0)], "body", 0)
	# Dar sarık: başa sıkı sarılı, yanlardan çentikli üç sarım; tepesi yuvarlak, küçük tepe düğümü
	_part(rig, &"head", [Vector2(4.3, -5.0), Vector2(5.0, -6.5), Vector2(4.4, -7.6), Vector2(5.1, -9.3),
		Vector2(4.3, -10.5), Vector2(4.6, -12.0), Vector2(3.4, -13.5), Vector2(1.6, -14.2), Vector2(0.9, -15.6),
		Vector2(-0.6, -15.4), Vector2(-1.0, -14.2), Vector2(-2.8, -13.5), Vector2(-4.2, -12.0),
		Vector2(-3.8, -10.7), Vector2(-4.6, -9.1), Vector2(-4.0, -7.7), Vector2(-4.6, -6.3), Vector2(-3.9, -5.0)], "body", 0)
	# Sarık ucu: arkadan sarkan kısa dil
	_part(rig, &"flap", [Vector2(1.4, -1.2), Vector2(-1.6, -0.4), Vector2(-3.2, 3.2), Vector2(-3.4, 6.6),
		Vector2(-1.6, 5.0), Vector2(0.2, 2.2), Vector2(1.8, 1.0)], "body", 0)
	# Bel zinciri kuyruğu: iri halkalı, S kıvrımlı (gövde rengi; silüet dışına taşar)
	_part(rig, &"tail", _strip([Vector2.ZERO, _TAIL_SEG1 * 0.5 + Vector2(-0.9, 0.2), _TAIL_SEG1], 3, 1.45, 0.6), "body", 0)
	_part(rig, &"tail_tip", _strip([Vector2.ZERO, _TAIL_SEG2 * 0.5 + Vector2(0.9, 0.0), _TAIL_SEG2], 3, 1.45, 0.6), "body", 0)
	_part(rig, &"tail_tip", _circle(_TAIL_SEG2 + Vector2(0.4, 1.4), 1.9, 8), "body", 0)
	# Kollar: ince
	for s in ["b", "f"]:
		_part(rig, StringName("upper_arm_" + s), [Vector2(-1.7, -1.2), Vector2(1.7, -1.2), Vector2(1.4, UPPER_ARM + 0.4),
			Vector2(-1.4, UPPER_ARM + 0.4)], "body", 0)
		_part(rig, StringName("lower_arm_" + s), [Vector2(-1.4, -0.4), Vector2(1.4, -0.4), Vector2(1.2, FORE_ARM),
			Vector2(-1.2, FORE_ARM)], "body", 0)
		_part(rig, (&"hand" if s == "f" else &"hand_b"), _circle(GRIP, 2.0, 8), "body", 1)
	# Silah zinciri: her parça boyunca ince boncuk dizisi (vurgu)
	for i in LINK_COUNT:
		_part(rig, _link(i), _strip([Vector2.ZERO, Vector2(0, LINK_LEN * 0.5), Vector2(0, LINK_LEN)],
			LINKS_PER_SEG, 0.95, 0.42), "accent", 0)
	# Topuz: kısa boyun + tırtıllı yuvarlak baş (vurgu)
	_part(rig, &"mace", [Vector2(-0.9, -0.4), Vector2(0.9, -0.4), Vector2(1.1, 1.0), Vector2(-1.1, 1.0)], "accent", 0)
	_part(rig, &"mace", _knobbed(MACE_C, MACE_R, MACE_R + 0.8, 6), "accent", 0)
	# Bacaklar: uzun, dar şalvar; ucu sivri uzun çizme
	for s in ["b", "f"]:
		_part(rig, StringName("upper_leg_" + s), [Vector2(-2.0, -1.0), Vector2(2.0, -1.0), Vector2(1.6, THIGH + 0.4),
			Vector2(-1.6, THIGH + 0.4)], "body", 0)
		_part(rig, StringName("lower_leg_" + s), [Vector2(-1.6, -0.3), Vector2(1.6, -0.3), Vector2(1.5, SHIN + 0.6),
			Vector2(-1.6, SHIN + 0.6)], "body", 0)
		_part(rig, StringName("foot_" + s), [Vector2(-1.7, -1.8), Vector2(1.6, -1.8), Vector2(2.4, 0.2),
			Vector2(5.0, 0.9), Vector2(6.6, 1.6), Vector2(5.6, SOLE), Vector2(-1.9, SOLE)], "body", 0)


## Kavisli yol (3 nokta: baş, kontrol, son — ikinci derece eğri) boyunca halka dizisi: halka ortalarında
## yarı genişlik w_link, eklemlerde w_joint. İnce zincir silüeti verir.
static func _strip(path: Array, links: int, w_link: float, w_joint: float) -> PackedVector2Array:
	var a: Vector2 = path[0]
	var c: Vector2 = path[1]
	var b: Vector2 = path[2]
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var steps := links * 2
	for i in steps + 1:
		var t := float(i) / steps
		var p := a * (1.0 - t) * (1.0 - t) + c * 2.0 * t * (1.0 - t) + b * t * t
		var tan := ((c - a) * (1.0 - t) + (b - c) * t).normalized()
		var n := tan.orthogonal()
		var w := w_link if i % 2 == 1 else w_joint
		left.append(p + n * w)
		right.append(p - n * w)
	right.reverse()
	left.append_array(right)
	return left


## Tırtıllı topuz başı: knobs adet çıkıntı.
static func _knobbed(c: Vector2, r_in: float, r_out: float, knobs: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := knobs * 3
	for i in n:
		var r := r_out if i % 3 == 0 else r_in
		pts.append(c + Vector2.from_angle(TAU * i / n) * r)
	return pts


static func _circle(c: Vector2, r: float, seg: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in seg:
		pts.append(c + Vector2.from_angle(TAU * i / seg) * r)
	return pts


# --- Zincir pozları -------------------------------------------------------------

## Elde toplu zincir: d yönünde elden sarkan üç dar V halka; mace_out ise son iki parça d yönünde kısa
## sarkar ve topuz altta asılı durur, değilse topuz yumruğa geri döner (sarılı). sway: halkaların salınımı.
static func _coil(d: float, sway := 0.0, mace_out := true) -> Dictionary:
	var angles := []
	var off := [-6.0 - sway, 5.0 + sway, -2.0 + sway * 0.5]
	for o in off:
		angles.append(d + float(o))
		angles.append(d - 174.0 + float(o))
	var reel := []
	for i in LINK_COUNT - 1:
		reel.append(LINK_LEN)
	if mace_out:
		angles.append_array([d + sway * 0.3, d + sway * 0.6])
		reel[LINK_COUNT - 2] = 5.0
	else:
		angles.append_array([d + 3.0, d - 177.0])
	return {"chain": angles, "reel": reel}


## Ele sarılı zincir: halkalar ön kol boyunca dirseğe doğru katlanır (kolun arkasında gizli), topuz yumrukta.
## fore: ön kolun dünya yönü.
static func _tucked(fore: float) -> Dictionary:
	var angles := []
	var reel := []
	for i in LINK_COUNT:
		angles.append(fore + 180.0 + (1.5 if i % 4 < 2 else -1.5) if i % 2 == 0 else fore + (1.0 if i % 4 < 2 else -1.0))
		if i < LINK_COUNT - 1:
			reel.append(LINK_LEN)
	return {"chain": angles, "reel": reel}


## Kısaltılmış (makaralı) zincir: parçalar neredeyse aynı yönde, ardışık bend kadar kıvrılır;
## görünür boy ~ (LINK_COUNT - 1) * step + LINK_LEN.
static func _trail(d: float, bend: float, step: float) -> Dictionary:
	var angles := []
	var reel := []
	for i in LINK_COUNT:
		angles.append(d + bend * i)
		if i < LINK_COUNT - 1:
			reel.append(step)
	return {"chain": angles, "reel": reel}


## Tam açık zincir: kök a0'dan uç a1'e açılar; s: S kıvrımı genliği (derece).
static func _whip(a0: float, a1: float, s := 0.0) -> Dictionary:
	var angles := []
	var reel := []
	for i in LINK_COUNT:
		var t := float(i) / (LINK_COUNT - 1)
		angles.append(lerpf(a0, a1, t) + s * sin(TAU * t))
		if i < LINK_COUNT - 1:
			reel.append(LINK_LEN)
	return {"chain": angles, "reel": reel}


# --- Klipler ------------------------------------------------------------------

## Duruş: dik, hafif geriye yaslı; zincir eli bel önünde, toplu halkalar ve topuz aşağı sarkar,
## boş el kalça arkasında.
const GUARD := {
	"lean": -6.0, "hip": Vector2(0, 0.5), "head": 2.0,
	"arm": [72.0, 18.0], "arm_b": [104.0, 96.0],
	"feet": [Vector2(6, 0), Vector2(-5, 0)],
	"tail": [6.0, -12.0], "flap": 0.0,
}


static func _add_base_clips(rig: RigDef, def: Dictionary) -> void:
	var g0 := _with(GUARD, _coil(92.0, 0.0))
	var g1 := _with(GUARD, _coil(84.0, 4.0))
	g1.merge({"lean": -7.5, "hip": Vector2(0, 0.0), "head": 0.0, "arm": [70.0, 14.0], "arm_b": [106.0, 98.0],
		"tail": [12.0, -20.0], "flap": 6.0}, true)
	var g2 := _with(GUARD, _coil(98.0, -3.0))
	g2.merge({"lean": -6.5, "hip": Vector2(0, 0.3), "tail": [2.0, -6.0], "flap": 2.0}, true)
	# Bekleme: nefes; zincir halkaları ve topuz sarkaç gibi hafifçe salınır
	rig.clips[&"idle"] = _clip(AnimSelect.IDLE_PERIOD, true, [_key(0.0, g0), _key(0.35, g1),
		_key(0.7, g2), _key(1.0, g0)])

	# Koşu: uzun adımlar, gövde dik (hafif öne), yüksek diz; zincir eli bel arkasında, toplu zincir
	# ve topuz geriye savrulur (bacakları örtmez); boş kol adımlarla karşılıklı sallanır
	var run_a := _with({"lean": 6.0, "hip": Vector2(1, 2.4), "head": -6.0,
		"arm": [118.0, 146.0], "arm_b": [40.0, -12.0],
		"feet": [Vector2(13, 0), Vector2(-14, -5)],
		"tail": [55.0, -10.0], "flap": 30.0}, _coil(150.0, 4.0))
	var pass_a := _with({"lean": 4.0, "hip": Vector2(1, -0.4), "head": -6.0,
		"arm": [104.0, 128.0], "arm_b": [88.0, 40.0],
		"feet": [Vector2(1, 0), Vector2(-3, -12)],
		"tail": [62.0, -26.0], "flap": 40.0}, _coil(134.0, -2.0))
	var run_b := _with(run_a, {"arm": [128.0, 160.0], "arm_b": [140.0, 100.0],
		"feet": [Vector2(-14, -5), Vector2(13, 0)], "tail": [58.0, -4.0]})
	run_b.merge(_coil(160.0, -4.0), true)
	var pass_b := _with(pass_a, {"arm": [110.0, 136.0], "arm_b": [100.0, 70.0],
		"feet": [Vector2(-3, -12), Vector2(1, 0)], "tail": [66.0, -30.0]})
	pass_b.merge(_coil(140.0, 2.0), true)
	rig.clips[&"run"] = _clip(RUN_STRIDE / (def.run_speed / Tuning.CHAR_SCALE), true, [_key(0.0, run_a, "linear"),
		_key(0.25, pass_a, "linear"), _key(0.5, run_b, "linear"), _key(0.75, pass_b, "linear"), _key(1.0, run_a, "linear")])

	# Zıplama: u 0 = kalkış (gövde gergin, zincir eli önde yukarı, zincir aşağı sarkar), 1 = tepe (dizler toplanmış)
	var takeoff := _with({"lean": -2.0, "hip": Vector2(0, -1), "head": -6.0,
		"arm": [-15.0, -35.0], "arm_b": [140.0, 150.0],
		"legs": [96.0, 98.0, 110.0, 118.0],
		"tail": [20.0, -6.0], "flap": 10.0}, _coil(96.0, 2.0))
	var apex := _with({"lean": -4.0, "hip": Vector2(0, -1), "head": 0.0,
		"arm": [10.0, -15.0], "arm_b": [160.0, 130.0],
		"legs": [20.0, 105.0, 85.0, 140.0],
		"tail": [40.0, -30.0], "flap": 24.0}, _coil(112.0, 8.0))
	rig.clips[&"jump"] = _clip(0.4, false, [_key(0.0, takeoff), _key(1.0, apex, "out")])

	# Düşüş: boş kol yukarı, zincir eli önde; toplu zincir ve topuz geriye savrulur, kuyruk ve sarık ucu yukarı
	var fall_a := _with({"lean": -6.0, "head": -2.0,
		"arm": [20.0, 4.0], "arm_b": [-150.0, -125.0],
		"legs": [60.0, 100.0, 100.0, 125.0],
		"tail": [80.0, -20.0], "flap": 45.0}, _coil(100.0, 6.0))
	var fall_b := _with(fall_a, {"arm": [8.0, -10.0], "arm_b": [-140.0, -110.0],
		"legs": [72.0, 95.0, 96.0, 112.0], "tail": [130.0, -30.0], "flap": 80.0})
	fall_b.merge(_coil(116.0, 12.0), true)
	rig.clips[&"fall"] = _clip(0.5, false, [_key(0.0, fall_a), _key(1.0, fall_b, "linear")])

	# Dash: ince ok — gövde öne yatık, bacaklar birlikte gergin geride, kollar gövde boyunca geride,
	# zincir kısalmış, hafif sarkık bir çizgi olarak arkadan uzanır
	var dash_a := _with({"lean": 55.0, "hip": Vector2(2, 3.0), "head": 40.0,
		"arm": [160.0, 172.0], "arm_b": [150.0, 165.0],
		"legs": [128.0, 140.0, 146.0, 158.0],
		"tail": [92.0, 4.0], "flap": 50.0}, _trail(172.0, 1.2, 2.4))
	var dash_b := _with(dash_a, {"lean": 50.0, "tail": [96.0, 14.0], "flap": 58.0})
	dash_b.merge(_trail(174.0, 1.6, 2.8), true)
	rig.clips[&"dash"] = _clip(Tuning.DASH_TIME, false, [_key(0.0, dash_a, "out"), _key(1.0, dash_b, "linear")])


## Saldırı klipleri. Her evre 0..1 normalize; uzunluklar CharacterDefs süreleri (önizleme için).
## Vuruş evresi süresiz olabilir (kanca): seçici onu u = 1'de, yani son pozunda gösterir.
static func _add_attack_clips(rig: RigDef, def: Dictionary) -> void:
	var guard := _with(GUARD, _coil(92.0, 0.0))

	# Savurma — hazırlık: gövde geriye yaslanır, zincir eli omuz arkasına kalkar, kısaltılmış zincir omzun
	# arkasında sarkar; sonra başın üstünden öne döndürülür ve vuruş yayının üst ucunda (nişanın ~50° üstü) açılır.
	# Vuruş: kol yukarıdan öne-aşağı iner, topuz swing_range'de vuruş yayını üstten alta (≈ -50°..+40°) süpürür;
	# uç geriden gelir (yay kıvrımı). Alt uçta topuz bir an zemin hizasının altına inebilir.
	# Toparlanma: zincir geri teper, halkalar ele toplanır.
	var s_back := {"lean": -16.0, "hip": Vector2(-2, 1.0), "head": -6.0,
		"arm": [-115.0, -145.0], "arm_b": [40.0, 10.0],
		"feet": [Vector2(7, 0), Vector2(-7, 0)],
		"tail": [-6.0, -14.0], "flap": -6.0,
		"chain": _whip(-190.0, -245.0).chain, "reel": [4.5, 4.5, 4.5, 4.5, 4.5, 4.5, 4.5]}
	var s_start := _with({"lean": -6.0, "hip": Vector2(0, 1.0), "head": -6.0,
		"arm": [-62.0, -50.0], "arm_b": [100.0, 120.0],
		"feet": [Vector2(9, 0), Vector2(-8, 0)],
		"tail": [6.0, -14.0], "flap": 6.0}, _whip(-27.0, -43.0))
	var s_mid := _with({"lean": 8.0, "hip": Vector2(3, 1.4), "head": 2.0,
		"arm": [-14.0, -8.0], "arm_b": [145.0, 160.0],
		"feet": [Vector2(13, 0), Vector2(-9, 0)],
		"tail": [28.0, -20.0], "flap": 20.0}, _whip(18.0, 4.0))
	var s_end := _with({"lean": 14.0, "hip": Vector2(4, 2.4), "head": 6.0,
		"arm": [38.0, 40.0], "arm_b": [155.0, 168.0],
		"feet": [Vector2(14, 0), Vector2(-9, 0)],
		"tail": [34.0, -16.0], "flap": 26.0},
		_with(_whip(60.0, 46.0), {"reel": [6.6, 6.6, 6.6, 6.6, 6.6, 6.6, 6.6]}))
	var s_recoil := _with({"lean": 4.0, "hip": Vector2(2, 1.5), "head": 2.0,
		"arm": [40.0, -15.0], "arm_b": [130.0, 130.0],
		"feet": [Vector2(12, 0), Vector2(-8, 0)],
		"tail": [20.0, -18.0], "flap": 14.0},
		_with(_whip(30.0, 215.0, 20.0), {"reel": [8.0, 7.0, 6.0, 5.0, 4.0, 3.5, 3.0]}))
	var s_settle := _with(guard, {"lean": -2.0, "hip": Vector2(1, 1.0), "arm": [60.0, 0.0], "tail": [12.0, -16.0], "flap": 8.0})
	s_settle.merge(_coil(70.0, 10.0), true)
	_attack(rig, "swing", [def.swing1_windup, def.swing1_active, def.swing1_recovery],  # iskelet tek savurma gösterir
		[_key(0.0, guard), _key(0.45, s_back, "out"), _key(1.0, s_start, "in")],
		[_key(0.0, s_start), _key(0.5, s_mid, "linear"), _key(1.0, s_end, "out")],
		[_key(0.0, s_end), _key(0.35, s_recoil, "out"), _key(0.7, s_settle, "inout"), _key(1.0, guard, "inout")])

	# Kanca — hazırlık: gövde geriye yaslanır, zincir eli kulak arkasına kurulur; zincir ön kola sarılır
	# (kolun arkasında gizli), topuz yumrukta. Vuruş anında: kol tam uzanmış öne fırlatır. Toparlanma: kol
	# önde kalır, topuz yumrukta (fırlayan kancayı ve zincirini dünya görünümü bu elden çizer); sonunda zincir
	# gevşer, topuz yeniden sarkar.
	var h_cock := _with({"lean": -14.0, "hip": Vector2(-2, 1.5), "head": -2.0,
		"arm": [168.0, -100.0], "arm_b": [30.0, 0.0],
		"feet": [Vector2(8, 0), Vector2(-8, 0)],
		"tail": [-4.0, -10.0], "flap": -4.0}, _tucked(-100.0))
	var h_throw := _with({"lean": 12.0, "hip": Vector2(4, 1.0), "head": 4.0,
		"arm": [-6.0, -4.0], "arm_b": [160.0, 172.0],
		"feet": [Vector2(13, 0), Vector2(-9, 0)],
		"tail": [32.0, -18.0], "flap": 24.0}, _tucked(-4.0))
	var h_hold := _with(h_throw, {"lean": 8.0, "hip": Vector2(3, 1.5), "arm": [4.0, 2.0], "tail": [24.0, -14.0], "flap": 16.0})
	h_hold.merge(_tucked(2.0), true)
	var g_tuck := _with(guard, _tucked(float(GUARD.arm[1])))
	_attack(rig, "hook", [def.hook_windup, def.hook_active, def.hook_recovery],
		[_key(0.0, guard), _key(0.5, g_tuck, "out"), _key(0.8, h_cock, "out"), _key(1.0, h_cock)],
		[_key(0.0, h_cock), _key(1.0, h_throw, "out")],
		[_key(0.0, h_throw), _key(0.65, h_hold, "out"), _key(1.0, guard, "inout")])


## Üç evre klibi: anahtar dizileri hazır (_key) verilir.
static func _attack(rig: RigDef, anim: String, durs: Array, windup: Array, active: Array, recovery: Array) -> void:
	rig.clips[StringName(anim + "_windup")] = _clip(float(durs[0]) * Tuning.ATTACK_TIME_SCALE, false, windup)
	rig.clips[StringName(anim + "_active")] = _clip(float(durs[1]) * Tuning.ATTACK_TIME_SCALE, false, active)
	rig.clips[StringName(anim + "_recovery")] = _clip(float(durs[2]) * Tuning.ATTACK_TIME_SCALE, false, recovery)


# --- Poz çevirici -------------------------------------------------------------

## Dünya açılı poz tanımını kemik dönüşlerine çevirir. Tanım anahtarları:
##   lean: gövde öne eğimi (eksi = geriye yaslı); hip: bel kayması (Vector2); head: baş eğimi
##   arm: [üst kol, ön kol] yönleri (zincir eli); arm_b: [üst kol, ön kol] yönleri
##   feet: [ön, arka] taban ortası hedefi (yerde IK, taban düz) ya da legs: [ön uyluk, ön baldır, arka uyluk, arka baldır] yönleri
##   chain: LINK_COUNT zincir parçasının dünya yönleri (kökten uca)
##   reel: ilk LINK_COUNT-1 parçanın görünür boyu (sonraki parça bu kadar ileriden başlar; LINK_LEN = tam açık)
##   tail: bel zinciri [kök, uç] dönüşü (+ = geriye); flap: sarık ucu dönüşü (+ = geriye)
static func _pose(s: Dictionary) -> Dictionary:
	var lean: float = s.get("lean", 0.0)
	var hip: Vector2 = s.get("hip", Vector2.ZERO)
	var p := {}
	p[&"hip"] = {"rot": 0.0, "off": hip}
	p[&"torso"] = lean
	p[&"head"] = float(s.get("head", 0.0)) - lean
	p[&"flap"] = float(s.get("flap", 0.0))
	var arm: Array = s.get("arm", GUARD.arm)
	p[&"upper_arm_f"] = float(arm[0]) - 90.0 - lean
	p[&"lower_arm_f"] = float(arm[1]) - float(arm[0])
	var arm_b: Array = s.get("arm_b", GUARD.arm_b)
	p[&"upper_arm_b"] = float(arm_b[0]) - 90.0 - lean
	p[&"lower_arm_b"] = float(arm_b[1]) - float(arm_b[0])
	var chain: Array = s.get("chain", _coil(92.0).chain)
	var reel: Array = s.get("reel", _coil(92.0).reel)
	var prev := float(arm[1])
	for i in LINK_COUNT:
		var rot := float(chain[i]) - prev
		if i == 0:
			p[_link(i)] = rot
		else:
			p[_link(i)] = {"rot": rot, "off": Vector2(0, float(reel[i - 1]) - LINK_BIND)}
		prev = float(chain[i])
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
	var tail: Array = s.get("tail", GUARD.tail)
	p[&"tail"] = float(tail[0])
	p[&"tail_tip"] = float(tail[1])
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


## Anahtar; dünya açılı poz tanımı (_pose).
static func _key(t: float, spec: Dictionary, ease_mode := "inout") -> Dictionary:
	return {"t": t, "pose": _pose(spec), "ease": ease_mode}


static func _clip(length: float, loop: bool, keys: Array) -> AnimClip:
	var c := AnimClip.new()
	c.length = length
	c.loop = loop
	c.keys = keys
	return c
