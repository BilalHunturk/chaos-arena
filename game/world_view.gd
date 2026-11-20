class_name WorldView
extends Node2D
## Dünyayı çizer: zemin/baz/duvar/bayrak/mermi _draw ile, dövüşçüler RigView çocukları olarak,
## efektler (kanca zinciri, iz, yay, kıvılcım, dağılma) üstteki efekt katmanında.
## Konumlar RenderInterp'ten gelir (yalnızca görüntü); efektler world.events'ten üretilir.
## Çizim sırası: zemin, baz, duvar, bayrak, mermi (kendi _draw) < iskeletler < efektler.

const TEAM_COLORS := [Color("#3b82f6"), Color("#ef4444")]
const TILE_COLOR := Color("#2b303c")
const TILE_TOP_COLOR := Color("#434a5c")
const FLASH_TIME := 0.08  ## isabet parlaması (sn)
const TRAIL_TIME := 0.15  ## dash boyunca silüet izi üretme süresi
const GHOST_INTERVAL := 0.03
const GHOST_LIFE := 0.2
const GHOST_ALPHA := 0.3
const ARC_TIME := 0.14
const ARC_ALPHA := 0.7
const ARC_TAIL := 0.45  ## yay izinin kuyruk uzunluğu (toplam yayın oranı)
const SPARK_TIME := 0.22
const SCATTER_TIME := 0.5
const SCATTER_SPEED := 260.0
const SCATTER_SPIN := 9.0
const SCATTER_GRAVITY := 900.0
const STONE_GRAVITY := 700.0
const SPARK_COLOR_LIGHT := Color("#ffe98a")  ## combo/lunge çizgileri
const SPARK_COLOR_METAL := Color("#ffffff")  ## swing/hook metal kıvılcımı
const DUST_COLOR := Color("#8a6a48")
const STONE_COLOR := Color("#6b5238")
const CHAIN_COLOR := Color("#e8e4d4")
const CHAIN_BEAD_GAP := 10.0
const HAND_FALLBACK := Vector2(0, 24.0)  ## iskelet yoksa zincir başlangıcı (ayaktan yukarı)
const BAR_WIDTH := 32.0
const RIG_Z := 10
const FX_Z := 100
const SHAKE_HIT := 3.0
const SHAKE_DEATH := 10.0
const SHAKE_DECAY := 40.0  ## piksel/saniye

var alpha := 0.0
var shake_offset := Vector2.ZERO

var _world: World
var _interp: RenderInterp
var _player_id := 0
var _shake := 0.0
var _time := 0.0
var _flashes := {}  ## dövüşçü id -> kalan süre
var _trail_timers := {}  ## dövüşçü id -> kalan iz süresi
var _ghost_clock := {}  ## dövüşçü id -> sonraki iz anına kalan süre
var _ghosts: Array = []  ## {polys: Array[PackedVector2Array], t}
var _arcs: Array = []  ## {pos, dir, range, half, flip, t}
var _sparks: Array = []  ## {pos, vel, kind, len, size, color, t}
var _pieces: Array = []  ## {pts, pos, vel, rot, spin, color, t}
var _rigs := {}  ## id -> {char_id, team, rig_view}
var _rig_layer: Node2D
var _fx: Node2D


func _ready() -> void:
	_rig_layer = Node2D.new()
	_rig_layer.z_index = RIG_Z
	add_child(_rig_layer)
	_fx = Node2D.new()
	_fx.z_index = FX_Z
	_fx.draw.connect(_draw_effects)
	add_child(_fx)


func setup(world: World, interp: RenderInterp, player_id: int) -> void:
	_world = world
	_interp = interp
	_player_id = player_id
	_shake = 0.0
	_flashes.clear()
	_trail_timers.clear()
	_ghost_clock.clear()
	_ghosts.clear()
	_arcs.clear()
	_sparks.clear()
	_pieces.clear()
	for id in _rigs:
		(_rigs[id].rig_view as Node).queue_free()
	_rigs.clear()


