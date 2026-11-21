class_name Combat
extends RefCounted
## Saldırılar ve özel yetenekler. Sayılar CharacterDefs / Tuning'den gelir.
## Mermi: {id, kind, owner_id, team, pos, vel, radius, traveled, max_range, damage, ...}
## Mermi, vuruş anında sahibin güncel def'ini OKUMAZ; gereken sayılar doğarken içine kopyalanır.
## Duvar: {id, team, rect, life, ignore_ids}


const PHASE_NONE := 0
const PHASE_WINDUP := 1
const PHASE_ACTIVE := 2
const PHASE_RECOVERY := 3
const _PHASE_NAMES := {PHASE_WINDUP: "windup", PHASE_ACTIVE: "active", PHASE_RECOVERY: "recovery"}
const _EPS := 0.00001  ## süre karşılaştırmalarında kayan nokta payı


static func handle_input(world: World, f: Fighter, input: InputFrame, dt: float) -> void:
	f.attack_cd = maxf(f.attack_cd - dt, 0.0)
	f.special_cd = maxf(f.special_cd - dt, 0.0)
	# Tampon yalnızca basılan yetenek hazırken (evre yok, bekleme 0) eriyip biter; bekleme süresince
	# ve saldırı sürerken tutulur: bekleme bitince tetiklenir, o andan ATTACK_BUFFER_TIME sonra söner.
	var buffered_cd := f.special_cd if f.buffer_special else f.attack_cd
	if f.attack_phase == PHASE_NONE and buffered_cd <= 0.0:
		f.attack_buffer = maxf(f.attack_buffer - dt, 0.0)
	# Kombo penceresi yalnızca toparlanma bittikten sonra sayılır.
	if f.combo_timer > 0.0 and f.attack_phase == PHASE_NONE:
		f.combo_timer -= dt
		if f.combo_timer <= 0.0:
			f.combo_timer = 0.0
			f.combo_step = 0

	if f.lunging:
		_check_lunge_hit(world, f)
		if f.lunge_timer <= 0.0:
			f.lunging = false

	step_attack(world, f, dt)

	var aim := _aim(f, input)
	if f.attack_phase != PHASE_NONE:
		if input.attack or input.special:
			f.attack_buffer = Tuning.ATTACK_BUFFER_TIME
			f.buffer_special = not input.attack
		_try_chain(world, f, aim)
		return
	var want_attack := input.attack or (f.attack_buffer > 0.0 and not f.buffer_special)
	var want_special := input.special or (f.attack_buffer > 0.0 and f.buffer_special)
	if want_attack and f.attack_cd <= 0.0:
		match f.char_id:
			&"chain": _start_attack(world, f, &"swing", aim)
			&"earth": _start_attack(world, f, &"rock", aim)
			&"blade": _start_attack(world, f, &"combo", aim)
	elif want_special and f.special_cd <= 0.0:
		match f.char_id:
			&"chain": _start_attack(world, f, &"hook", aim)
			&"earth": _start_attack(world, f, &"wall", aim)
			&"blade": _start_attack(world, f, &"lunge", aim)
	elif input.attack or input.special:
		# Yetenek beklemede: basış tamponlanır, bekleme bitince tetiklenir.
		f.attack_buffer = Tuning.ATTACK_BUFFER_TIME
		f.buffer_special = not input.attack


## Kılıççı: 1. ya da 2. vuruşun toparlanmasında tamponlu saldırı basışı varsa toparlanma hemen biter,
## sıradaki vuruşun hazırlığı başlar (vuruşlar arası boşta kalınmaz). Bitirici zincirlenmez.
static func _try_chain(world: World, f: Fighter, aim: Vector2) -> void:
	if f.attack_kind != &"combo" or f.attack_phase != PHASE_RECOVERY:
		return
	if f.attack_buffer <= 0.0 or f.buffer_special:
		return
	if f.attack_step >= f.def.combo_damage.size() - 1:
		return
	_start_attack(world, f, &"combo", aim)


