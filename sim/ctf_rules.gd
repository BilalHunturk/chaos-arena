class_name CtfRules
extends RefCounted
## Bayrak kapma kuralları, maç süresi, CS tarzı devre arası taraf değişimi ve kazanan.
## Takımlar: 0 = mavi, 1 = kırmızı. winner: -1 sürüyor, 0/1 kazanan, 2 berabere.

const DRAW := 2

var flags: Array[FlagState] = []
var score: Array[int] = [0, 0]
var time_left := Tuning.MATCH_TIME
var half := 1  ## 1: ilk yarı, 2: ikinci yarı (taraflar değişti)
var sides_swapped := false
var halftime_enabled := false  ## asimetrik haritalarda süre yarısında taraflar değişir
var overtime := false
var winner := -1
var _map: MapData


func _init(map: MapData) -> void:
	_map = map
	halftime_enabled = map.asymmetric
	for t in 2:
		var f := FlagState.new()
		f.team = t
		f.pos = base_of(t)
		flags.append(f)


## Takımın şu anki harita tarafı: 0 = sol taraf, 1 = sağ taraf.
func side_of(team: int) -> int:
	return (1 - team) if sides_swapped else team


## Takımın şu anki üs konumu (devre arası sonrası taraflar yer değiştirir).
func base_of(team: int) -> Vector2:
	return _map.base_pos[side_of(team)]


## Takımın şu anki doğma noktaları.
func spawns_of(team: int) -> Array:
	return _map.spawns[side_of(team)]


## Takımın şu an savunduğu bölge adı (haritada @zones tanımlıysa).
func zone_of(team: int) -> String:
	if _map.zone_names.size() < 2:
		return ""
	return _map.zone_names[0] if side_of(team) == 0 else _map.zone_names[_map.zone_names.size() - 1]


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
	if halftime_enabled and not sides_swapped and not overtime and time_left <= Tuning.MATCH_TIME * 0.5:
		trigger_halftime(world)
		return
	if time_left <= 0.0:
		_time_up(world)


## Devre arası: taraflar değişir, bayraklar yeni üslerine konur, dövüşçüler yeni tarafta doğar, skor korunur!
func trigger_halftime(world: World) -> void:
	if sides_swapped or winner != -1:
		return
	sides_swapped = true
	half = 2
	for id in world.fighters:
		(world.fighters[id] as Fighter).carrying = -1
	for flag in flags:
		_return_home(world, flag, false)
	world.on_halftime_swap()
	world.events.append({"type": "halftime", "half": half, "swapped": true})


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


## source: bayrağı dokunarak geri getiren dövüşçü (-1: süre dolunca kendiliğinden döndü).
func _return_home(world: World, flag: FlagState, announce := true, source := -1) -> void:
	flag.state = FlagState.AT_BASE
	flag.pos = base_of(flag.team)
	flag.vel = Vector2.ZERO
	flag.carrier_id = -1
	if announce:
		world.events.append({"type": "return", "team": flag.team, "source": source})


func _near(point: Vector2, f: Fighter) -> bool:
	var r := f.rect()
	var closest := Vector2(clampf(point.x, r.position.x, r.end.x), clampf(point.y, r.position.y, r.end.y))
	return point.distance_to(closest) <= Tuning.FLAG_PICKUP_RADIUS


func _touch(world: World, f: Fighter) -> void:
	# sayı: taşıyan kendi güncel üssüne girdi
	if f.carrying != -1 and _near(base_of(f.team), f):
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
			_return_home(world, flag, true, f.id)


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
