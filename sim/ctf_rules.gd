class_name CtfRules
extends RefCounted
## Oyun modu kuralları:
##   MODE_CTF (0): Klasik çift bayrak kapma (+ asimetrik haritada devre arası taraf değişimi)
##   MODE_CENTER_FLAG (1): Sancak Topu — ortada tek Altın Sancak, rakip üsse götüren sayı yapar!
##   MODE_KOTH (2): Surları Tut — her 30 sn yer değiştiren hakimiyet bölgesi, 100 puana ulaşan kazanır!

const DRAW := 2
const MODE_CTF := 0
const MODE_CENTER_FLAG := 1
const MODE_KOTH := 2
const MODE_NAMES := ["Bayrak Kapma", "Sancak Topu", "Surları Tut"]
const NEUTRAL_FLAG := 2

const KOTH_GOAL := 100.0
const KOTH_RATE := 6.5  ## saniyede kazanılan hakimiyet puanı
const KOTH_ROTATE_TIME := 30.0
const KOTH_RADIUS := 155.0

var mode := MODE_CTF
var flags: Array[FlagState] = []
var score: Array[int] = [0, 0]
var time_left := Tuning.MATCH_TIME
var half := 1
var sides_swapped := false
var halftime_enabled := false
var fermans_enabled := true
var overtime := false
var winner := -1

# Surları Tut (KOTH) durumu
var zone_pos := Vector2.ZERO
var zone_radius := KOTH_RADIUS
var zone_index := 0
var zone_timer := KOTH_ROTATE_TIME
var zone_owner := -1  ## -1 boş, 0 mavi, 1 kırmızı, 2 çekişme
var koth_progress: Array[float] = [0.0, 0.0]
var _koth_ferman_step: Array[int] = [0, 0]
var _zone_spots: Array[Vector2] = []
var _map: MapData


func _init(map: MapData, p_mode := MODE_CTF) -> void:
	_map = map
	mode = clampi(p_mode, MODE_CTF, MODE_KOTH)
	halftime_enabled = map.asymmetric and mode != MODE_KOTH
	_init_zone_spots()
	_init_flags()


func _init_flags() -> void:
	flags.clear()
	if mode == MODE_CTF:
		for t in 2:
			var f := FlagState.new()
			f.team = t
			f.pos = base_of(t)
			flags.append(f)
	elif mode == MODE_CENTER_FLAG:
		var f := FlagState.new()
		f.team = NEUTRAL_FLAG
		f.pos = center_flag_pos()
		flags.append(f)


func _init_zone_spots() -> void:
	_zone_spots.clear()
	var mid_x := float(_map.width * Tuning.TILE) * 0.5
	var floor_y := float((_map.height - 3) * Tuning.TILE)
	var mid_y := _find_surface_y(mid_x, floor_y * 0.52)
	var left_y := _find_surface_y(mid_x * 0.62, floor_y * 0.52)
	var right_y := _find_surface_y(mid_x * 1.38, floor_y * 0.52)
	_zone_spots = [Vector2(mid_x, mid_y), Vector2(mid_x * 0.62, left_y), Vector2(mid_x * 1.38, right_y)]
	zone_index = 0
	zone_pos = _zone_spots[0]
	zone_timer = KOTH_ROTATE_TIME


func _find_surface_y(x: float, start_y: float) -> float:
	var t := Tuning.TILE
	var cx := clampi(floori(x / t), 3, _map.width - 4)
	for cy in range(maxi(floori(start_y / t), 3), _map.height - 1):
		if _map.tile_at(cx, cy) != MapData.EMPTY and _map.tile_at(cx, cy - 1) == MapData.EMPTY:
			return float(cy * t)
	return float((_map.height - 3) * t)


func center_flag_pos() -> Vector2:
	return _zone_spots[0] if not _zone_spots.is_empty() else Vector2(float(_map.width * Tuning.TILE) * 0.5, float((_map.height - 3) * Tuning.TILE))


func side_of(team: int) -> int:
	return (1 - team) if sides_swapped else team


func base_of(team: int) -> Vector2:
	return _map.base_pos[side_of(team)]


func spawns_of(team: int) -> Array:
	return _map.spawns[side_of(team)]


func zone_of(team: int) -> String:
	if _map.zone_names.size() < 2:
		return ""
	return _map.zone_names[0] if side_of(team) == 0 else _map.zone_names[_map.zone_names.size() - 1]


