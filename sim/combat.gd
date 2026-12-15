class_name Combat
extends RefCounted
## Saldırılar, özgün özel yetenekler, Dash-Strike, Silah Çarpışması (Clash) ve sinerjiler.
## Sayılar CharacterDefs / Tuning'den gelir.
## Mermi: {id, kind, owner_id, team, pos, vel, radius, traveled, max_range, damage, ...}
## Duvar: {id, team, rect, life, hp, max_hp, ignore_ids}
## Tehlike (hazard): fissure dalgaları ve gecikmeli yankı kesisi çizgileri.

const PHASE_NONE := 0
const PHASE_WINDUP := 1
const PHASE_ACTIVE := 2
const PHASE_RECOVERY := 3
const _PHASE_NAMES := {PHASE_WINDUP: "windup", PHASE_ACTIVE: "active", PHASE_RECOVERY: "recovery"}
const _EPS := 0.00001
const CLASH_KINDS: Array[StringName] = [&"combo", &"swing", &"crescent"]


static func handle_input(world: World, f: Fighter, input: InputFrame, dt: float) -> void:
	f.attack_cd = maxf(f.attack_cd - dt, 0.0)
	f.special_cd = maxf(f.special_cd - dt, 0.0)
	f.special2_cd = maxf(f.special2_cd - dt, 0.0)
	var buffered_cd := _slot_cd(f, f.buffer_slot)
	if f.attack_phase == PHASE_NONE and buffered_cd <= 0.0:
		f.attack_buffer = maxf(f.attack_buffer - dt, 0.0)
	if f.combo_timer > 0.0 and f.attack_phase == PHASE_NONE:
		f.combo_timer -= dt
		if f.combo_timer <= 0.0:
			f.combo_timer = 0.0
			f.combo_step = 0

	var aim := _aim(f, input)
	var pressed_slot := _pressed_slot(input)
	if f.hitstop > 0.0:
		if pressed_slot >= 0:
			f.attack_buffer = Tuning.ATTACK_BUFFER_TIME
			f.buffer_slot = pressed_slot
		return

	if f.lunging:
		_check_lunge_hit(world, f)
		if f.lunge_timer <= 0.0:
			f.lunging = false

	if f.echo_active:
		_check_echo_dash_hit(world, f)
		if f.echo_timer <= 0.0:
			_finish_echo_dash(world, f)

	step_attack(world, f, dt)

	# Girdap sürerken başka saldırı başlatılmaz (dash iptal eder); yeni basışlar tamponlanır.
	if f.whirl_timer > 0.0 or f.slamming:
		if pressed_slot >= 0:
			f.attack_buffer = Tuning.ATTACK_BUFFER_TIME
			f.buffer_slot = pressed_slot
		return

	if f.attack_phase != PHASE_NONE:
		if pressed_slot >= 0:
			f.attack_buffer = Tuning.ATTACK_BUFFER_TIME
			f.buffer_slot = pressed_slot
		_try_chain(world, f, aim)
		return

	var want_attack := input.attack or (f.attack_buffer > 0.0 and f.buffer_slot == 0)
	var want_s1 := input.special or (f.attack_buffer > 0.0 and f.buffer_slot == 1)
	var want_s2 := input.special2 or (f.attack_buffer > 0.0 and f.buffer_slot == 2)

	if want_attack and f.attack_cd <= 0.0:
		var is_ds := f.dash_timer > 0.0 or f.dash_strike_ready > 0.0
		if is_ds:
			if f.dash_timer > 0.0:
				f.dash_timer = 0.0
				f.vel *= 0.45
			f.dash_strike_ready = 0.0
		_start_attack(world, f, _basic_kind(f.char_id), aim, 0, is_ds)
	elif want_s1 and f.special_cd <= 0.0:
		_start_attack(world, f, f.special1_id, aim, 1)
	elif want_s2 and f.special2_cd <= 0.0:
		_start_attack(world, f, f.special2_id, aim, 2)
	elif pressed_slot >= 0:
		f.attack_buffer = Tuning.ATTACK_BUFFER_TIME
		f.buffer_slot = pressed_slot


static func _basic_kind(char_id: StringName) -> StringName:
	match char_id:
		&"chain": return &"swing"
		&"earth": return &"rock"
		&"blade": return &"combo"
		&"archer": return &"arrow"
	return &"combo"


static func _pressed_slot(input: InputFrame) -> int:
	if input.attack:
		return 0
	if input.special:
		return 1
	if input.special2:
		return 2
	return -1


static func _slot_cd(f: Fighter, slot: int) -> float:
	if slot == 1:
		return f.special_cd
	if slot == 2:
		return f.special2_cd
	return f.attack_cd


## Kombo zincirleme + Kombo → Özel Yetenek iptali (recovery kesip hemen özel yetenek çıkar!).
static func _try_chain(world: World, f: Fighter, aim: Vector2) -> void:
	if f.attack_phase != PHASE_RECOVERY or f.attack_buffer <= 0.0:
		return
	if f.buffer_slot == 0:
		if not is_combo(f, f.attack_kind):
			return
		if f.attack_step >= combo_length(f, f.attack_kind) - 1:
			return
		_start_attack(world, f, f.attack_kind, aim, 0)
	elif f.buffer_slot == 1 and f.special_cd <= 0.0 and is_combo(f, f.attack_kind):
		_start_attack(world, f, f.special1_id, aim, 1)
	elif f.buffer_slot == 2 and f.special2_cd <= 0.0 and is_combo(f, f.attack_kind):
		_start_attack(world, f, f.special2_id, aim, 2)


static func is_combo(f: Fighter, kind: StringName) -> bool:
	return kind != &"" and f.def.get("%s_damage" % kind) is Array


