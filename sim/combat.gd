class_name Combat
extends RefCounted
## Saldırılar ve özel yetenekler. Sayılar CharacterDefs / Tuning'den gelir.
## Mermi: {id, kind, owner_id, team, pos, vel, radius, traveled, max_range, damage, ...}
## Mermi, vuruş anında sahibin güncel def'ini OKUMAZ; gereken sayılar doğarken içine kopyalanır.
## Duvar: {id, team, rect, life, ignore_ids}


static func handle_input(world: World, f: Fighter, input: InputFrame, dt: float) -> void:
	f.attack_cd = maxf(f.attack_cd - dt, 0.0)
	f.special_cd = maxf(f.special_cd - dt, 0.0)
	if f.combo_timer > 0.0:
		f.combo_timer -= dt
		if f.combo_timer <= 0.0:
			f.combo_timer = 0.0
			f.combo_step = 0

	if f.lunging:
		_check_lunge_hit(world, f)
		if f.lunge_timer <= 0.0:
			f.lunging = false

	var aim := _aim(f, input)
	if input.attack and f.attack_cd <= 0.0:
		match f.char_id:
			&"chain": _chain_swing(world, f, aim)
			&"earth": _rock(world, f, aim)
			&"blade": _blade_combo(world, f, aim)
	if input.special and f.special_cd <= 0.0:
		match f.char_id:
			&"chain": _hook(world, f, aim)
			&"earth": _earth_wall(world, f, aim)
			&"blade": _lunge(world, f, aim)


static func step_projectiles(world: World, dt: float) -> void:
	var kept: Array = []
	for p in world.projectiles:
		if _step_projectile(world, p, dt):
			kept.append(p)
	world.projectiles = kept

	var kept_walls: Array = []
	for wall in world.walls:
		wall.life -= dt
		if wall.life <= 0.0:
			continue
		# Duvarın içinde başlayan rakip, duvardan çıkınca artık engellenir.
		for id in wall.ignore_ids.duplicate():
			var other: Fighter = world.fighters.get(id)
			if other == null or not other.rect().intersects(wall.rect):
				wall.ignore_ids.erase(id)
		kept_walls.append(wall)
	world.walls = kept_walls


# --- Yardımcılar -------------------------------------------------------

static func _aim(f: Fighter, input: InputFrame) -> Vector2:
	if input.aim.length() > 0.1:
		return input.aim.normalized()
	return Vector2(f.facing, 0)


static func _attack_event(world: World, f: Fighter, kind: String, dir: Vector2) -> void:
	world.events.append({"type": "attack", "source": f.id, "kind": kind, "dir": dir})


## target, origin'den range_px içinde ve dir yönüne göre ±half_arc içinde mi?
static func _in_arc(origin: Vector2, target: Vector2, dir: Vector2, range_px: float, half_arc: float) -> bool:
	var d := target - origin
	if d.length() > range_px:
		return false
	if d.length() < 0.001:
		return true
	return absf(dir.angle_to(d)) <= half_arc


static func _enemies(world: World, f: Fighter) -> Array[Fighter]:
	var out: Array[Fighter] = []
	var ids := world.fighters.keys()
	ids.sort()
	for id in ids:
		var o: Fighter = world.fighters[id]
		if o.team != f.team and o.alive:
			out.append(o)
	return out


