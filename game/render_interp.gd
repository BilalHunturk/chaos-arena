class_name RenderInterp
extends RefCounted
## Çizim interpolasyonu: simülasyon konumlarının iki tick'lik anlık görüntüsünü
## tutar. Mantık hep World'ün kendi konumlarından; bu yalnızca görüntü içindir.
## Anahtarlar: "f<id>" dövüşçü, "p<id>" mermi, "flag<takım>" bayrak.

var _prev := {}
var _curr := {}


## Her simülasyon adımından sonra çağrılır.
func capture(world: World) -> void:
	_prev = _curr
	_curr = {}
	for id in world.fighters:
		_curr["f%d" % id] = world.fighters[id].pos
	for p in world.projectiles:
		_curr["p%d" % p.id] = p.pos
	for flag in world.ctf.flags:
		_curr["flag%d" % flag.team] = flag.pos


func has_key(key: String) -> bool:
	return _curr.has(key)


func pos_of(key: String, alpha: float) -> Vector2:
	var cur: Vector2 = _curr.get(key, Vector2.ZERO)
	if not _prev.has(key):
		return cur
	var prev: Vector2 = _prev[key]
	if prev.distance_to(cur) > Tuning.RENDER_SNAP_DISTANCE:
		return cur
	return prev.lerp(cur, alpha)