static func combo_length(f: Fighter, kind: StringName) -> int:
	return (f.def["%s_damage" % kind] as Array).size() if is_combo(f, kind) else 1


static func step_value(f: Fighter, kind: StringName, name: String, fallback: Variant = null) -> Variant:
	if is_combo(f, kind):
		var key := "%s%d_%s" % [kind, clampi(f.attack_step, 0, combo_length(f, kind) - 1) + 1, name]
		if f.def.has(key):
			return f.def[key]
	return f.def.get("%s_%s" % [kind, name], fallback)


static func hit_damage(f: Fighter, kind: StringName) -> int:
	var d: Variant = f.def["%s_damage" % kind]
	var base: int
	if d is Array:
		base = int((d as Array)[clampi(f.attack_step, 0, (d as Array).size() - 1)])
	else:
		base = int(d)
	if f.attack_is_dash_strike:
		base += Tuning.DASH_STRIKE_BONUS_DMG
	return base


static func phase_duration(f: Fighter, kind: StringName, phase: int) -> float:
	var v: Variant = step_value(f, kind, _PHASE_NAMES[phase])
	if v != null:
		return float(v) * Tuning.ATTACK_TIME_SCALE
	if kind == &"lunge" and phase == PHASE_ACTIVE:
		return lunge_duration(f)
	return 0.0


static func lunge_duration(f: Fighter) -> float:
	return f.def.lunge_time * Tuning.ATTACK_TIME_SCALE


## Saldırıyı başlatır: hazırlık evresi, bekleme süresi, nişan kaydı.
static func _start_attack(world: World, f: Fighter, kind: StringName, aim: Vector2, slot := 0, dash_strike := false) -> void:
	f.swap_window = 0.0
	if slot == 0:
		match kind:
			&"swing": f.attack_cd = f.def.swing_cd
			&"rock": f.attack_cd = f.def.rock_cd
			&"combo": f.attack_cd = f.def.combo_hit_cd
			&"arrow": f.attack_cd = f.def.arrow_cd
	elif slot == 1:
		f.special_cd = CharacterDefs.ability_cooldown(f.def, kind) * f.cd_mult()
	elif slot == 2:
		f.special2_cd = CharacterDefs.ability_cooldown(f.def, kind) * f.cd_mult()
	f.attack_kind = kind
	f.attack_phase = PHASE_WINDUP
	f.attack_t = 0.0
	f.attack_aim = aim
	f.attack_step = f.combo_step if is_combo(f, kind) else 0
	f.attack_is_dash_strike = dash_strike
	f.attack_hit_ids.clear()
	f.clash_ids.clear()
	f.attack_buffer = 0.0
	f.buffer_slot = 0
	world.events.append({"type": "attack_start", "source": f.id, "kind": kind, "dir": aim, "dash_strike": dash_strike})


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
				_root_move(world, f, f.root_left)
				f.attack_phase = PHASE_RECOVERY
			_:
				f.attack_kind = &""
				f.attack_phase = PHASE_NONE
				f.attack_t = 0.0
				f.attack_is_dash_strike = false
				f.attack_hit_ids.clear()
				f.clash_ids.clear()


static func _enter_active(world: World, f: Fighter) -> void:
	var aim := f.attack_aim
	world.events.append({"type": "attack", "source": f.id, "kind": f.attack_kind, "dir": aim, "dash_strike": f.attack_is_dash_strike})
	var dur := phase_duration(f, f.attack_kind, PHASE_ACTIVE)
	f.root_left = _root_distance(f)
	f.root_speed = f.root_left / dur if dur > 0.0 else 0.0
	if is_combo(f, f.attack_kind):
		f.combo_step = (f.attack_step + 1) % combo_length(f, f.attack_kind)
		f.combo_timer = f.def["%s_window" % f.attack_kind]
	match f.attack_kind:
		&"lunge":
			f.lunge_timer = lunge_duration(f)
			f.lunge_vel = aim * (f.def.lunge_distance / lunge_duration(f))
			f.lunging = true
			f.lunge_hit = false
			f.lunge_hit_ids.clear()
		&"crescent":
			# Kısa nişan yönlü sıçrama: havada veya yerde geniş alan kesisi!
			var leap: float = float(f.def.crescent_leap)
			f.root_left = leap * 0.45
			f.root_speed = f.root_left / maxf(dur, 0.01)
			f.vel.y = minf(f.vel.y, -260.0)
		&"echo":
			var edur := maxf(dur, 0.05)
			f.echo_timer = edur
			f.echo_vel = aim * (float(f.def.echo_distance) / edur)
			f.echo_start = f.center()
			f.echo_active = true
			f.echo_hit_ids.clear()
		&"hook": _hook(world, f, aim)
		&"whirl": _start_whirl(world, f, aim)
		&"anchor": _anchor(world, f, aim)
		&"rock": _rock(world, f, aim, f.attack_is_dash_strike)
		&"wall": _earth_wall(world, f, aim)
		&"fissure": _start_fissure(world, f, aim)
		&"orbit": _start_orbit(world, f)
		&"arrow": _arrow(world, f, aim, f.attack_is_dash_strike)
		&"volley": _volley(world, f, aim)
		&"vault": _vault(world, f, aim)
		&"caltrop": _caltrop(world, f, aim)


static func _active_tick(world: World, f: Fighter, dt: float) -> void:
	_root_move(world, f, minf(f.root_left, f.root_speed * dt))
	match f.attack_kind:
		&"swing", &"combo":
			var shape := melee_shape(f, f.attack_kind)
			_melee_hit(world, f, shape.x, shape.y, hit_damage(f, f.attack_kind), f.attack_kind)
		&"crescent":
			var shape := melee_shape(f, &"crescent")
			_melee_hit(world, f, shape.x, shape.y, int(f.def.crescent_damage), &"crescent")
			_slice_projectiles(world, f, shape.x)