## Dövüşçünün iskelet görünümü; karakter/takım değişmişse yeniden kurulur.
func _rig_for(f: Fighter) -> RigView:
	var cached: Dictionary = _rigs.get(f.id, {})
	if RigCache.needs_rebuild(cached, f):
		if not cached.is_empty():
			(cached.rig_view as Node).queue_free()
		var view := RigView.new()
		view.setup(CharacterRigs.get_rig(f.char_id), f.team)
		_rig_layer.add_child(view)
		cached = {"char_id": f.char_id, "team": f.team, "rig_view": view}
		_rigs[f.id] = cached
	return cached.rig_view


## Her world.step'ten sonra çağrılır: olaylardan efekt üretir.
func consume_events() -> void:
	for e in _world.events:
		match e.type:
			"hit":
				_shake = maxf(_shake, SHAKE_HIT)
				_flashes[e.target] = FLASH_TIME
				_add_sparks(e.pos, e.kind)
			"death":
				_shake = maxf(_shake, SHAKE_DEATH)
				_add_scatter(e.target)
			"dash":
				_trail_timers[e.target] = TRAIL_TIME
				_ghost_clock[e.target] = 0.0
			"attack":
				_add_arc(e)


func _add_arc(e: Dictionary) -> void:
	var src: Fighter = _world.fighters.get(e.source)
	if src == null:
		return
	var reach := 0.0
	var arc_deg := 0.0
	if e.kind == &"swing":
		reach = src.def.swing_range
		arc_deg = src.def.swing_arc_deg
	elif e.kind == &"combo":
		reach = src.def.combo_range + src.size().x * 0.5
		arc_deg = src.def.combo_arc_deg
	else:
		return
	_arcs.append({"pos": src.center(), "dir": e.dir, "range": reach, "half": deg_to_rad(arc_deg) * 0.5,
		"flip": -1.0 if (e.dir as Vector2).x < 0.0 else 1.0, "t": ARC_TIME})


func _add_sparks(pos: Vector2, kind: StringName) -> void:
	if kind == &"rock":
		for i in 5:  # toz
			_sparks.append({"pos": pos, "vel": Vector2.from_angle(randf() * TAU) * randf_range(20.0, 70.0),
				"kind": "dust", "len": 0.0, "size": randf_range(4.0, 8.0), "color": DUST_COLOR, "t": SPARK_TIME})
		for i in randi_range(3, 4):  # taş parçaları
			var a := randf_range(-PI, 0.0)
			_sparks.append({"pos": pos, "vel": Vector2.from_angle(a) * randf_range(120.0, 260.0),
				"kind": "stone", "len": 0.0, "size": randf_range(2.0, 3.5), "color": STONE_COLOR, "t": SPARK_TIME})
		return
	var col := SPARK_COLOR_LIGHT if (kind == &"combo" or kind == &"lunge") else SPARK_COLOR_METAL
	for i in 6:
		_sparks.append({"pos": pos, "vel": Vector2.from_angle(randf() * TAU) * randf_range(180.0, 360.0),
			"kind": "line", "len": randf_range(6.0, 12.0), "size": 1.5, "color": col, "t": SPARK_TIME})


## İskeletin dünya uzayındaki çokgen parçaları: [{pts, color}].
func _snapshot(view: RigView) -> Array:
	var out: Array = []
	_collect_polys(view, out)
	return out


