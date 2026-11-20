class_name GridPhysics
extends RefCounted
## Kutu–ızgara çarpışması. Önce x, sonra y ekseni; büyük hareketler
## TILE/2'yi geçmeyen alt adımlara bölünür, böylece hızlı dash ince
## duvarlardan geçemez.

const EPS := 0.001


## pos: kutunun alt-ortası. blockers: ek katı dikdörtgenler (ör. toprak duvarı).
## Başlangıçta zaten örtüşülen blocker yok sayılır (içinde kalan çıkabilsin).
## Tek yönlü karo (use_one_way) yalnızca aşağı harekette ve kutunun alt kenarı
## adım başında karonun üst kenarının üstünde/aynı hizadayken engeller.
static func move_box(map: MapData, pos: Vector2, size: Vector2, vel: Vector2, dt: float, blockers: Array[Rect2] = [], use_one_way := true) -> MoveResult:
	var res := MoveResult.new()
	res.vel = vel
	var start_rect := _rect(pos, size)
	var active: Array[Rect2] = []
	for b in blockers:
		if not b.intersects(start_rect):
			active.append(b)

	var delta := vel * dt
	var steps := maxi(1, ceili(maxf(absf(delta.x), absf(delta.y)) / (Tuning.TILE * 0.5)))
	var step := delta / steps
	var block_x := false
	var block_y := false
	for i in steps:
		if not block_x and step.x != 0.0:
			var lim = _limit(map, active, pos, pos + Vector2(step.x, 0), size, 0, step.x, use_one_way)
			if lim == null:
				pos.x += step.x
			else:
				pos.x = lim
				block_x = true
		if not block_y and step.y != 0.0:
			var lim = _limit(map, active, pos, pos + Vector2(0, step.y), size, 1, step.y, use_one_way)
			if lim == null:
				pos.y += step.y
			else:
				pos.y = lim
				block_y = true

	if block_x:
		res.hit_wall = true
		res.vel.x = 0.0
	if block_y:
		res.vel.y = 0.0
		if step.y > 0.0:
			res.on_floor = true
		else:
			res.hit_ceiling = true
	if not res.on_floor and res.vel.y >= 0.0:
		var probe := _rect(pos, size)
		probe.position.y += 1.0
		res.on_floor = _hits(map, active, probe) or (use_one_way and map.one_way_floor_under(pos, size))
	if res.on_floor:
		res.on_pad = _on_pad(map, pos, size)
	res.pos = pos
	return res


static func _rect(pos: Vector2, size: Vector2) -> Rect2:
	return Rect2(pos.x - size.x * 0.5, pos.y - size.y, size.x, size.y)


## Kutunun hemen altındaki karolardan biri ped mi?
static func _on_pad(map: MapData, pos: Vector2, size: Vector2) -> bool:
	var t := float(Tuning.TILE)
	var cy := floori((pos.y + 1.0) / t)
	for cx in range(floori((pos.x - size.x * 0.5) / t), floori((pos.x + size.x * 0.5 - EPS) / t) + 1):
		if map.tile_at(cx, cy) == MapData.PAD:
			return true
	return false


static func _hits(map: MapData, blockers: Array[Rect2], r: Rect2) -> bool:
	if map.rect_hits_solid(r):
		return true
	for b in blockers:
		if b.intersects(r):
			return true
	return false


static func _hits_one_way(map: MapData, r: Rect2) -> bool:
	var t := float(Tuning.TILE)
	for cy in range(floori(r.position.y / t), floori((r.end.y - EPS) / t) + 1):
		for cx in range(floori(r.position.x / t), floori((r.end.x - EPS) / t) + 1):
			if map.is_one_way(cx, cy):
				return true
	return false


## `target`'a giderken önde kalan bir engele çarpılıyorsa, o eksende kutunun
## durması gereken pos bileşenini döndürür; yoksa null. Yalnızca kutunun
## şu anki ön kenarının ilerisindeki engeller sayılır — zaten içinde
## bulunulan bir karo kutuyu geri ışınlamaz.
static func _limit(map: MapData, blockers: Array[Rect2], current: Vector2, target: Vector2, size: Vector2, axis: int, dir: float, use_one_way := true):
	var r := _rect(target, size)
	var one_way := use_one_way and axis == 1 and dir > 0.0  # tek yönlü karo yalnızca aşağı harekette engeller
	if not _hits(map, blockers, r) and not (one_way and _hits_one_way(map, r)):
		return null
	var cur := _rect(current, size)
	var front := (cur.end[axis] if dir > 0 else cur.position[axis])
	var edge := INF if dir > 0 else -INF
	var obstacles: Array[Rect2] = []
	var t := float(Tuning.TILE)
	for cy in range(floori(r.position.y / t), floori((r.end.y - EPS) / t) + 1):
		for cx in range(floori(r.position.x / t), floori((r.end.x - EPS) / t) + 1):
			if map.is_solid(cx, cy) or (one_way and map.is_one_way(cx, cy)):
				obstacles.append(Rect2(cx * t, cy * t, t, t))
	for b in blockers:
		if b.intersects(r):
			obstacles.append(b)
	for o in obstacles:
		if dir > 0 and o.position[axis] >= front - EPS:
			edge = minf(edge, o.position[axis])
		elif dir < 0 and o.end[axis] <= front + EPS:
			edge = maxf(edge, o.end[axis])
	if is_inf(edge):
		return null
	if axis == 0:
		return edge - size.x * 0.5 if dir > 0 else edge + size.x * 0.5
	# pos.y alt kenar: aşağı giderken alt kenar = edge; yukarı giderken üst kenar = edge
	return edge if dir > 0 else edge + size.y