static func is_finisher(f: Fighter) -> bool:
	return is_combo(f, f.attack_kind) and f.attack_step >= combo_length(f, f.attack_kind) - 1


## Yakın saldırının o anki vuruşunun vuruş alanı: (menzil gövde merkezinden px, yay açısı derece).
static func melee_shape(f: Fighter, kind: StringName) -> Vector2:
	var reach := 0.0
	var arc := 0.0
	match kind:
		&"swing":
			reach = float(step_value(f, kind, "range"))
			arc = float(step_value(f, kind, "arc_deg"))
		&"combo":
			reach = float(step_value(f, kind, "range")) + f.size().x * 0.5
			arc = float(step_value(f, kind, "arc_deg"))
		&"crescent":
			reach = float(f.def.crescent_radius)
			arc = float(f.def.crescent_arc_deg)
		_:
			return Vector2.ZERO
	if f.attack_is_dash_strike:
		reach *= Tuning.DASH_STRIKE_REACH_MULT
	if f.has_ferman(&"heavy_impact"):
		reach *= 1.25
	return Vector2(reach, arc)


static func _root_distance(f: Fighter) -> float:
	var base := float(step_value(f, f.attack_kind, "root", 0.0))
	if f.attack_is_dash_strike and base > 0.0:
		return base * 1.25
	return base


static func _root_move(world: World, f: Fighter, amount: float) -> void:
	if amount <= 0.0:
		return
	f.root_left = maxf(f.root_left - amount, 0.0)
	var side := signf(f.attack_aim.x) if absf(f.attack_aim.x) >= 0.05 else float(f.facing)
	var r := GridPhysics.move_box(world.map, f.pos, f.size(), Vector2(side * amount, 0.0), 1.0, world.blockers_for(f), true)
	f.pos.x = r.pos.x


static func _melee_hit(world: World, f: Fighter, reach: float, arc_deg: float, damage: int, kind: StringName) -> void:
	var half := deg_to_rad(arc_deg) * 0.5
	var enemy_walls := _enemy_wall_rects(world, f.team)
	var heavy := is_finisher(f) or kind == &"crescent"
	# Rakip toprak duvarlarına ve harita barikatlarına vurup kırabilme
	for wall in world.walls:
		if wall.team == f.team:
			continue
		var wid: int = -int(wall.id)
		if f.attack_hit_ids.has(wid):
			continue
		var wpt := _arc_point_on_rect(f.center(), wall.rect, f.attack_aim, reach, half)
		if wpt != Vector2.INF:
			f.attack_hit_ids.append(wid)
			world.damage_wall(wall, damage)
	for b in world.barricades:
		if int(b.hp) <= 0:
			continue
		var bid: int = -100000 - int(b.id)
		if f.attack_hit_ids.has(bid):
			continue
		var bpt := _arc_point_on_rect(f.center(), b.rect, f.attack_aim, reach, half)
		if bpt != Vector2.INF:
			f.attack_hit_ids.append(bid)
			world.damage_barricade(b, damage)

	for e in _enemies(world, f):
		if f.attack_hit_ids.has(e.id):
			continue
		# Hem Kılıççı hem Zincirci hem Hilal artık gövde kutusunun herhangi bir noktasına değince vurur!
		var target := _arc_point_on_rect(f.center(), e.rect(), f.attack_aim, reach, half)
		if target == Vector2.INF or _line_blocked(world, f.center(), target, enemy_walls):
			continue
		# Silah Çarpışması (Clash): iki yakın dövüşçü aynı aktif evrede (ya da aynı karedeki hazırlık sonunda) çarpışırsa!
		var e_clashing := false
		if CLASH_KINDS.has(kind) and CLASH_KINDS.has(e.attack_kind) and not f.clash_ids.has(e.id) and not e.clash_ids.has(f.id):
			if e.attack_phase == PHASE_ACTIVE:
				e_clashing = true
			elif e.attack_phase == PHASE_WINDUP:
				var rem := phase_duration(e, e.attack_kind, PHASE_WINDUP) - e.attack_t
				e_clashing = rem <= (1.5 / Tuning.TICK_RATE)
		if e_clashing:
			var e_shape := melee_shape(e, e.attack_kind)
			var e_half := deg_to_rad(e_shape.y) * 0.5
			if _arc_point_on_rect(e.center(), f.rect(), e.attack_aim, e_shape.x, e_half) != Vector2.INF:
				_trigger_clash(world, f, e)
				continue
		f.attack_hit_ids.append(e.id)
		var contact := _contact_point(f.center(), e.rect())
		world.apply_damage(e, damage, f, f.attack_aim, kind, contact, heavy)
		if not e.alive or not e.can_be_hit():
			continue
		# Kılıççı Kanama Patlatma sinerjisi: bitirici vuruş kanayan hedefte tüm kanamayı patlatır!
		if kind == &"combo" and is_finisher(f) and e.bleed_time > 0.0:
			_detonate_bleed(world, f, e)
		var push: float = float(step_value(f, kind, "knockback", 0.0))
		if push > 0.0 and e.alive:
			_knockback(f, e, push, heavy)


static func _trigger_clash(world: World, a: Fighter, b: Fighter) -> void:
	a.attack_hit_ids.append(b.id)
	b.attack_hit_ids.append(a.id)
	a.clash_ids.append(b.id)
	b.clash_ids.append(a.id)
	a.hitstop = maxf(a.hitstop, Tuning.CLASH_HITSTOP)
	b.hitstop = maxf(b.hitstop, Tuning.CLASH_HITSTOP)
	var dir_x := signf(b.center().x - a.center().x)
	if dir_x == 0.0:
		dir_x = 1.0
	a.vel.x = -dir_x * Tuning.CLASH_RECOIL
	b.vel.x = dir_x * Tuning.CLASH_RECOIL
	world.events.append({"type": "clash", "a": a.id, "b": b.id, "pos": (a.center() + b.center()) * 0.5})