func _collect_polys(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Polygon2D:
			var xf: Transform2D = c.get_global_transform()
			var pts := PackedVector2Array()
			for p in (c as Polygon2D).polygon:
				pts.append(xf * p)
			out.append({"pts": pts, "color": (c as Polygon2D).color})
		_collect_polys(c, out)


func _add_scatter(id: int) -> void:
	if not _rigs.has(id):
		return
	var view: RigView = _rigs[id].rig_view
	if not view.visible:
		return
	var center := view.global_position - HAND_FALLBACK
	for part in _snapshot(view):
		var pts: PackedVector2Array = part.pts
		if pts.size() < 3:
			continue
		var c := Vector2.ZERO
		for p in pts:
			c += p
		c /= pts.size()
		var local := PackedVector2Array()
		for p in pts:
			local.append(p - c)
		var away := (c - center).normalized()
		var vel := (away + Vector2(randf_range(-0.6, 0.6), randf_range(-1.0, 0.0))).normalized() * randf_range(0.4, 1.0) * SCATTER_SPEED
		_pieces.append({"pts": local, "pos": c, "vel": vel, "rot": 0.0, "spin": randf_range(-SCATTER_SPIN, SCATTER_SPIN),
			"color": part.color, "t": SCATTER_TIME})


## Her çizim karesinde iskeletleri yerleştirir, efekt zamanlayıcılarını ilerletir ve yeniden çizim ister.
func advance(delta: float) -> void:
	_time += delta
	_shake = maxf(_shake - SHAKE_DECAY * delta, 0.0)
	shake_offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	for id in _flashes.keys():
		_flashes[id] -= delta
		if _flashes[id] <= 0.0:
			_flashes.erase(id)
	_update_rigs()
	for id in _trail_timers.keys():
		_trail_timers[id] -= delta
		_ghost_clock[id] -= delta
		if _ghost_clock[id] <= 0.0 and _rigs.has(id) and (_rigs[id].rig_view as Node2D).visible:
			_ghost_clock[id] = GHOST_INTERVAL
			var polys: Array = []
			for part in _snapshot(_rigs[id].rig_view):
				polys.append(part.pts)
			_ghosts.append({"polys": polys, "t": GHOST_LIFE})
		if _trail_timers[id] <= 0.0:
			_trail_timers.erase(id)
			_ghost_clock.erase(id)
	_tick_list(_ghosts, delta)
	_tick_list(_arcs, delta)
	for s in _sparks:
		s.pos += s.vel * delta
		s.vel *= maxf(1.0 - 5.0 * delta, 0.0)
		if s.kind == "stone":
			s.vel.y += STONE_GRAVITY * delta
	_tick_list(_sparks, delta)
	for p in _pieces:
		p.pos += p.vel * delta
		p.vel.y += SCATTER_GRAVITY * delta
		p.rot += p.spin * delta
	_tick_list(_pieces, delta)
	queue_redraw()
	if _fx != null:
		_fx.queue_redraw()


func _update_rigs() -> void:
	for id in _rigs.keys():
		if not _world.fighters.has(id):  # sahneden kalkmış dövüşçü
			(_rigs[id].rig_view as Node).queue_free()
			_rigs.erase(id)
	for id in _world.fighters:
		var f: Fighter = _world.fighters[id]
		var view := _rig_for(f)
		var sel := AnimSelect.select(f, _time + id * 0.37)
		view.visible = sel.name != ""
		if not view.visible:
			continue
		view.position = _interp.pos_of("f%d" % id, alpha)
		view.apply(view.rig.clip(sel.name).sample(sel.u), f.facing)
		view.set_flash(_flashes.get(id, 0.0) / FLASH_TIME)
		var blink := f.invuln > 0.0 and int(f.invuln * 20.0) % 2 == 0
		view.modulate.a = 0.55 if blink else 1.0


func _tick_list(list: Array, delta: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i].t -= delta
		if list[i].t <= 0.0:
			list.remove_at(i)


func _team_color(team: int) -> Color:
	return TEAM_COLORS[team]


func _draw() -> void:
	if _world == null:
		return
	_draw_tiles()
	_draw_bases()
	_draw_walls()
	_draw_flags()
	_draw_projectiles()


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
		if p.kind == "hook":
			continue  # kanca ve zinciri efekt katmanında çizilir
		var pos := _interp.pos_of("p%d" % p.id, alpha)
		draw_circle(pos, p.radius, Color("#9a7b57"))
		draw_arc(pos, p.radius, 0.0, TAU, 16, Color("#5b472d"), 2.0)


## Efekt katmanı (iskeletlerin üstünde): izler, yay, parçalar, kıvılcım, kanca zinciri, can çubukları.
func _draw_effects() -> void:
	if _world == null:
		return
	for ghost in _ghosts:
		var gc := Palette.LIGHT
		gc.a = GHOST_ALPHA * ghost.t / GHOST_LIFE
		for pts in ghost.polys:
			if (pts as PackedVector2Array).size() >= 3:
				_fx.draw_colored_polygon(pts, gc)
	for arc in _arcs:
		_draw_arc_trail(arc)
	for p in _pieces:
		var pc: Color = p.color
		pc.a = clampf(p.t / SCATTER_TIME, 0.0, 1.0)
		_fx.draw_set_transform(p.pos, p.rot)
		_fx.draw_colored_polygon(p.pts, pc)
	_fx.draw_set_transform(Vector2.ZERO, 0.0)
	for s in _sparks:
		_draw_spark(s)
	_draw_hooks()
	for id in _world.fighters:
		_draw_fighter_overlay(_world.fighters[id])


func _draw_spark(s: Dictionary) -> void:
	var k: float = s.t / SPARK_TIME
	var c: Color = s.color
	c.a = k
	match s.kind:
		"line":
			var d: Vector2 = (s.vel as Vector2).normalized()
			_fx.draw_line(s.pos, s.pos - d * s.len * k, c, s.size)
		"dust":
			_fx.draw_circle(s.pos, s.size * (1.5 - k), c)
		"stone":
			_fx.draw_rect(Rect2(s.pos - Vector2.ONE * s.size, Vector2.ONE * s.size * 2.0), c)


## Kılıç/zincir ucunun izlediği yay: gerçek vuruş yayı boyunca süpürülen soluk bir iz.
func _draw_arc_trail(arc: Dictionary) -> void:
	var k: float = 1.0 - arc.t / ARC_TIME  # 0..1 süpürme ilerlemesi
	var base: float = (arc.dir as Vector2).angle()
	var half: float = arc.half
	var flip: float = arc.flip
	var head := -half + 2.0 * half * k
	var tail := maxf(head - 2.0 * half * ARC_TAIL, -half)
	var n := 10
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in n + 1:
		var a := lerpf(tail, head, float(i) / n)
		pts.append(arc.pos + Vector2.from_angle(base + a * flip) * arc.range)
		var c := Palette.LIGHT
		c.a = ARC_ALPHA * float(i) / n * (arc.t / ARC_TIME * 0.5 + 0.5)
		cols.append(c)
	_fx.draw_polyline_colors(pts, cols, 3.0)


## Kanca zinciri: elden kanca ucuna halkalı çizgi, uçta J çengel.
func _draw_hooks() -> void:
	for p in _world.projectiles:
		if p.kind != "hook" or not _world.fighters.has(p.owner_id):
			continue
		var tip := _interp.pos_of("p%d" % p.id, alpha)
		var from := _interp.pos_of("f%d" % p.owner_id, alpha) - HAND_FALLBACK
		if _rigs.has(p.owner_id) and (_rigs[p.owner_id].rig_view as Node2D).visible:
			from = _fx.to_local((_rigs[p.owner_id].rig_view as RigView).bone_global_position(&"hand"))
		_fx.draw_line(from, tip, CHAIN_COLOR, 1.5)
		var length := from.distance_to(tip)
		var dir := (tip - from) / maxf(length, 0.001)
		var d := CHAIN_BEAD_GAP * 0.5
		while d < length:
			_fx.draw_circle(from + dir * d, 2.0, CHAIN_COLOR)
			d += CHAIN_BEAD_GAP
		var side := Vector2(-dir.y, dir.x)
		_fx.draw_line(tip - dir * 10.0, tip, CHAIN_COLOR, 2.5)
		_fx.draw_arc(tip + side * 5.0, 5.0, side.angle() + PI, side.angle() + PI * 2.2, 10, CHAIN_COLOR, 2.5)


func _draw_fighter_overlay(f: Fighter) -> void:
	if not f.alive:
		return
	var feet := _interp.pos_of("f%d" % f.id, alpha)
	var top := feet.y - f.size().y
	if f.carrying != -1:
		_fx.draw_circle(Vector2(feet.x, top - 6.0), 4.0, _team_color(f.carrying))
	# can çubuğu (oyuncununki HUD'da)
	if f.id != _player_id:
		var top_left := Vector2(feet.x - BAR_WIDTH * 0.5, top - 16.0)
		_fx.draw_rect(Rect2(top_left, Vector2(BAR_WIDTH, 4.0)), Color(0, 0, 0, 0.6))
		_fx.draw_rect(Rect2(top_left, Vector2(BAR_WIDTH * float(f.hp) / float(f.def.hp), 4.0)), Color("#4ade80"))