static func phase_duration(f: Fighter, kind: StringName, phase: int) -> float:
	var key := "%s_%s" % [kind, _PHASE_NAMES[phase]]
	if kind == &"combo":  # vuruşa özgü süre: combo1/2/3
		key = "combo%d_%s" % [clampi(f.attack_step, 0, f.def.combo_damage.size() - 1) + 1, _PHASE_NAMES[phase]]
	if f.def.has(key):
		return f.def[key] * Tuning.ATTACK_TIME_SCALE
	if kind == &"lunge" and phase == PHASE_ACTIVE:
		return lunge_duration(f)
	return 0.0


## Atılma vuruşunun süresi (saldırı süre ölçeği uygulanmış).
static func lunge_duration(f: Fighter) -> float:
	return f.def.lunge_time * Tuning.ATTACK_TIME_SCALE


## Saldırıyı başlatır: hazırlık evresi, bekleme süresi, nişan kaydı.
static func _start_attack(world: World, f: Fighter, kind: StringName, aim: Vector2) -> void:
	match kind:
		&"swing": f.attack_cd = f.def.swing_cd
		&"rock": f.attack_cd = f.def.rock_cd
		&"combo": f.attack_cd = f.def.combo_hit_cd
		&"hook": f.special_cd = f.def.hook_cd
		&"wall": f.special_cd = f.def.wall_cd
		&"lunge": f.special_cd = f.def.lunge_cd
	f.attack_kind = kind
	f.attack_phase = PHASE_WINDUP
	f.attack_t = 0.0
	f.attack_aim = aim
	f.attack_step = f.combo_step if kind == &"combo" else 0
	f.attack_hit_ids.clear()
	f.attack_buffer = 0.0
	world.events.append({"type": "attack_start", "source": f.id, "kind": kind, "dir": aim})


## Evreyi ilerletir; geçişlerde (vuruş anı başlangıcı vb.) işi yapar.
static func step_attack(world: World, f: Fighter, dt: float) -> void:
	if f.attack_phase == PHASE_NONE:
		return
	f.attack_t += dt
	while f.attack_phase != PHASE_NONE:
		var dur := phase_duration(f, f.attack_kind, f.attack_phase)
		if f.attack_t + _EPS < dur:
			if f.attack_phase == PHASE_ACTIVE:
				_active_tick(world, f, dt)
			return
		f.attack_t = maxf(f.attack_t - dur, 0.0)
		match f.attack_phase:
			PHASE_WINDUP:
				f.attack_phase = PHASE_ACTIVE
				_enter_active(world, f)
			PHASE_ACTIVE:
				_root_move(world, f, f.root_left)  # kalan kayma (evre süresi 0 ise tamamı) bitişte
				f.attack_phase = PHASE_RECOVERY
			_:
				f.attack_kind = &""
				f.attack_phase = PHASE_NONE
				f.attack_t = 0.0
				f.attack_hit_ids.clear()


## Vuruş anı başlar: olay, mermi/duvar doğumu, atılma başlangıcı.
static func _enter_active(world: World, f: Fighter) -> void:
	var aim := f.attack_aim
	world.events.append({"type": "attack", "source": f.id, "kind": f.attack_kind, "dir": aim})
	var dur := phase_duration(f, f.attack_kind, PHASE_ACTIVE)
	f.root_left = _root_distance(f)
	f.root_speed = f.root_left / dur if dur > 0.0 else 0.0
	match f.attack_kind:
		&"combo":
			var n: int = f.def.combo_damage.size()
			f.combo_step = (f.attack_step + 1) % n
			f.combo_timer = f.def.combo_window
		&"lunge":
			f.lunge_timer = lunge_duration(f)
			f.lunge_vel = aim * (f.def.lunge_distance / lunge_duration(f))
			f.lunging = true
			f.lunge_hit = false
		&"hook": _hook(world, f, aim)
		&"rock": _rock(world, f, aim)
		&"wall": _earth_wall(world, f, aim)


## Vuruş anında her adım: yakın saldırılar o anki konumdan rakiplere bakar.
static func _active_tick(world: World, f: Fighter, dt: float) -> void:
	_root_move(world, f, minf(f.root_left, f.root_speed * dt))
	match f.attack_kind:
		&"swing":
			_melee_hit(world, f, f.def.swing_range, f.def.swing_arc_deg, f.def.swing_damage, &"swing")
		&"combo":
			var damages: Array = f.def.combo_damage
			_melee_hit(world, f, f.def.combo_range + f.size().x * 0.5, f.def.combo_arc_deg, damages[f.attack_step], &"combo")