## Kanama Patlatma: kalan kanama tiklerini + bonus patlama hasarını tek seferde vurur.
static func _detonate_bleed(world: World, src: Fighter, target: Fighter) -> void:
	var rem_ticks := ceili(target.bleed_time / maxf(target.bleed_interval, 0.1))
	var burst := int(round(rem_ticks * target.bleed_per_tick)) + int(src.def.get("lunge_detonate_bonus", 10))
	target.clear_bleed()
	world.apply_damage(target, burst, src, src.attack_aim, &"bleed_detonate", target.center(), true)
	world.events.append({"type": "bleed_detonate", "target": target.id, "source": src.id, "pos": target.center(), "amount": burst})


## Bitirici itmesi: rakip saldırandan uzağa itilir; ağır vuruş hafif yukarı kaldırır.
static func _knockback(f: Fighter, e: Fighter, distance: float, pop_up := false) -> void:
	var side := signf(e.center().x - f.center().x)
	if side == 0.0:
		side = signf(f.attack_aim.x) if absf(f.attack_aim.x) >= 0.05 else float(f.facing)
	e.pull_vel = Vector2(side * Tuning.KNOCKBACK_SPEED, -Tuning.FINISHER_POP_UP if pop_up else 0.0)
	e.pull_timer = distance / Tuning.KNOCKBACK_SPEED
	e.pull_kind = &"knockback"
	e.pull_source_id = f.id


## Hilal Süpürmesi: menzil içindeki rakip mermilerini kesip yok eder!
static func _slice_projectiles(world: World, f: Fighter, radius: float) -> void:
	var c := f.center()
	var kept: Array = []
	for p in world.projectiles:
		if p.team != f.team and p.kind != "hook" and (p.pos as Vector2).distance_to(c) <= radius + float(p.radius):
			world.events.append({"type": "deflect", "source": f.id, "pos": p.pos, "kind": p.kind})
			continue
		kept.append(p)
	world.projectiles = kept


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
		for id in wall.ignore_ids.duplicate():
			var other: Fighter = world.fighters.get(id)
			if other == null or not other.rect().intersects(wall.rect):
				wall.ignore_ids.erase(id)
		kept_walls.append(wall)
	world.walls = kept_walls


## Sürekli yetenekler (Zincir Girdabı, Dönen Taş Çemberi, Kanca Görüş Hattı) ve alan tehlikeleri (Yer Yarığı, Yankı Kesisi).
static func step_abilities(world: World, dt: float) -> void:
	var ids := world.fighters.keys()
	ids.sort()
	for id in ids:
		var f: Fighter = world.fighters[id]
		if f.alive:
			step_fighter_abilities(world, f, dt)

	# Alan tehlikeleri (Yer Yarığı ve Yankı Kesisi)
	var kept_hazards: Array = []
	for h in world.hazards:
		if _step_hazard(world, h, dt):
			kept_hazards.append(h)
	world.hazards = kept_hazards


## Tek dövüşçünün sürekli yetenek adımı (step_abilities ve ağ tahmini ortak kullanır).
static func step_fighter_abilities(world: World, f: Fighter, dt: float) -> void:
	# Kanca çekişinde görüş hattı koparsa çekiş biter.
	if f.pull_timer > 0.0 and f.pull_kind == &"hook_enemy":
		var owner_f: Fighter = world.fighters.get(f.pull_source_id)
		if owner_f == null or not owner_f.alive \
				or _line_blocked(world, owner_f.center(), f.center(), _enemy_wall_rects(world, owner_f.team)):
			f.pull_timer = 0.0
			f.pull_kind = &""
			f.pull_source_id = -1
	if f.whirl_timer > 0.0:
		_step_whirl(world, f, dt)
	if f.orbit_timer > 0.0:
		_step_orbit(world, f, dt)


# --- Yardımcılar -------------------------------------------------------

static func _aim(f: Fighter, input: InputFrame) -> Vector2:
	if input.aim.length() > 0.1:
		return input.aim.normalized()
	return Vector2(f.facing, 0)


static func _arc_point_on_rect(origin: Vector2, r: Rect2, dir: Vector2, range_px: float, half_arc: float) -> Vector2:
	var pts: Array[Vector2] = [Vector2(clampf(origin.x, r.position.x, r.end.x), clampf(origin.y, r.position.y, r.end.y))]
	for sy in 3:
		for sx in 3:
			pts.append(r.position + r.size * Vector2(sx * 0.5, sy * 0.5))
	for p in pts:
		if _in_arc(origin, p, dir, range_px, half_arc):
			return p
	return Vector2.INF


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
	for b in world.barricades:
		if int(b.hp) > 0:
			out.append(b.rect)
	return out


static func _spawn_projectile(world: World, f: Fighter, kind: String, dir: Vector2, speed: float, radius: float, max_range: float, extra := {}) -> void:
	var p := {
		"id": world.new_entity_id(), "kind": kind, "owner_id": f.id, "team": f.team,
		"pos": f.center(), "vel": dir * speed, "radius": radius,
		"traveled": 0.0, "max_range": max_range,
	}
	p.merge(extra)
	world.projectiles.append(p)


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


## p noktasının a-b doğru parçasına en yakın uzaklığı.
static func _point_segment_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)


# --- Zincirci ----------------------------------------------------------

