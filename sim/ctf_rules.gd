class_name CtfRules
extends RefCounted
## Bayrak kapma kuralları, maç süresi ve kazanan. World.step'in 5. adımı.
## Takımlar: 0 = mavi, 1 = kırmızı. winner: -1 sürüyor, 0/1 kazanan, 2 berabere.

const DRAW := 2

var flags: Array[FlagState] = []
var score: Array[int] = [0, 0]
var time_left := Tuning.MATCH_TIME
var overtime := false
var winner := -1
var _map: MapData


func _init(map: MapData) -> void:
	_map = map
	for t in 2:
		var f := FlagState.new()
		f.team = t
		f.pos = map.base_pos[t]
		flags.append(f)


func step(world: World, dt: float) -> void:
	if winner != -1:
		return
	_update_flags(world, dt)

	var ids := world.fighters.keys()
	ids.sort()
	for id in ids:
		var f: Fighter = world.fighters[id]
		if f.alive:
			_touch(world, f)
		if winner != -1:
			return

	time_left -= dt
	if time_left <= 0.0:
		_time_up(world)


## Taşıyan ölünce bayrak ölüm konumunda düşer.
func on_fighter_died(world: World, f: Fighter) -> void:
	if f.carrying == -1:
		return
	_drop(world, flags[f.carrying], f)


func _drop(world: World, flag: FlagState, carrier: Fighter) -> void:
	flag.state = FlagState.DROPPED
	flag.pos = carrier.pos
	flag.vel = Vector2.ZERO
	flag.carrier_id = -1
	flag.drop_timer = Tuning.FLAG_RETURN_TIME
	carrier.carrying = -1
	world.events.append({"type": "drop", "source": carrier.id, "team": flag.team})


func _update_flags(world: World, dt: float) -> void:
	for flag in flags:
		if flag.state == FlagState.CARRIED:
			var c: Fighter = world.fighters.get(flag.carrier_id)
			if c == null or not c.alive:
				if c != null:
					_drop(world, flag, c)
				else:
					_return_home(world, flag)
			else:
				flag.pos = c.pos
		elif flag.state == FlagState.DROPPED:
			flag.vel.y = minf(flag.vel.y + Tuning.GRAVITY * dt, Tuning.MAX_FALL)
			var r := GridPhysics.move_box(_map, flag.pos, Tuning.FLAG_SIZE, flag.vel, dt)
			flag.pos = r.pos
			flag.vel = r.vel
			flag.drop_timer -= dt
			if flag.drop_timer <= 0.0:
				_return_home(world, flag)


func _return_home(world: World, flag: FlagState, announce := true) -> void:
	flag.state = FlagState.AT_BASE
	flag.pos = _map.base_pos[flag.team]
	flag.vel = Vector2.ZERO
	flag.carrier_id = -1
	if announce:
		world.events.append({"type": "return", "team": flag.team})


func _near(point: Vector2, f: Fighter) -> bool:
	var r := f.rect()
	var closest := Vector2(clampf(point.x, r.position.x, r.end.x), clampf(point.y, r.position.y, r.end.y))
	return point.distance_to(closest) <= Tuning.FLAG_PICKUP_RADIUS


func _touch(world: World, f: Fighter) -> void:
	# sayı: taşıyan kendi üssüne girdi
	if f.carrying != -1 and _near(_map.base_pos[f.team], f):
		var flag := flags[f.carrying]
		f.carrying = -1
		_return_home(world, flag, false)
		score[f.team] += 1
		world.events.append({"type": "capture", "source": f.id, "team": f.team})
		if score[f.team] >= Tuning.CAPTURES_TO_WIN or overtime:
			_end(world, f.team)
		return
	for flag in flags:
		if flag.state == FlagState.CARRIED or not _near(flag.pos, f):
			continue
		if flag.team != f.team:
			if f.carrying == -1:
				flag.state = FlagState.CARRIED
				flag.carrier_id = f.id
				flag.vel = Vector2.ZERO
				f.carrying = flag.team
				world.events.append({"type": "pickup", "source": f.id, "team": flag.team})
		elif flag.state == FlagState.DROPPED:
			_return_home(world, flag)


func _time_up(world: World) -> void:
	if score[0] != score[1]:
		_end(world, 0 if score[0] > score[1] else 1)
	elif not overtime:
		overtime = true
		time_left = Tuning.OVERTIME_TIME
	else:
		_end(world, DRAW)


func _end(world: World, w: int) -> void:
	winner = w
	world.events.append({"type": "match_end", "winner": w})