## Bu saldırının vuruş evresinde toplam öne kayma (px); tanımsızsa 0 (atılma kendi hızıyla gider).
static func _root_distance(f: Fighter) -> float:
	var key := "%s_root" % f.attack_kind
	if f.attack_kind == &"combo":
		key = "combo%d_root" % (clampi(f.attack_step, 0, f.def.combo_damage.size() - 1) + 1)
	return f.def.get(key, 0.0)


## Nişan x yönünde amount px kaydırır (harita ve rakip duvarları engeller); saldıranın y'si değişmez.
static func _root_move(world: World, f: Fighter, amount: float) -> void:
	if amount <= 0.0:
		return
	f.root_left = maxf(f.root_left - amount, 0.0)
	var side := signf(f.attack_aim.x) if absf(f.attack_aim.x) >= 0.05 else float(f.facing)
	var r := GridPhysics.move_box(world.map, f.pos, f.size(), Vector2(side * amount, 0.0), 1.0, world.blockers_for(f), true)
	f.pos.x = r.pos.x


static func _melee_hit(world: World, f: Fighter, reach: float, arc_deg: float, damage: int, kind: StringName) -> void:
	var half := deg_to_rad(arc_deg) * 0.5
	var walls := _enemy_wall_rects(world, f.team)
	for e in _enemies(world, f):
		if f.attack_hit_ids.has(e.id) or not e.can_be_hit():
			continue
		if _in_arc(f.center(), e.center(), f.attack_aim, reach, half) and not _line_blocked(world, f.center(), e.center(), walls):
			f.attack_hit_ids.append(e.id)
			world.apply_damage(e, damage, f, f.attack_aim, kind, _contact_point(f.center(), e.rect()))


## Rakibin gövde kutusunda saldıran merkezine en yakın nokta (yalnızca kıvılcım konumu için; hasarı etkilemez).
static func _contact_point(from: Vector2, r: Rect2) -> Vector2:
	return Vector2(clampf(from.x, r.position.x, r.end.x), clampf(from.y, r.position.y, r.end.y))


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

static func _hook(world: World, f: Fighter, aim: Vector2) -> void:
	_spawn_projectile(world, f, "hook", aim, f.def.hook_speed, f.def.hook_radius, f.def.hook_range, {
		"damage": f.def.hook_damage, "pull_speed": f.def.hook_pull_speed,
		"stop_gap": f.def.hook_stop_gap, "max_pull_time": f.def.hook_max_pull_time,
	})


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
	_spawn_projectile(world, f, "rock", aim, f.def.rock_speed, f.def.rock_radius, f.def.rock_range, {"damage": f.def.rock_damage})


static func _earth_wall(world: World, f: Fighter, aim: Vector2) -> void:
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


## x sütununda y'den aşağı ilk katı ya da tek yönlü karonun üst kenarı; yoksa y.
## (Toprak duvarı tek yönlü platformun üstüne de kurulabilsin diye o da zemin sayılır.)
static func _ground_y(map: MapData, x: float, y: float) -> float:
	var t := Tuning.TILE
	var cx := floori(x / t)
	for cy in range(floori(y / t), map.height):
		if map.tile_at(cx, cy) != MapData.EMPTY:
			return float(cy * t)
	return y


# --- Kılıççı -----------------------------------------------------------

static func _check_lunge_hit(world: World, f: Fighter) -> void:
	if f.lunge_hit:
		return
	var zone := f.rect().grow(Tuning.LUNGE_HIT_MARGIN)
	for e in _enemies(world, f):
		if e.can_be_hit() and zone.intersects(e.rect()):
			world.apply_damage(e, f.def.lunge_damage, f, f.lunge_vel.normalized(), &"lunge", e.center())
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
			world.apply_damage(e, p.damage, owner_f, Vector2.ZERO, &"hook", p.pos)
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
			world.apply_damage(e, p.damage, owner_f, p.vel.normalized(), &"rock", p.pos)
			return true
	return _blocked(world, box, enemy_walls)