static func _hook(world: World, f: Fighter, aim: Vector2) -> void:
	_spawn_projectile(world, f, "hook", aim, f.def.hook_speed, f.def.hook_radius, f.def.hook_range, {
		"damage": f.def.hook_damage, "pull_speed": f.def.hook_pull_speed,
		"stop_gap": f.def.hook_stop_gap, "max_pull_time": f.def.hook_max_pull_time,
	})


static func _hook_pull_enemy(p: Dictionary, owner_f: Fighter, e: Fighter) -> void:
	var d := owner_f.center() - e.center()
	var speed: float = p.pull_speed
	e.pull_vel = d.normalized() * speed
	e.pull_timer = clampf((d.length() - p.stop_gap) / speed, 0.0, p.max_pull_time)
	e.pull_kind = &"hook_enemy"
	e.pull_source_id = owner_f.id


static func _hook_pull_owner(p: Dictionary, owner_f: Fighter, point: Vector2) -> void:
	var d := point - owner_f.center()
	var speed: float = p.pull_speed
	if d.length() < 0.001:
		return
	owner_f.pull_vel = d.normalized() * speed
	owner_f.pull_timer = minf(d.length() / speed, p.max_pull_time)
	owner_f.pull_kind = &"hook_wall"
	owner_f.pull_source_id = owner_f.id


## Zincir Girdabı: serbestçe yürüyüp zıplarken 360° dönen zincir kasırgası!
static func _start_whirl(world: World, f: Fighter, aim: Vector2) -> void:
	f.whirl_timer = float(f.def.whirl_duration)
	f.whirl_tick = 0.0  # ilk vuruş anında başlasın
	f.whirl_aim = aim
	world.events.append({"type": "whirl_start", "source": f.id, "pos": f.center()})


static func _step_whirl(world: World, f: Fighter, dt: float) -> void:
	f.whirl_timer -= dt
	f.whirl_tick -= dt
	var final_hit := f.whirl_timer <= 0.0
	if f.whirl_tick <= 0.0 or final_hit:
		f.whirl_tick = float(f.def.whirl_tick)
		var rad: float = float(f.def.whirl_radius)
		var dmg: int = int(f.def.whirl_finisher_damage) if final_hit else int(f.def.whirl_damage)
		var enemy_walls := _enemy_wall_rects(world, f.team)
		for wall in world.walls:
			if wall.team != f.team and _contact_point(f.center(), wall.rect).distance_to(f.center()) <= rad:
				world.damage_wall(wall, dmg)
		for b in world.barricades:
			if int(b.hp) > 0 and _contact_point(f.center(), b.rect).distance_to(f.center()) <= rad:
				world.damage_barricade(b, dmg)
		for e in _enemies(world, f):
			var contact := _contact_point(f.center(), e.rect())
			if contact.distance_to(f.center()) <= rad and not _line_blocked(world, f.center(), contact, enemy_walls):
				var push_dir := (e.center() - f.center()).normalized()
				if push_dir == Vector2.ZERO:
					push_dir = f.whirl_aim
				world.apply_damage(e, dmg, f, push_dir, &"whirl", contact, final_hit)
				if final_hit and e.alive:
					_knockback(f, e, float(f.def.whirl_knockback), true)
	if final_hit:
		f.whirl_timer = 0.0


## Mıhlı Çapa: rakibi zincirle bir noktaya bağlar (dash atsa bile kaçamaz).
static func _anchor(world: World, f: Fighter, aim: Vector2) -> void:
	_spawn_projectile(world, f, "anchor", aim, f.def.anchor_speed, f.def.anchor_radius, f.def.anchor_range, {
		"damage": f.def.anchor_damage,
		"tether_radius": f.def.anchor_tether_radius,
		"tether_duration": f.def.anchor_duration,
	})


# --- Toprakçı ----------------------------------------------------------

static func _rock(world: World, f: Fighter, aim: Vector2, empowered := false) -> void:
	var dmg: int = int(f.def.rock_damage) + (Tuning.DASH_STRIKE_BONUS_DMG if empowered else 0)
	var spd: float = float(f.def.rock_speed) * (1.15 if empowered else 1.0)
	_spawn_projectile(world, f, "rock", aim, spd, f.def.rock_radius, f.def.rock_range, {"damage": dmg})


static func _earth_wall(world: World, f: Fighter, aim: Vector2) -> void:
	var side := int(signf(aim.x))
	if side == 0:
		side = f.facing
	var size: Vector2 = f.def.wall_size
	var cx: float = f.pos.x + side * (f.size().x * 0.5 + size.x * 0.5 + f.def.wall_gap)
	var bottom := _ground_y(world.map, cx, f.pos.y)
	var rect := Rect2(cx - size.x * 0.5, bottom - size.y, size.x, size.y)
	var ignore: Array[int] = []
	var pop_vel: float = float(f.def.get("wall_pop_vel", 520.0))
	for e in _enemies(world, f):
		if e.rect().intersects(rect):
			ignore.append(e.id)
			if pop_vel > 0.0:
				e.vel.y = minf(e.vel.y, -pop_vel)
	var max_hp := int(f.def.get("wall_hp", 65))
	world.walls.append({
		"id": world.new_entity_id(), "team": f.team, "rect": rect,
		"life": f.def.wall_life, "hp": max_hp, "max_hp": max_hp, "ignore_ids": ignore,
	})


static func _ground_y(map: MapData, x: float, y: float) -> float:
	var t := Tuning.TILE
	var cx := floori(x / t)
	for cy in range(floori(y / t), map.height):
		if map.tile_at(cx, cy) != MapData.EMPTY:
			return float(cy * t)
	return y


## Toprakçı Yer Yarığı: havadaysa hızla yere çakılır, yerdeyse hemen iki yana taş dalgaları salar!
static func _start_fissure(world: World, f: Fighter, aim: Vector2) -> void:
	f.slam_aim = aim
	if not f.on_floor:
		f.slamming = true
	else:
		spawn_fissure_waves(world, f)