func step(world: World, dt: float) -> void:
	if winner != -1:
		return
	if mode == MODE_KOTH:
		_step_koth(world, dt)
	else:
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


func _step_koth(world: World, dt: float) -> void:
	zone_timer -= dt
	if zone_timer <= 0.0:
		zone_timer = KOTH_ROTATE_TIME
		zone_index = (zone_index + 1) % _zone_spots.size()
		zone_pos = _zone_spots[zone_index]
		world.events.append({"type": "zone_move", "pos": zone_pos})

	var in_team := [0, 0]
	for id in world.fighters:
		var f: Fighter = world.fighters[id]
		if f.alive and f.center().distance_to(zone_pos - Vector2(0, 36.0)) <= zone_radius:
			in_team[f.team] += 1
	if in_team[0] > 0 and in_team[1] > 0:
		zone_owner = 2  # çekişme!
	elif in_team[0] > 0:
		zone_owner = 0
	elif in_team[1] > 0:
		zone_owner = 1
	else:
		zone_owner = -1

	if zone_owner == 0 or zone_owner == 1:
		koth_progress[zone_owner] = minf(koth_progress[zone_owner] + KOTH_RATE * dt, KOTH_GOAL)
		score[zone_owner] = int(floor(koth_progress[zone_owner]))
		var milestone := int(floor(koth_progress[zone_owner] / 35.0))
		if milestone > _koth_ferman_step[zone_owner] and fermans_enabled and koth_progress[zone_owner] < KOTH_GOAL:
			_koth_ferman_step[zone_owner] = milestone
			world.events.append({"type": "ferman_offer", "team": 1 - zone_owner, "all": true})
		if koth_progress[zone_owner] >= KOTH_GOAL or overtime:
			_end(world, zone_owner)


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


func on_fighter_died(world: World, f: Fighter) -> void:
	if f.carrying == -1:
		return
	var fl := _flag_by_team(f.carrying)
	if fl != null:
		_drop(world, fl, f)


func _flag_by_team(t: int) -> FlagState:
	for fl in flags:
		if fl.team == t:
			return fl
	return null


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


func _return_home(world: World, flag: FlagState, announce := true, source := -1) -> void:
	flag.state = FlagState.AT_BASE
	flag.pos = center_flag_pos() if flag.team == NEUTRAL_FLAG else base_of(flag.team)
	flag.vel = Vector2.ZERO
	flag.carrier_id = -1
	if announce:
		world.events.append({"type": "return", "team": flag.team, "source": source})


func _near(point: Vector2, f: Fighter) -> bool:
	var r := f.rect()
	var closest := Vector2(clampf(point.x, r.position.x, r.end.x), clampf(point.y, r.position.y, r.end.y))
	return point.distance_to(closest) <= Tuning.FLAG_PICKUP_RADIUS


func _touch(world: World, f: Fighter) -> void:
	if mode == MODE_CENTER_FLAG:
		var goal := base_of(1 - f.team)  # Sancak Topu: Altın Sancağı RAKİP üsse götür!
		if f.carrying == NEUTRAL_FLAG and _near(goal, f):
			var fl := flags[0]
			f.carrying = -1
			_return_home(world, fl, false)
			score[f.team] += 1
			world.events.append({"type": "capture", "source": f.id, "team": f.team})
			if score[f.team] >= Tuning.CAPTURES_TO_WIN or overtime:
				_end(world, f.team)
			elif fermans_enabled:
				world.events.append({"type": "ferman_offer", "team": 1 - f.team, "all": true})
			return
		var cf := flags[0]
		if cf.state != FlagState.CARRIED and _near(cf.pos, f) and f.carrying == -1:
			cf.state = FlagState.CARRIED
			cf.carrier_id = f.id
			cf.vel = Vector2.ZERO
			f.carrying = NEUTRAL_FLAG
			f.swap_window = 0.0
			world.events.append({"type": "pickup", "source": f.id, "team": NEUTRAL_FLAG})
		return

	# Klasik CTF
	if f.carrying != -1 and _near(base_of(f.team), f):
		var flag := _flag_by_team(f.carrying)
		f.carrying = -1
		if flag != null:
			_return_home(world, flag, false)
		score[f.team] += 1
		world.events.append({"type": "capture", "source": f.id, "team": f.team})
		if score[f.team] >= Tuning.CAPTURES_TO_WIN or overtime:
			_end(world, f.team)
		elif fermans_enabled:
			world.events.append({"type": "ferman_offer", "team": 1 - f.team, "all": true})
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
				f.swap_window = 0.0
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