static func _enemy_wall_rects(world: World, team: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for wall in world.walls:
		if wall.team != team:
			out.append(wall.rect)
	return out


static func _spawn_projectile(world: World, f: Fighter, kind: String, dir: Vector2, speed: float, radius: float, max_range: float, extra := {}) -> void:
	var p := {
		"id": world.new_entity_id(), "kind": kind, "owner_id": f.id, "team": f.team,
		"pos": f.center(), "vel": dir * speed, "radius": radius,
		"traveled": 0.0, "max_range": max_range,
	}
	p.merge(extra)
	world.projectiles.append(p)


## a'dan b'ye çizgi katı karoya ya da (a'nın takımına karşı) toprak duvarına değiyor mu?
static func _line_blocked(world: World, a: Vector2, b: Vector2, enemy_walls: Array[Rect2]) -> bool:
	var steps := maxi(1, ceili(a.distance_to(b) / Tuning.PROJECTILE_SUBSTEP))
	for i in range(steps + 1):
		var p := a.lerp(b, float(i) / steps)
		if world.map.is_solid_at(p):
			return true
		for r in enemy_walls:
			if r.has_point(p):
				return true
	return false


# --- Zincirci ----------------------------------------------------------

static func _chain_swing(world: World, f: Fighter, aim: Vector2) -> void:
	f.attack_cd = f.def.swing_cd
	var half := deg_to_rad(f.def.swing_arc_deg) * 0.5
	var walls := _enemy_wall_rects(world, f.team)
	for e in _enemies(world, f):
		if _in_arc(f.center(), e.center(), aim, f.def.swing_range, half) and not _line_blocked(world, f.center(), e.center(), walls):
			world.apply_damage(e, f.def.swing_damage, f, aim)
	_attack_event(world, f, "swing", aim)


static func _hook(world: World, f: Fighter, aim: Vector2) -> void:
	f.special_cd = f.def.hook_cd
	_spawn_projectile(world, f, "hook", aim, f.def.hook_speed, f.def.hook_radius, f.def.hook_range, {
		"damage": f.def.hook_damage, "pull_speed": f.def.hook_pull_speed,
		"stop_gap": f.def.hook_stop_gap, "max_pull_time": f.def.hook_max_pull_time,
	})
	_attack_event(world, f, "hook", aim)


## Kancanın rakibe değmesi: rakip sahibe çekilir.
static func _hook_pull_enemy(p: Dictionary, owner_f: Fighter, e: Fighter) -> void:
	var d := owner_f.center() - e.center()
	var speed: float = p.pull_speed
	e.pull_vel = d.normalized() * speed
	e.pull_timer = clampf((d.length() - p.stop_gap) / speed, 0.0, p.max_pull_time)


## Kancanın duvara değmesi: sahip o noktaya çekilir (duvarda move_box durdurur).
static func _hook_pull_owner(p: Dictionary, owner_f: Fighter, point: Vector2) -> void:
	var d := point - owner_f.center()
	var speed: float = p.pull_speed
	if d.length() < 0.001:
		return
	owner_f.pull_vel = d.normalized() * speed
	owner_f.pull_timer = minf(d.length() / speed, p.max_pull_time)


# --- Toprakçı ----------------------------------------------------------

static func _rock(world: World, f: Fighter, aim: Vector2) -> void:
	f.attack_cd = f.def.rock_cd
	_spawn_projectile(world, f, "rock", aim, f.def.rock_speed, f.def.rock_radius, f.def.rock_range, {"damage": f.def.rock_damage})
	_attack_event(world, f, "rock", aim)


static func _earth_wall(world: World, f: Fighter, aim: Vector2) -> void:
	f.special_cd = f.def.wall_cd
	var side := int(signf(aim.x))
	if side == 0:
		side = f.facing
	var size: Vector2 = f.def.wall_size
	var cx: float = f.pos.x + side * (f.size().x * 0.5 + size.x * 0.5 + f.def.wall_gap)
	var bottom := _ground_y(world.map, cx, f.pos.y)
	var rect := Rect2(cx - size.x * 0.5, bottom - size.y, size.x, size.y)
	var ignore: Array[int] = []
	for e in _enemies(world, f):
		if e.rect().intersects(rect):
			ignore.append(e.id)
	world.walls.append({"id": world.new_entity_id(), "team": f.team, "rect": rect, "life": f.def.wall_life, "ignore_ids": ignore})
	_attack_event(world, f, "wall", aim)


## x sütununda y'den aşağı ilk katı karonun üst kenarı; yoksa y.
static func _ground_y(map: MapData, x: float, y: float) -> float:
	var t := Tuning.TILE
	var cx := floori(x / t)
	for cy in range(floori(y / t), map.height):
		if map.is_solid(cx, cy):
			return float(cy * t)
	return y


# --- Kılıççı -----------------------------------------------------------

static func _blade_combo(world: World, f: Fighter, aim: Vector2) -> void:
	var damages: Array = f.def.combo_damage
	var reach: float = f.def.combo_range + f.size().x * 0.5
	var half := deg_to_rad(f.def.combo_arc_deg) * 0.5
	var walls := _enemy_wall_rects(world, f.team)
	for e in _enemies(world, f):
		if _in_arc(f.center(), e.center(), aim, reach, half) and not _line_blocked(world, f.center(), e.center(), walls):
			world.apply_damage(e, damages[f.combo_step], f, aim)
	f.combo_step = (f.combo_step + 1) % damages.size()
	f.combo_timer = f.def.combo_window
	f.attack_cd = f.def.combo_hit_cd
	_attack_event(world, f, "combo", aim)


static func _lunge(world: World, f: Fighter, aim: Vector2) -> void:
	f.special_cd = f.def.lunge_cd
	f.lunge_timer = f.def.lunge_time
	f.lunge_vel = aim * (f.def.lunge_distance / f.def.lunge_time)
	f.lunging = true
	f.lunge_hit = false
	_attack_event(world, f, "lunge", aim)


static func _check_lunge_hit(world: World, f: Fighter) -> void:
	if f.lunge_hit:
		return
	var zone := f.rect().grow(Tuning.LUNGE_HIT_MARGIN)
	for e in _enemies(world, f):
		if e.can_be_hit() and zone.intersects(e.rect()):
			world.apply_damage(e, f.def.lunge_damage, f, f.lunge_vel.normalized())
			f.lunge_hit = true
			f.dash_ready = true
			f.dash_cd = 0.0
			f.dash_used_in_air = false
			return


# --- Mermi ilerletme ---------------------------------------------------

## true: mermi yaşıyor, false: kaldırılacak.
static func _step_projectile(world: World, p: Dictionary, dt: float) -> bool:
	var owner_f: Fighter = world.fighters.get(p.owner_id)
	if owner_f == null or (p.kind == "hook" and not owner_f.alive):
		return false
	var enemy_walls := _enemy_wall_rects(world, p.team)
	var delta: Vector2 = p.vel * dt
	var steps := maxi(1, ceili(delta.length() / Tuning.PROJECTILE_SUBSTEP))
	var sub := delta / steps
	for i in steps:
		p.pos += sub
		p.traveled += sub.length()
		var box := Rect2(p.pos - Vector2(p.radius, p.radius), Vector2(p.radius, p.radius) * 2.0)
		if p.kind == "hook":
			if _hook_step_hit(world, p, owner_f, box, enemy_walls):
				return false
		elif _rock_step_hit(world, p, owner_f, box, enemy_walls):
			return false
		if p.traveled >= p.max_range:
			return false
	return true


static func _blocked(world: World, box: Rect2, enemy_walls: Array[Rect2]) -> bool:
	if world.map.rect_hits_solid(box):
		return true
	for r in enemy_walls:
		if r.intersects(box):
			return true
	return false


static func _hook_step_hit(world: World, p: Dictionary, owner_f: Fighter, box: Rect2, enemy_walls: Array[Rect2]) -> bool:
	for e in _enemies(world, owner_f):
		if e.can_be_hit() and e.rect().intersects(box):
			world.apply_damage(e, p.damage, owner_f, Vector2.ZERO)
			if e.alive:
				_hook_pull_enemy(p, owner_f, e)
			return true
	if _blocked(world, box, enemy_walls):
		_hook_pull_owner(p, owner_f, p.pos)
		return true
	return false


static func _rock_step_hit(world: World, p: Dictionary, owner_f: Fighter, box: Rect2, enemy_walls: Array[Rect2]) -> bool:
	for e in _enemies(world, owner_f):
		if e.can_be_hit() and e.rect().intersects(box):
			world.apply_damage(e, p.damage, owner_f, p.vel.normalized())
			return true
	return _blocked(world, box, enemy_walls)