static func spawn_fissure_waves(world: World, f: Fighter) -> void:
	var dmg: int = int(f.def.fissure_damage)
	var rng: float = float(f.def.fissure_range)
	var spd: float = float(f.def.fissure_speed)
	var h: float = float(f.def.fissure_height)
	var launch: float = float(f.def.fissure_launch)
	world.events.append({"type": "fissure_slam", "source": f.id, "pos": f.pos})
	for dir_x in [-1.0, 1.0]:
		world.hazards.append({
			"id": world.new_entity_id(), "kind": "fissure",
			"owner_id": f.id, "team": f.team,
			"pos": f.pos, "dir": dir_x, "traveled": 0.0, "max_range": rng,
			"speed": spd, "height": h, "damage": dmg, "launch": launch,
			"hit_ids": [],
		})


## Toprakçı Dönen Taş Çemberi: 3 yörünge taşı yaklaşana vurur ve rakip mermileri engeller!
static func _start_orbit(world: World, f: Fighter) -> void:
	f.orbit_timer = float(f.def.orbit_duration)
	f.orbit_angle = 0.0
	f.orbit_hits.clear()
	world.events.append({"type": "orbit_start", "source": f.id, "pos": f.center()})


static func _step_orbit(world: World, f: Fighter, dt: float) -> void:
	f.orbit_timer -= dt
	if f.orbit_timer <= 0.0:
		f.orbit_timer = 0.0
		f.orbit_hits.clear()
		return
	f.orbit_angle += float(f.def.orbit_speed) * dt
	for eid in f.orbit_hits.keys():
		f.orbit_hits[eid] -= dt
		if f.orbit_hits[eid] <= 0.0:
			f.orbit_hits.erase(eid)
	var count := int(f.def.orbit_count)
	var rad := float(f.def.orbit_radius)
	var dmg := int(f.def.orbit_damage)
	var hit_cd := float(f.def.orbit_hit_cd)
	var stone_r := 18.0
	var c := f.center()
	var positions: Array[Vector2] = []
	for i in count:
		var a := f.orbit_angle + TAU * float(i) / float(count)
		positions.append(c + Vector2.from_angle(a) * rad)
	# Dönen taşlar yakındaki düşmanlara vurur
	for e in _enemies(world, f):
		if f.orbit_hits.has(e.id):
			continue
		for sp in positions:
			if _contact_point(sp, e.rect()).distance_to(sp) <= stone_r:
				f.orbit_hits[e.id] = hit_cd
				var push := (e.center() - c).normalized()
				world.apply_damage(e, dmg, f, push, &"orbit", sp, false)
				if e.alive:
					e.vel.x += signf(push.x if absf(push.x) > 0.1 else float(f.facing)) * 220.0
				break
	# Rakip kayaları ve okları engelle
	var kept: Array = []
	for p in world.projectiles:
		var blocked := false
		if p.team != f.team and (p.kind == "rock" or p.kind == "arrow"):
			for sp in positions:
				if (p.pos as Vector2).distance_to(sp) <= stone_r + float(p.radius):
					blocked = true
					world.events.append({"type": "deflect", "source": f.id, "pos": p.pos, "kind": p.kind})
					break
		if not blocked:
			kept.append(p)
	world.projectiles = kept


# --- Kılıççı -----------------------------------------------------------

static func _check_lunge_hit(world: World, f: Fighter) -> void:
	var zone := f.rect().grow(Tuning.LUNGE_HIT_MARGIN)
	for e in _enemies(world, f):
		if f.lunge_hit_ids.has(e.id) or not zone.intersects(e.rect()):
			continue
		f.lunge_hit_ids.append(e.id)
		world.apply_damage(e, f.def.lunge_damage, f, f.lunge_vel.normalized(), &"lunge", e.center(), true)
		if e.alive and e.can_be_hit():
			apply_bleed(e, f)
		if not f.lunge_hit:
			f.lunge_hit = true
			f.try_hit_refill()


static func _check_echo_dash_hit(world: World, f: Fighter) -> void:
	var zone := f.rect().grow(Tuning.LUNGE_HIT_MARGIN + 6.0)
	for e in _enemies(world, f):
		if f.echo_hit_ids.has(e.id) or not zone.intersects(e.rect()):
			continue
		f.echo_hit_ids.append(e.id)
		world.apply_damage(e, int(f.def.echo_damage), f, f.echo_vel.normalized(), &"echo", e.center(), false)


static func _finish_echo_dash(world: World, f: Fighter) -> void:
	f.echo_active = false
	var start := f.echo_start
	var end := f.center()
	if start.distance_to(end) < 12.0:
		end = start + f.attack_aim * 48.0
	world.hazards.append({
		"id": world.new_entity_id(), "kind": "echo_line",
		"owner_id": f.id, "team": f.team,
		"a": start, "b": end,
		"timer": float(f.def.echo_delay), "max_timer": float(f.def.echo_delay),
		"width": float(f.def.echo_width), "damage": int(f.def.echo_burst_damage),
	})


static func apply_bleed(e: Fighter, src: Fighter) -> void:
	e.bleed_time = src.def.lunge_bleed_time
	e.bleed_interval = src.def.lunge_bleed_interval
	e.bleed_tick = e.bleed_interval
	e.bleed_per_tick = float(e.def.hp) * src.def.lunge_bleed_pct
	e.bleed_source = src.id


