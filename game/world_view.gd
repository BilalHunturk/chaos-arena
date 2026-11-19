class_name WorldView
extends Node2D
## Dünyayı _draw ile çizer. Konumlar RenderInterp'ten gelir (yalnızca görüntü);
## efektler (sarsıntı, parlama, iz) her adımdan sonra world.events'ten üretilir.

const TEAM_COLORS := [Color("#3b82f6"), Color("#ef4444")]
const TILE_COLOR := Color("#2b303c")
const TILE_TOP_COLOR := Color("#434a5c")
const FLASH_TIME := 0.1
const TRAIL_TIME := 0.15
const ARC_TIME := 0.12
const RING_TIME := 0.45
const SHAKE_HIT := 3.0
const SHAKE_DEATH := 10.0
const SHAKE_DECAY := 40.0  ## piksel/saniye

var alpha := 0.0
var shake_offset := Vector2.ZERO

var _world: World
var _interp: RenderInterp
var _player_id := 0
var _shake := 0.0
var _flashes := {}  ## dövüşçü id -> kalan süre
var _trail_timers := {}  ## dövüşçü id -> kalan iz süresi
var _ghosts: Array = []  ## {pos, size, color, t}
var _arcs: Array = []  ## {pos, dir, range, half, color, t}
var _rings: Array = []  ## {pos, color, t}


func setup(world: World, interp: RenderInterp, player_id: int) -> void:
	_world = world
	_interp = interp
	_player_id = player_id
	_shake = 0.0
	_flashes.clear()
	_trail_timers.clear()
	_ghosts.clear()
	_arcs.clear()
	_rings.clear()


## Her world.step'ten sonra çağrılır: olaylardan efekt üretir.
func consume_events() -> void:
	for e in _world.events:
		match e.type:
			"hit":
				_shake = maxf(_shake, SHAKE_HIT)
				_flashes[e.target] = FLASH_TIME
			"death":
				_shake = maxf(_shake, SHAKE_DEATH)
				var dead: Fighter = _world.fighters.get(e.target)
				if dead != null:
					_rings.append({"pos": dead.center(), "color": _team_color(dead.team), "t": RING_TIME})
			"dash":
				_trail_timers[e.target] = TRAIL_TIME
			"attack":
				_add_arc(e)


func _add_arc(e: Dictionary) -> void:
	var src: Fighter = _world.fighters.get(e.source)
	if src == null:
		return
	var reach := 0.0
	var arc_deg := 0.0
	if e.kind == "swing":
		reach = src.def.swing_range
		arc_deg = src.def.swing_arc_deg
	elif e.kind == "combo":
		reach = src.def.combo_range + Tuning.FIGHTER_SIZE.x * 0.5
		arc_deg = src.def.combo_arc_deg
	else:
		return
	_arcs.append({"pos": src.center(), "dir": e.dir, "range": reach, "half": deg_to_rad(arc_deg) * 0.5,
		"color": _team_color(src.team), "t": ARC_TIME})


## Her çizim karesinde efekt zamanlayıcılarını ilerletir ve yeniden çizim ister.
func advance(delta: float) -> void:
	_shake = maxf(_shake - SHAKE_DECAY * delta, 0.0)
	shake_offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	for id in _flashes.keys():
		_flashes[id] -= delta
		if _flashes[id] <= 0.0:
			_flashes.erase(id)
	for id in _trail_timers.keys():
		_trail_timers[id] -= delta
		var f: Fighter = _world.fighters.get(id)
		if f != null and f.alive:
			_ghosts.append({"pos": _interp.pos_of("f%d" % id, alpha), "size": _body_size(f), "color": _team_color(f.team), "t": TRAIL_TIME})
		if _trail_timers[id] <= 0.0:
			_trail_timers.erase(id)
	_tick_list(_ghosts, delta)
	_tick_list(_arcs, delta)
	_tick_list(_rings, delta)
	queue_redraw()


func _tick_list(list: Array, delta: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i].t -= delta
		if list[i].t <= 0.0:
			list.remove_at(i)


func _team_color(team: int) -> Color:
	return TEAM_COLORS[team]


func _body_size(f: Fighter) -> Vector2:
	match f.char_id:
		&"earth": return Vector2(34, 40)
		&"blade": return Vector2(16, 44)
	return Tuning.FIGHTER_SIZE


func _draw() -> void:
	if _world == null:
		return
	_draw_tiles()
	_draw_bases()
	_draw_walls()
	for ghost in _ghosts:
		var gc: Color = ghost.color
		gc.a = 0.35 * ghost.t / TRAIL_TIME
		var gs: Vector2 = ghost.size
		draw_rect(Rect2(ghost.pos - Vector2(gs.x * 0.5, gs.y), gs), gc)
	for arc in _arcs:
		_draw_arc_wedge(arc)
	_draw_flags()
	_draw_projectiles()
	for id in _world.fighters:
		_draw_fighter(_world.fighters[id])
	for ring in _rings:
		var k: float = 1.0 - ring.t / RING_TIME
		var rc: Color = ring.color
		rc.a = 1.0 - k
		draw_arc(ring.pos, 12.0 + 70.0 * k, 0.0, TAU, 32, rc, 3.0)
		for i in 8:
			var d := Vector2.from_angle(TAU * i / 8.0)
			draw_circle(ring.pos + d * (20.0 + 90.0 * k), 3.0 * (1.0 - k) + 1.0, rc)


