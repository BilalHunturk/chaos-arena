class_name AnimClip
extends RefCounted
## Poz anahtar karelerinden örnekleme. Saf veri; Node yok.
## keys: [{"t": 0..1, "pose": {kemik: derece | {"rot": derece, "off": Vector2}}, "ease": "linear"|"in"|"out"|"inout"}]
## Bir aralıktaki yumuşatma, aralığın SON anahtarının "ease" değeriyle uygulanır.

var loop := false
var length := 1.0  ## saniye (döngülü klipte bir tur; önizleme için tüm kliplerde)
var keys: Array = []


## u (0..1'e kırpılır) anındaki poz: {kemik: {"rot": radyan, "off": Vector2}}.
func sample(u: float) -> Dictionary:
	u = clampf(u, 0.0, 1.0)
	var result := {}
	if keys.is_empty():
		return result
	var a: Dictionary = keys[0]
	var b: Dictionary = keys[keys.size() - 1]
	if u <= float(a.t):
		b = a
	elif u >= float(b.t):
		a = b
	else:
		for i in range(keys.size() - 1):
			if u >= float(keys[i].t) and u <= float(keys[i + 1].t):
				a = keys[i]
				b = keys[i + 1]
				break
	var k := 0.0
	var span := float(b.t) - float(a.t)
	if span > 0.00001:
		k = _ease((u - float(a.t)) / span, str(b.get("ease", "linear")))
	var pa := _normalize(a.pose)
	var pb := _normalize(b.pose)
	var bones := {}
	for n in pa:
		bones[n] = true
	for n in pb:
		bones[n] = true
	for n in bones:
		var ta: Dictionary = pa.get(n, {"rot": 0.0, "off": Vector2.ZERO})
		var tb: Dictionary = pb.get(n, {"rot": 0.0, "off": Vector2.ZERO})
		result[n] = {
			"rot": lerpf(ta.rot, tb.rot, k),
			"off": (ta.off as Vector2).lerp(tb.off, k),
		}
	return result


static func _ease(s: float, mode: String) -> float:
	match mode:
		"in": return s * s
		"out": return 1.0 - (1.0 - s) * (1.0 - s)
		"inout": return s * s * (3.0 - 2.0 * s)
		_: return s


## Poz girdisini {StringName: {"rot": radyan, "off": Vector2}} biçimine çevirir.
static func _normalize(pose: Dictionary) -> Dictionary:
	var out := {}
	for n in pose:
		var v = pose[n]
		if v is Dictionary:
			out[StringName(n)] = {"rot": deg_to_rad(float(v.get("rot", 0.0))), "off": v.get("off", Vector2.ZERO)}
		else:
			out[StringName(n)] = {"rot": deg_to_rad(float(v)), "off": Vector2.ZERO}
	return out