static func step_bleed(world: World, f: Fighter, dt: float) -> void:
	if f.bleed_time <= 0.0:
		return
	f.bleed_time -= dt
	f.bleed_tick -= dt
	if f.bleed_tick <= _EPS:
		f.bleed_tick += f.bleed_interval
		f.bleed_carry += f.bleed_per_tick
		var dmg := floori(f.bleed_carry + _EPS)
		f.bleed_carry = maxf(f.bleed_carry - dmg, 0.0)
		if dmg > 0:
			world.apply_damage(f, dmg, world.fighters.get(f.bleed_source), Vector2.ZERO, &"bleed", f.center())
	if f.alive and f.bleed_time <= _EPS:
		f.clear_bleed()


# --- Alan tehlikeleri (Hazards) ----------------------------------------

static func _step_hazard(world: World, h: Dictionary, dt: float) -> bool:
	var owner_f: Fighter = world.fighters.get(h.owner_id)
	match h.kind:
		"fissure":
			var step_dist: float = float(h.speed) * dt
			h.pos = Vector2(h.pos.x + float(h.dir) * step_dist, h.pos.y)
			h.traveled += step_dist
			if h.traveled >= float(h.max_range):
				return false
			# Katı duvara çarparsa durur
			if world.map.is_solid_at(Vector2(h.pos.x, h.pos.y - 16.0)):
				return false
			var box := Rect2(h.pos.x - 24.0, h.pos.y - float(h.height), 48.0, float(h.height))
			for id in world.fighters:
				var e: Fighter = world.fighters[id]
				if not e.alive or e.team == h.team or (h.hit_ids as Array).has(e.id):
					continue
				if e.rect().intersects(box):
					(h.hit_ids as Array).append(e.id)
					world.apply_damage(e, int(h.damage), owner_f, Vector2(float(h.dir), -0.8).normalized(), &"fissure", e.center(), true)
					if e.alive and e.can_be_hit():
						e.vel.y = minf(e.vel.y, -float(h.launch))
						e.vel.x += float(h.dir) * 200.0
			return true
		"echo_line":
			h.timer -= dt
			if h.timer > 0.0:
				return true
			# Gecikmeli Yankı Patlaması!
			var a: Vector2 = h.a
			var b: Vector2 = h.b
			var dir := (b - a).normalized()
			var half_w: float = float(h.width) * 0.5
			world.events.append({"type": "echo_burst", "source": h.owner_id, "team": h.team, "a": a, "b": b})
			for id in world.fighters:
				var e: Fighter = world.fighters[id]
				if not e.alive or e.team == h.team:
					continue
				if _point_segment_dist(e.center(), a, b) <= half_w + maxf(e.size().x, e.size().y) * 0.35:
					world.apply_damage(e, int(h.damage), owner_f, dir, &"echo_burst", e.center(), true)
			return false
		"flame_trail":
			h.timer -= dt
			if float(h.timer) <= 0.0:
				return false
			h.tick -= dt
			if float(h.tick) <= 0.0:
				h.tick = 0.25
				var a: Vector2 = h.a
				var b: Vector2 = h.b
				for id in world.fighters:
					var e: Fighter = world.fighters[id]
					if not e.alive or e.team == h.team:
						continue
					if _point_segment_dist(e.center(), a, b) <= 32.0:
						world.apply_damage(e, int(h.damage), owner_f, Vector2.ZERO, &"flame", e.center(), false)
			return true
		"caltrop":
			h.timer -= dt
			if float(h.timer) <= 0.0:
				return false
			var pos: Vector2 = h.pos
			var rad: float = float(h.radius)
			var box := Rect2(pos.x - rad, pos.y - 22.0, rad * 2.0, 26.0)
			for id in world.fighters:
				var e: Fighter = world.fighters[id]
				if not e.alive or e.team == h.team or (h.hit_ids as Array).has(e.id):
					continue
				if e.rect().intersects(box):
					(h.hit_ids as Array).append(e.id)
					world.apply_damage(e, int(h.damage), owner_f, Vector2.UP, &"caltrop", pos, false)
					if e.alive and e.can_be_hit():
						e.slow_timer = maxf(e.slow_timer, float(h.slow_time))
						e.slow_mult = minf(e.slow_mult, float(h.slow_mult))
			return true
	return false


# --- Kemankeş ----------------------------------------------------------

static func _arrow(world: World, f: Fighter, aim: Vector2, empowered := false) -> void:
	var dmg: int = int(f.def.arrow_damage) + (Tuning.DASH_STRIKE_BONUS_DMG if empowered else 0)
	var spd: float = float(f.def.arrow_speed) * (1.15 if empowered else 1.0)
	_spawn_projectile(world, f, "arrow", aim, spd, float(f.def.arrow_radius), float(f.def.arrow_range), {
		"damage": dmg, "knockback": 0.0,
	})


static func _volley(world: World, f: Fighter, aim: Vector2) -> void:
	var base_a := aim.angle()
	var spread := deg_to_rad(float(f.def.volley_spread_deg))
	for k in [-1.0, 0.0, 1.0]:
		var dir := Vector2.from_angle(base_a + k * spread)
		_spawn_projectile(world, f, "arrow", dir, float(f.def.volley_speed), float(f.def.volley_radius), float(f.def.volley_range), {
			"damage": int(f.def.volley_damage), "knockback": 0.0,
		})


static func _vault(world: World, f: Fighter, aim: Vector2) -> void:
	var back_x := -signf(aim.x) if absf(aim.x) > 0.1 else float(-f.facing)
	f.vel = Vector2(back_x * float(f.def.vault_leap_x), -float(f.def.vault_leap_y))
	f.on_floor = false
	_spawn_projectile(world, f, "arrow", aim, float(f.def.vault_speed), float(f.def.vault_radius), float(f.def.vault_range), {
		"damage": int(f.def.vault_damage), "knockback": float(f.def.vault_knockback),
	})