func _draw_tiles() -> void:
	var map := _world.map
	var t := float(Tuning.TILE)
	var view_rect: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	var x0 := maxi(floori(view_rect.position.x / t), 0)
	var x1 := mini(ceili(view_rect.end.x / t), map.width - 1)
	var y0 := maxi(floori(view_rect.position.y / t), 0)
	var y1 := mini(ceili(view_rect.end.y / t), map.height - 1)
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			if not map.is_solid(cx, cy):
				continue
			draw_rect(Rect2(cx * t, cy * t, t, t), TILE_COLOR)
			if cy > 0 and not map.is_solid(cx, cy - 1):
				draw_rect(Rect2(cx * t, cy * t, t, 3.0), TILE_TOP_COLOR)


func _draw_bases() -> void:
	for team in 2:
		var p := _world.map.base_pos[team]
		var c := _team_color(team)
		c.a = 0.18
		draw_circle(p, Tuning.FLAG_PICKUP_RADIUS * 1.6, c)
		c.a = 0.8
		draw_rect(Rect2(p.x - 20.0, p.y - 4.0, 40.0, 4.0), c)


func _draw_walls() -> void:
	for wall in _world.walls:
		draw_rect(wall.rect, Color("#7a5c3a"))
		draw_rect(wall.rect, _team_color(wall.team), false, 2.0)


func _draw_flags() -> void:
	for flag in _world.ctf.flags:
		var p := _interp.pos_of("flag%d" % flag.team, alpha)
		var c := _team_color(flag.team)
		var top := p - Vector2(0, 48)
		draw_line(p, top, Color("#d8dce6"), 3.0)
		draw_colored_polygon(PackedVector2Array([top, top + Vector2(26, 8), top + Vector2(0, 16)]), c)
		if flag.state == FlagState.DROPPED:
			draw_arc(p - Vector2(0, 24), 22.0, 0.0, TAU, 24, Color(1, 1, 1, 0.5), 2.0)


func _draw_projectiles() -> void:
	for p in _world.projectiles:
		var pos := _interp.pos_of("p%d" % p.id, alpha)
		if p.kind == "hook":
			var owner_key := "f%d" % p.owner_id
			if _interp.has_key(owner_key):
				var from := _interp.pos_of(owner_key, alpha) - Vector2(0, Tuning.FIGHTER_SIZE.y * 0.5)
				draw_line(from, pos, Color("#c9ced9"), 2.0)
			draw_circle(pos, p.radius + 2.0, Color("#e5e7eb"))
		else:
			draw_circle(pos, p.radius, Color("#9a7b57"))
			draw_arc(pos, p.radius, 0.0, TAU, 16, Color("#5b472d"), 2.0)


func _draw_fighter(f: Fighter) -> void:
	if not f.alive:
		return
	var feet := _interp.pos_of("f%d" % f.id, alpha)
	var body_size := _body_size(f)
	var body := Rect2(feet - Vector2(body_size.x * 0.5, body_size.y), body_size)
	var col := _team_color(f.team)
	if f.invuln > 0.0 and int(f.invuln * 20.0) % 2 == 0:
		col.a = 0.55
	draw_rect(body, col)
	draw_rect(body, col.darkened(0.45), false, 2.0)
	match f.char_id:
		&"chain":
			draw_arc(body.get_center(), 20.0, 0.0, TAU, 24, Color("#d8dce6"), 3.0)
		&"earth":
			draw_rect(Rect2(body.position.x, body.position.y + body_size.y * 0.55, body_size.x, body_size.y * 0.45), col.darkened(0.3))
		&"blade":
			var hilt := body.get_center() + Vector2(f.facing * 10.0, 4.0)
			draw_line(hilt, hilt + Vector2(f.facing * 14.0, -18.0), Color("#e5e7eb"), 3.0)
	# bakış yönü: göz
	draw_rect(Rect2(body.get_center().x + f.facing * body_size.x * 0.2 - 2.0, body.position.y + 8.0, 4.0, 4.0), Color.WHITE)
	if _flashes.has(f.id):
		draw_rect(body, Color(1, 1, 1, 0.85))
	if f.carrying != -1:
		draw_circle(body.get_center() - Vector2(0, body_size.y * 0.5 + 6.0), 4.0, _team_color(f.carrying))
	# can çubuğu (oyuncununki HUD'da)
	if f.id != _player_id:
		var w := 32.0
		var top_left := Vector2(feet.x - w * 0.5, body.position.y - 10.0)
		draw_rect(Rect2(top_left, Vector2(w, 4.0)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(top_left, Vector2(w * float(f.hp) / float(f.def.hp), 4.0)), Color("#4ade80"))


func _draw_arc_wedge(arc: Dictionary) -> void:
	var c: Color = arc.color
	c.a = 0.4 * arc.t / ARC_TIME
	var base_angle: float = arc.dir.angle()
	var pts := PackedVector2Array([arc.pos])
	for i in 13:
		var a: float = base_angle - arc.half + 2.0 * arc.half * i / 12.0
		pts.append(arc.pos + Vector2.from_angle(a) * arc.range)
	draw_colored_polygon(pts, c)