static func _caltrop(world: World, f: Fighter, aim: Vector2) -> void:
	var side := signf(aim.x) if absf(aim.x) > 0.1 else float(f.facing)
	var cx := f.pos.x + side * 44.0
	var gy := _ground_y(world.map, cx, f.pos.y)
	world.hazards.append({
		"id": world.new_entity_id(), "kind": "caltrop",
		"owner_id": f.id, "team": f.team,
		"pos": Vector2(cx, gy), "radius": float(f.def.caltrop_radius),
		"timer": float(f.def.caltrop_duration), "max_timer": float(f.def.caltrop_duration),
		"damage": int(f.def.caltrop_damage),
		"slow_time": float(f.def.caltrop_slow_time), "slow_mult": float(f.def.caltrop_slow_mult),
		"hit_ids": [],
	})


# --- Mermi ilerletme ---------------------------------------------------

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
		match p.kind:
			"hook":
				if _hook_step_hit(world, p, owner_f, box, enemy_walls):
					return false
			"anchor":
				if _anchor_step_hit(world, p, owner_f, box, enemy_walls):
					return false
			"arrow":
				if _arrow_step_hit(world, p, owner_f, box, enemy_walls):
					return false
			_:
				if _rock_step_hit(world, p, owner_f, box, enemy_walls):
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
		if e.rect().intersects(box):
			var could_hit := e.can_be_hit()
			world.apply_damage(e, p.damage, owner_f, Vector2.ZERO, &"hook", p.pos)
			if could_hit and e.alive:
				_hook_pull_enemy(p, owner_f, e)
			return true
	if _blocked(world, box, enemy_walls):
		_hook_pull_owner(p, owner_f, p.pos)
		return true
	return false


static func _anchor_step_hit(world: World, p: Dictionary, owner_f: Fighter, box: Rect2, enemy_walls: Array[Rect2]) -> bool:
	for e in _enemies(world, owner_f):
		if e.rect().intersects(box):
			var could_hit := e.can_be_hit()
			world.apply_damage(e, p.damage, owner_f, (p.vel as Vector2).normalized(), &"anchor", p.pos, true)
			if could_hit and e.alive:
				e.tether_pos = e.center()
				e.tether_radius = float(p.tether_radius)
				e.tether_timer = float(p.tether_duration)
				e.tether_owner = owner_f.id
				world.events.append({"type": "anchor_bind", "target": e.id, "source": owner_f.id, "pos": e.tether_pos})
			return true
	return _blocked(world, box, enemy_walls)


static func _arrow_step_hit(world: World, p: Dictionary, owner_f: Fighter, box: Rect2, enemy_walls: Array[Rect2]) -> bool:
	for e in _enemies(world, owner_f):
		if e.rect().intersects(box):
			var kb: float = float(p.get("knockback", 0.0))
			world.apply_damage(e, int(p.damage), owner_f, (p.vel as Vector2).normalized(), &"arrow", p.pos, kb > 0.0)
			if kb > 0.0 and e.alive:
				_knockback(owner_f, e, kb, false)
			return true
	for wall in world.walls:
		if wall.team != p.team and (wall.rect as Rect2).intersects(box):
			world.damage_wall(wall, int(p.damage))
			return true
	for b in world.barricades:
		if int(b.hp) > 0 and (b.rect as Rect2).intersects(box):
			world.damage_barricade(b, int(p.damage))
			return true
	return _blocked(world, box, enemy_walls)


static func _rock_step_hit(world: World, p: Dictionary, owner_f: Fighter, box: Rect2, enemy_walls: Array[Rect2]) -> bool:
	for e in _enemies(world, owner_f):
		if e.rect().intersects(box):
			world.apply_damage(e, p.damage, owner_f, (p.vel as Vector2).normalized(), &"rock", p.pos)
			return true
	# Sinerji: Toprakçı kendi/dost toprak duvarına kaya atarsa duvar 3 şarapnel kayası olarak öne patlar!
	if not p.get("shard", false):
		for wall in world.walls:
			if wall.team == p.team and (wall.rect as Rect2).intersects(box):
				_shatter_wall(world, owner_f, wall, (p.vel as Vector2).normalized())
				return true
	# Rakip duvarına veya kırılabilir barikata çarparsa hasar ver!
	for wall in world.walls:
		if wall.team != p.team and (wall.rect as Rect2).intersects(box):
			world.damage_wall(wall, int(p.damage))
			return true
	for b in world.barricades:
		if int(b.hp) > 0 and (b.rect as Rect2).intersects(box):
			world.damage_barricade(b, int(p.damage))
			return true
	return _blocked(world, box, enemy_walls)


static func _shatter_wall(world: World, owner_f: Fighter, wall: Dictionary, dir: Vector2) -> void:
	wall.life = 0.0
	var center := (wall.rect as Rect2).get_center()
	var spd: float = float(owner_f.def.get("rock_speed", 1050.0 * Tuning.CHAR_SCALE)) * 0.9
	var dmg: int = int(owner_f.def.get("wall_shatter_damage", 18))
	var rad: float = float(owner_f.def.get("rock_radius", 18.0)) * 0.85
	var max_r: float = float(owner_f.def.get("rock_range", 1400.0)) * 0.65
	var base_a := dir.angle()
	for deg in [-15.0, 0.0, 15.0]:
		var d := Vector2.from_angle(base_a + deg_to_rad(deg))
		world.projectiles.append({
			"id": world.new_entity_id(), "kind": "rock", "owner_id": owner_f.id, "team": owner_f.team,
			"pos": center + d * 24.0, "vel": d * spd, "radius": rad,
			"traveled": 0.0, "max_range": max_r, "damage": dmg, "shard": true,
		})
	world.events.append({"type": "wall_shatter", "source": owner_f.id, "team": wall.team, "pos": center, "dir": dir})
