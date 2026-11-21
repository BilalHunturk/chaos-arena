class_name WorldView
extends Node2D
## Dünyayı çizer: zemin/baz/duvar/bayrak/mermi _draw ile, dövüşçüler RigView (iskelet) ya da SpriteView (çizim) olarak,
## efektler (kanca zinciri, iz, yay, kıvılcım, dağılma) üstteki efekt katmanında.
## Konumlar RenderInterp'ten gelir (yalnızca görüntü); efektler world.events'ten üretilir.
## Çizim sırası: zemin, baz, duvar, bayrak, mermi (kendi _draw) < iskeletler < efektler.

const TILE_TOP_H := 4.0  ## karo üst açık kenar kalınlığı
const BEAM_H := 8.0  ## tek yönlü platform kirişi kalınlığı
const ROCK_SPIN := 9.0  ## havadaki taşın dönüş hızı (rad/sn)
const ROCK_BLOCK_SCALE := 1.0  ## çizimli taş bloğunun doku ölçeği (1 = kaynak kareyle aynı boyut)
const T_BAR_H := 0.42  ## T bloğunda üst çubuğun yüksekliği (blok yüksekliği oranı)
const T_STEM_W := 0.46  ## T bloğunda gövdenin genişliği (blok genişliği oranı)
const DEBUG_BODY := Color(0.1, 0.8, 0.3, 0.8)
const DEBUG_ATTACK := Color(1.0, 0.2, 0.7, 0.8)
const DEBUG_ATTACK_FILL := Color(1.0, 0.2, 0.7, 0.14)
const DEBUG_PROJ := Color(1.0, 0.65, 0.0, 0.85)
const DEBUG_LINE := 1.0
const FLASH_TIME := 0.08  ## isabet parlaması (sn)
const TRAIL_TIME := 0.15  ## dash boyunca silüet izi üretme süresi
const GHOST_INTERVAL := 0.03
const GHOST_LIFE := 0.2
const GHOST_ALPHA := 0.3
const ARC_TIME := 0.14
const ARC_ALPHA := 0.7
const ARC_TAIL := 0.45  ## yay izinin kuyruk uzunluğu (toplam yayın oranı)
const SLASH_Z := 50  ## kılıç izi katmanı (dövüşçülerin önünde, diğer efektlerin arkasında)
const SLASH_HAND_HEIGHT := 0.52  ## iz kökeninin yüksekliği (gövde yüksekliği oranı, ayaktan): saldırı duruşunda kılıç eli
const SLASH_FADE := 0.05  ## vuruş evresi bittikten sonra izin kuyruğunun tamamen sönme süresi (sn)
const SLASH_TAIL := 0.85  ## izin görünür kuyruk uzunluğu (tam uzunluğun oranı); önceki kısım hızla sönük
const SLASH_FRAME := 2  ## fx 'slash' içinde tam hilal karesi (tarama bu kareyi açar)
const SLASH_SWEEP_DEG := [[-8.0, 8.0], [22.0, -32.0], [-42.0, 26.0]]  ## kombo adımına göre iz açısı süpürmesi (yerel; eksi = yukarı)
const LUNGE_STREAK_TIME := 0.15  ## atılma çizgisinin ömrü (sn; ≈ lunge_time)
const LUNGE_STREAK_LEN := 150.0  ## atılma çizgisinin kılıç ekseni boyunca öne uzunluğu (px)
const LUNGE_STREAK_BACK := 40.0  ## elin arkasında kalan kuyruk (px)
const LUNGE_STREAK_WIDTH := 4.0
const DASH_STREAK_LEN := 130.0  ## dash izinin gövdeden geriye uzunluğu (px)
const DASH_STREAK_WIDTH := 22.0  ## dash izinin gövdedeki genişliği (px)
const DASH_STREAK_ALPHA := 0.6
const BLUR_LIFE := 0.05  ## hareket bulanıklığı: art görüntü ömrü (sn); ~3 kare
const BLUR_STEP := 0.016  ## art görüntü örnekleme aralığı (sn)
const BLUR_ALPHA := 0.4
const BLUR_TINT := 0.35  ## art görüntünün takım rengine kayma oranı
const BLUR_Z := 9  ## dövüşçülerin (RIG_Z) hemen arkası
const BLUR_KINDS := [&"combo", &"swing", &"lunge"]  ## yalnızca yakın vuruşta
const GLINT_TIME := 0.04  ## hazırlığın bu son süresinde silah ucunda parıltı (sn)
const GLINT_SIZE := 11.0
const GLINT_BLADE_LEN := 46.0  ## kılıç ucu: elden kılıç yönünde (px)
const GLINT_KINDS := [&"combo", &"lunge", &"swing", &"rock"]
const CHAIN_LINKS := 14  ## savurma zinciri halka sayısı
const CHAIN_LINK_DARK := Color("#3b3d45")
const CHAIN_LINK_LIGHT := Color("#b9bcc4")
const MACE_RADIUS := 8.0
const MACE_SPIKES := 8
const MACE_DARK := Color("#43464f")
const MACE_LIGHT := Color("#9096a0")
const SWING_HANG_DEG := 115.0  ## topuz hazırlık başında gövde merkezinden açı (yerel; 0 = ileri, + = aşağı)
const SWING_HANG_REACH := 0.22  ## o andaki uzaklık (menzil oranı)
const SWING_REST_DEG := 100.0  ## toparlanma sonunda sarkma açısı
const SWING_SLACK := 0.5  ## zincir sarkma payı (gevşeklik oranı)
const SWING_LAG := 0.1  ## süpürürken zincirin geride kalma eğriliği (uzunluk oranı)
const SWING_WAVE := 16.0  ## toparlanmada zincir dalgası genliği (px)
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
const HAND_FALLBACK := Vector2(0, 24.0) * Tuning.CHAR_SCALE  ## iskelet yoksa zincir başlangıcı (ayaktan yukarı)
const BAR_WIDTH := 32.0
const RIG_Z := 10
const DEATH_COPIES := 4  ## çizimli karakterin ölümünde sönen kopya sayısı
const DEATH_COPY_TIME := 0.5
const DEATH_COPY_SHRINK := 0.45  ## kopyanın son ölçeği
const DEATH_COPY_SPEED := 90.0
const DEATH_COPY_ALPHA := 0.7
const SPRITE_GHOST_ALPHA := 0.35
const FX_Z := 100
const SHAKE_HIT := 3.0
const SHAKE_DEATH := 10.0
const SHAKE_DECAY := 40.0  ## piksel/saniye

var alpha := 0.0
var debug_hitboxes := false  ## F4: vuruş alanı katmanı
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
var _slashes: Array = []  ## kılıç izleri {id, sprite, t, active, aim, sweep, scale}
var _dash_dirs := {}  ## dövüşçü id -> dash yönü (iz geriye uzanır)
var _lunge_streaks: Array = []  ## atılma çizgileri {id, aim, t}
var _slash_layer: Node2D
var _blur_layer: Node2D
var _blur: Array = []  ## art görüntüler {texture, offset, xf, scarf, t}
var _blur_clock := {}  ## dövüşçü id -> sonraki örneğe kalan süre
var _slash_materials := {}  ## takım -> ShaderMaterial
var _arcs: Array = []  ## {pos, dir, range, half, flip, t}
var _sparks: Array = []  ## {pos, vel, kind, len, size, color, t}
var _pieces: Array = []  ## {pts, pos, vel, rot, spin, color, t}
var _copies: Array = []  ## çizim kopyaları {texture, offset, xf, vel, t, life, shrink, alpha}
var _rigs := {}  ## id -> {char_id, team, kind, rig_view (RigView | SpriteView)}
var _rig_layer: Node2D
var _fx: Node2D


func _ready() -> void:
	_rig_layer = Node2D.new()
	_rig_layer.z_index = RIG_Z
	add_child(_rig_layer)
	_blur_layer = Node2D.new()
	_blur_layer.z_index = BLUR_Z
	_blur_layer.draw.connect(_draw_blur)
	add_child(_blur_layer)
	_slash_layer = Node2D.new()
	_slash_layer.z_index = SLASH_Z
	add_child(_slash_layer)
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
	_dash_dirs.clear()
	_lunge_streaks.clear()
	_ghosts.clear()
	_blur.clear()
	_blur_clock.clear()
	_arcs.clear()
	for sl in _slashes:
		(sl.sprite as Node).queue_free()
	_slashes.clear()
	_sparks.clear()
	_pieces.clear()
	_copies.clear()
	for id in _rigs:
		(_rigs[id].rig_view as Node).queue_free()
	_rigs.clear()


## Dövüşçünün görünümü (çizimi varsa SpriteView, yoksa RigView); karakter/takım/tür değişmişse yeniden kurulur.
func _rig_for(f: Fighter) -> Node2D:
	var cached: Dictionary = _rigs.get(f.id, {})
	if RigCache.needs_rebuild(cached, f):
		if not cached.is_empty():
			(cached.rig_view as Node).queue_free()
		var kind := RigCache.view_kind(f.char_id)
		var view: Node2D
		if kind == RigCache.KIND_SPRITE:
			view = SpriteView.new()
			(view as SpriteView).setup(SpriteSet.for_char(f.char_id), f.team)
		else:
			var rv := RigView.new()
			rv.setup(CharacterRigs.get_rig(f.char_id), f.team)
			var ring := FootRing.new()  # RigView ölçekli: halka piksel boyutunda kalsın
			ring.z_index = SpriteView.RING_Z
			ring.scale = Vector2.ONE / rv.unit_scale
			ring.setup(f.team, f.size().x)
			rv.add_child(ring)
			view = rv
		_rig_layer.add_child(view)
		cached = {"char_id": f.char_id, "team": f.team, "kind": kind, "rig_view": view}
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
				_dash_dirs[e.target] = e.dir
			"attack":
				if e.kind == &"lunge":
					_lunge_streaks.append({"id": e.source, "aim": e.dir, "t": LUNGE_STREAK_TIME})
				elif not _add_slash(e):
					_add_arc(e)


## Çizimli karakterin kombo kılıç izi; çizimi yoksa false (yay izine düşülür). Atılma için hilal yok (bkz. _add_lunge_streak).
## İz kılıç elinden başlar; vuruş evresi boyunca tam hilal köke uzaklığa göre açılır (baş keskin, kuyruk hızla söner).
## Görünür uç = tam menzil: elden uca (menzil - el ofseti) px; menzil = combo_range + gövde yarı genişliği (merkezden).
func _add_slash(e: Dictionary) -> bool:
	if e.kind != &"combo":
		return false
	var src: Fighter = _world.fighters.get(e.source)
	var cached: Dictionary = _rigs.get(e.source, {})
	if src == null or not (cached.get("rig_view") is SpriteView):
		return false
	var set: SpriteSet = (cached.rig_view as SpriteView).sprite_set
	var frames: Array = set.fx.get(&"slash", [])
	if frames.is_empty() or set.fx_length(&"slash") <= 0.0:
		return false
	var step := clampi(src.attack_step, 0, SLASH_SWEEP_DEG.size() - 1)
	var fr: Dictionary = frames[mini(SLASH_FRAME, frames.size() - 1)]
	var hand_x := src.size().x * 0.5 + SpriteView.HAND_FORWARD
	var reach: float = src.def.combo_range + src.size().x * 0.5
	var sc := (reach - hand_x) / set.fx_length(&"slash")
	var active: float = Combat.phase_duration(src, &"combo", Combat.PHASE_ACTIVE)
	var mat := _slash_material(src.team).duplicate() as ShaderMaterial
	mat.set_shader_parameter("reveal_len", set.fx_length(&"slash"))
	mat.set_shader_parameter("reveal_x0", (fr.anchor as Vector2).x)
	mat.set_shader_parameter("reveal_width", SLASH_TAIL)
	var sp := Sprite2D.new()
	sp.centered = false
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sp.texture = fr.texture
	sp.offset = -(fr.anchor as Vector2)
	sp.material = mat
	_slash_layer.add_child(sp)
	_slashes.append({"id": e.source, "sprite": sp, "t": active + SLASH_FADE, "active": active, "aim": e.dir,
		"sweep": SLASH_SWEEP_DEG[step], "scale": sc})
	_update_slash(_slashes[-1])
	return true


func _slash_material(team: int) -> ShaderMaterial:
	if not _slash_materials.has(team):
		var m := ShaderMaterial.new()
		m.shader = SpriteView.SHADER
		m.set_shader_parameter("team_color", Palette.TEAM_SCARF[clampi(team, 0, Palette.TEAM_SCARF.size() - 1)])
		_slash_materials[team] = m
	return _slash_materials[team]


## İzi saldıranın (ara değerlenmiş) kılıç eline yapıştırır; vuruş ilerlemesiyle açar, sonra kuyruğu söndürür.
func _update_slash(sl: Dictionary) -> void:
	var cached: Dictionary = _rigs.get(sl.id, {})
	var sp: Sprite2D = sl.sprite
	if not (cached.get("rig_view") is SpriteView):
		sl.t = 0.0
		return
	var elapsed: float = sl.active + SLASH_FADE - sl.t
	var u := clampf(elapsed / maxf(sl.active, 0.001), 0.0, 1.0)
	var fade := clampf((elapsed - sl.active) / SLASH_FADE, 0.0, 1.0)
	var m := sp.material as ShaderMaterial
	m.set_shader_parameter("reveal_head", u)
	m.set_shader_parameter("reveal_tail_end", lerpf(u - SLASH_TAIL, 1.0 - SLASH_TAIL * 0.5, fade))
	m.set_shader_parameter("reveal_alpha", 1.0 - fade * fade)  # sönerken uçta havada asılı parça kalmasın
	var aim: Vector2 = sl.aim
	var sx := 1.0 if aim.x >= 0.0 else -1.0
	var sweep: Array = sl.sweep
	var phi := atan2(aim.y, absf(aim.x)) + deg_to_rad(lerpf(sweep[0], sweep[1], u))  # sağa bakan yerel açı
	var rv := cached.rig_view as SpriteView
	var hand := rv.bone_global_position(&"hand")
	hand.y = rv.global_position.y - rv.body_size().y * SLASH_HAND_HEIGHT
	sp.global_position = hand
	sp.rotation = phi if sx > 0.0 else -phi
	sp.scale = Vector2(sx * sl.scale, sl.scale)


func _add_arc(e: Dictionary) -> void:
	var src: Fighter = _world.fighters.get(e.source)
	if src == null:
		return
	var shape := _melee_shape(src, e.kind)
	if shape == Vector2.ZERO:
		return
	_arcs.append({"pos": src.center(), "dir": e.dir, "range": shape.x, "half": deg_to_rad(shape.y) * 0.5,
		"flip": -1.0 if (e.dir as Vector2).x < 0.0 else 1.0, "t": ARC_TIME})


## Yakın saldırının yayı: (menzil, açı derece); yakın saldırı değilse sıfır.
func _melee_shape(src: Fighter, kind: StringName) -> Vector2:
	if kind == &"swing":
		return Vector2(src.def.swing_range, src.def.swing_arc_deg)
	if kind == &"combo":
		return Vector2(src.def.combo_range + src.size().x * 0.5, src.def.combo_arc_deg)
	return Vector2.ZERO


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
func _snapshot(view: Node2D) -> Array:
	var out: Array = []
	if not view is RigView:
		return out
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
	var view: Node2D = _rigs[id].rig_view
	if not view.visible:
		return
	if view is SpriteView:
		_add_death_copies(view)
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


## Çizimli karakterin ölümü: çizimin kopyaları küçülüp sönerek dağılır.
func _add_death_copies(view: SpriteView) -> void:
	var copy := view.current_copy()
	if copy.is_empty():
		return
	for i in DEATH_COPIES:
		var vel := Vector2.from_angle(TAU * (float(i) + randf() * 0.5) / DEATH_COPIES) * DEATH_COPY_SPEED * randf_range(0.5, 1.0)
		vel.y = -absf(vel.y) - 20.0
		_copies.append({"texture": copy.texture, "offset": copy.offset, "xf": copy.xf, "vel": vel,
			"t": DEATH_COPY_TIME, "life": DEATH_COPY_TIME, "shrink": DEATH_COPY_SHRINK, "alpha": DEATH_COPY_ALPHA * (1.0 - 0.15 * i)})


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
	_update_blur(delta)
	for id in _trail_timers.keys():
		_trail_timers[id] -= delta
		_ghost_clock[id] -= delta
		if _ghost_clock[id] <= 0.0 and _rigs.has(id) and (_rigs[id].rig_view as Node2D).visible 				and not (_rigs[id].rig_view is SpriteView):  # çizimli karakterde silüet yerine renkli dash çizgisi
			_ghost_clock[id] = GHOST_INTERVAL
			var polys: Array = []
			for part in _snapshot(_rigs[id].rig_view):
				polys.append(part.pts)
			_ghosts.append({"polys": polys, "t": GHOST_LIFE})
		if _trail_timers[id] <= 0.0:
			_trail_timers.erase(id)
			_ghost_clock.erase(id)
			_dash_dirs.erase(id)
	_tick_list(_ghosts, delta)
	_tick_list(_lunge_streaks, delta)
	_tick_list(_copies, delta)
	_tick_list(_arcs, delta)
	for sl in _slashes:
		sl.t -= delta
		if sl.t > 0.0:
			_update_slash(sl)
	for i in range(_slashes.size() - 1, -1, -1):
		if _slashes[i].t <= 0.0:
			(_slashes[i].sprite as Node).queue_free()
			_slashes.remove_at(i)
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
	if _blur_layer != null:
		_blur_layer.queue_redraw()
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
		var feet := _interp.pos_of("f%d" % id, alpha)
		var sel := AnimSelect.select(f, _time + id * 0.37, alpha, feet.x)
		view.visible = sel.name != ""
		if not view.visible:
			continue
		view.position = feet
		if view is SpriteView:
			(view as SpriteView).apply(sel.name, sel.u, AnimSelect.visual_facing(f))
		else:
			var rv := view as RigView
			rv.apply(rv.rig.clip(sel.name).sample(sel.u), AnimSelect.visual_facing(f))
		view.set_flash(_flashes.get(id, 0.0) / FLASH_TIME)
		var blink := f.invuln > 0.0 and int(f.invuln * 20.0) % 2 == 0
		view.modulate.a = 0.55 if blink else 1.0


## Yakın vuruş evresinde dövüşçünün çizimini örnekler; kısa ömürlü soluk art görüntüler hareketi bulanıklaştırır.
func _update_blur(delta: float) -> void:
	for id in _rigs.keys():
		var f: Fighter = _world.fighters.get(id)
		var view = _rigs[id].rig_view
		if f == null or not f.alive or not (view is SpriteView) or not view.visible:
			continue
		var melee := f.attack_phase == Combat.PHASE_ACTIVE and BLUR_KINDS.has(f.attack_kind)
		if not (melee or f.lunging):
			_blur_clock.erase(id)
			continue
		_blur_clock[id] = _blur_clock.get(id, 0.0) - delta
		if _blur_clock[id] > 0.0:
			continue
		_blur_clock[id] = BLUR_STEP
		var copy: Dictionary = (view as SpriteView).current_copy()
		if not copy.is_empty():
			copy["t"] = BLUR_LIFE
			_blur.append(copy)
	_tick_list(_blur, delta)


func _draw_blur() -> void:
	var inv := _blur_layer.get_global_transform().affine_inverse()
	for b in _blur:
		var k: float = clampf(b.t / BLUR_LIFE, 0.0, 1.0)
		var tint := Color.WHITE.lerp(b.scarf, BLUR_TINT)
		tint.a = BLUR_ALPHA * k
		_blur_layer.draw_set_transform_matrix(inv * (b.xf as Transform2D))
		_blur_layer.draw_texture(b.texture, b.offset, tint)
	_blur_layer.draw_set_transform_matrix(Transform2D.IDENTITY)


func _tick_list(list: Array, delta: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i].t -= delta
		if list[i].t <= 0.0:
			list.remove_at(i)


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
			var kind := map.tile_at(cx, cy)
			if kind == MapData.ONE_WAY:
				_draw_beam(cx * t, cy * t, t)
			elif kind == MapData.SOLID or kind == MapData.PAD:
				_draw_tile(map, cx, cy, t, kind == MapData.PAD)


func _draw_tile(map: MapData, cx: int, cy: int, t: float, pad: bool) -> void:
	var x := cx * t
	var y := cy * t
	draw_rect(Rect2(x, y, t, t), Palette.GROUND)
	# taş derzleri: yatay orta derz + yarım karo kayan dikey derzler (karoya göre deterministik)
	var line := Palette.GROUND_LINE
	var half := t * 0.5
	draw_rect(Rect2(x, y + half - 1.0, t, 1.0), line)
	var off := 0.0 if (cx + cy) % 2 == 0 else half
	draw_rect(Rect2(x + off + t * 0.25, y, 1.0, half - 1.0), line)
	draw_rect(Rect2(x + fposmod(off + half, t) + t * 0.25, y + half, 1.0, half), line)
	if not map.is_solid(cx, cy - 1):
		draw_rect(Rect2(x, y, t, TILE_TOP_H), Palette.GROUND_TOP)
	if pad:  # ped: üstünde açık yukarı ok
		var m := Vector2(x + half, y + half)
		draw_colored_polygon(PackedVector2Array([m + Vector2(0, -9), m + Vector2(9, 2), m + Vector2(4, 2),
			m + Vector2(4, 9), m + Vector2(-4, 9), m + Vector2(-4, 2), m + Vector2(-9, 2)]), Palette.PAD_MARK)


## Tek yönlü platform: karonun üstünde ince tahta/taş kiriş ve altında küçük dayanaklar.
func _draw_beam(x: float, y: float, t: float) -> void:
	draw_rect(Rect2(x, y, t, BEAM_H), Palette.BEAM)
	draw_rect(Rect2(x, y, t, 2.0), Palette.BEAM_TOP)
	draw_rect(Rect2(x + 3.0, y + BEAM_H, 3.0, 4.0), Palette.BEAM)
	draw_rect(Rect2(x + t - 6.0, y + BEAM_H, 3.0, 4.0), Palette.BEAM)


func _draw_bases() -> void:
	for team in 2:
		var p := _world.map.base_pos[team]
		var c := Palette.TEAM_BODY[team]
		c.a = 0.16
		draw_circle(p, Tuning.FLAG_PICKUP_RADIUS * 1.6, c)
		c.a = 0.85
		draw_rect(Rect2(p.x - 22.0, p.y - 4.0, 44.0, 4.0), c)
		draw_rect(Rect2(p.x - 14.0, p.y - 8.0, 28.0, 4.0), Palette.TEAM_ACCENT[team])


## Duvar: dikey T blok yığını; arkada koyu çekirdek vuruş kutusunu doldurur, kenar takım renginde.
func _draw_walls() -> void:
	for wall in _world.walls:
		var r: Rect2 = wall.rect
		var team: int = wall.team
		var stone := Palette.stone(team)
		draw_rect(r, stone.darkened(0.25))
		var n := maxi(roundi(r.size.y / r.size.x), 1)
		var bh := r.size.y / n
		for i in n:
			var cell := Rect2(r.position.x, r.position.y + i * bh, r.size.x, bh)
			draw_colored_polygon(_t_poly(cell.get_center(), cell.size.x - 2.0, cell.size.y - 2.0, 0.0), stone)
			draw_rect(Rect2(cell.position.x + 1.0, cell.position.y + 1.0, cell.size.x - 2.0, 2.0), Palette.stone_light(team))
		draw_rect(r, Palette.TEAM_BODY[team], false, 2.0)


## T biçimli taş bloğun çokgeni (merkez c, genişlik w, yükseklik h, dönüş rot).
func _t_poly(c: Vector2, w: float, h: float, rot: float) -> PackedVector2Array:
	var hw := w * 0.5
	var hh := h * 0.5
	var bar := h * T_BAR_H
	var sw := w * T_STEM_W * 0.5
	var pts := PackedVector2Array([Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, -hh + bar), Vector2(sw, -hh + bar),
		Vector2(sw, hh), Vector2(-sw, hh), Vector2(-sw, -hh + bar), Vector2(-hw, -hh + bar)])
	return Transform2D(rot, c) * pts


func _draw_flags() -> void:
	for flag in _world.ctf.flags:
		var p := _interp.pos_of("flag%d" % flag.team, alpha)
		var top := p - Vector2(0, 48)
		draw_line(p, top, Palette.GROUND_LINE, 3.0)
		var cloth := PackedVector2Array([top, top + Vector2(26, 8), top + Vector2(0, 16)])
		draw_colored_polygon(cloth, Palette.TEAM_ACCENT[flag.team])
		draw_polyline(PackedVector2Array([cloth[0], cloth[1], cloth[2], cloth[0]]), Palette.TEAM_BODY[flag.team], 2.0)
		if flag.state == FlagState.DROPPED:
			draw_arc(p - Vector2(0, 24), 22.0, 0.0, TAU, 24, Palette.TEAM_BODY[flag.team], 2.0)


func _draw_projectiles() -> void:
	for p in _world.projectiles:
		if p.kind == "hook":
			continue  # kanca ve zinciri efekt katmanında çizilir
		var pos := _interp.pos_of("p%d" % p.id, alpha)
		# taş: küçük, dönen T bloğu (Toprakçı'nın elindeki taşla aynı biçim), takım taş tonunda
		var team: int = p.team
		var size: float = p.radius * 2.2
		var blk := _rock_block()
		if not blk.is_empty():  # Toprakçı çizimli: çizilmiş taş bloğu, dönerek
			var tex: Texture2D = blk.texture
			var ts := tex.get_size() * ROCK_BLOCK_SCALE
			draw_set_transform(pos, _time * ROCK_SPIN + p.id)
			draw_texture_rect(tex, Rect2(-ts * 0.5, ts), false, Palette.stone_light(team).lerp(Color.WHITE, 0.75))
			draw_set_transform(Vector2.ZERO, 0.0)
			continue
		var poly := _t_poly(pos, size, size, _time * ROCK_SPIN + p.id)
		draw_colored_polygon(poly, Palette.stone_light(team))
		draw_polyline(poly + PackedVector2Array([poly[0]]), Palette.TEAM_BODY[team], 2.0)


## Çizimli Toprakçı'nın taş bloğu karesi ({texture, anchor}); çizim yoksa boş.
func _rock_block() -> Dictionary:
	var ss := SpriteSet.for_char(&"earth")
	if ss == null or not ss.fx.has(&"rock_block"):
		return {}
	return (ss.fx[&"rock_block"] as Array)[0]


## Efekt katmanı (iskeletlerin üstünde): izler, yay, parçalar, kıvılcım, kanca zinciri, can çubukları.
func _draw_effects() -> void:
	if _world == null:
		return
	_draw_dash_streaks()
	_draw_lunge_streaks()
	for ghost in _ghosts:
		var gc := Palette.LIGHT
		gc.a = GHOST_ALPHA * ghost.t / GHOST_LIFE
		for pts in ghost.polys:
			if (pts as PackedVector2Array).size() >= 3:
				_fx.draw_colored_polygon(pts, gc)
	for arc in _arcs:
		_draw_arc_trail(arc)
	for c in _copies:
		_draw_copy(c)
	for p in _pieces:
		var pc: Color = p.color
		pc.a = clampf(p.t / SCATTER_TIME, 0.0, 1.0)
		_fx.draw_set_transform(p.pos, p.rot)
		_fx.draw_colored_polygon(p.pts, pc)
	_fx.draw_set_transform(Vector2.ZERO, 0.0)
	for s in _sparks:
		_draw_spark(s)
	_draw_swing_chains()
	_draw_glints()
	_draw_hooks()
	for id in _world.fighters:
		_draw_fighter_overlay(_world.fighters[id])
	if debug_hitboxes:
		_draw_debug()


## Çizim kopyası: konumundan sürüklenir, küçülür, söner.
func _draw_copy(c: Dictionary) -> void:
	var k: float = 1.0 - c.t / c.life  # 0..1 ilerleme
	var xf: Transform2D = c.xf
	var sc := lerpf(1.0, c.shrink, k)
	var local := _fx.get_global_transform().affine_inverse() * xf
	local = Transform2D(local.x * sc, local.y * sc, local.origin + (c.vel as Vector2) * (k * c.life))
	_fx.draw_set_transform_matrix(local)
	_fx.draw_texture(c.texture, c.offset, Color(1, 1, 1, c.alpha * (1.0 - k)))
	_fx.draw_set_transform_matrix(Transform2D.IDENTITY)


## F4 vuruş alanı katmanı: gövde kutuları, aktif saldırı alanı, mermi yarıçapları, duvar kutuları.
func _draw_debug() -> void:
	for id in _world.fighters:
		var f: Fighter = _world.fighters[id]
		if not f.alive:
			continue
		var feet := _interp.pos_of("f%d" % id, alpha)
		var s := f.size()
		var body := Rect2(feet.x - s.x * 0.5, feet.y - s.y, s.x, s.y)
		_fx.draw_rect(body, DEBUG_BODY, false, DEBUG_LINE)
		if f.lunging:
			_fx.draw_rect(body.grow(Tuning.LUNGE_HIT_MARGIN), DEBUG_ATTACK, false, DEBUG_LINE)
		if f.attack_phase == Combat.PHASE_ACTIVE:
			var shape := _melee_shape(f, f.attack_kind)
			if shape != Vector2.ZERO:
				_draw_debug_sector(body.get_center(), f.attack_aim.angle(), deg_to_rad(shape.y) * 0.5, shape.x)
	for p in _world.projectiles:
		_fx.draw_arc(_interp.pos_of("p%d" % p.id, alpha), p.radius, 0.0, TAU, 20, DEBUG_PROJ, DEBUG_LINE)
	for wall in _world.walls:
		_fx.draw_rect(wall.rect, DEBUG_PROJ, false, DEBUG_LINE)


func _draw_debug_sector(origin: Vector2, mid: float, half: float, reach: float) -> void:
	var pts := PackedVector2Array([origin])
	var n := 16
	for i in n + 1:
		pts.append(origin + Vector2.from_angle(mid - half + 2.0 * half * i / n) * reach)
	_fx.draw_colored_polygon(pts, DEBUG_ATTACK_FILL)
	pts.append(origin)
	_fx.draw_polyline(pts, DEBUG_ATTACK, DEBUG_LINE)


## Dash: gövdeden dash yönünün tersine uzanan, takım renginde sivri çizgi (8 yönde de çalışır).
func _draw_dash_streaks() -> void:
	for id in _trail_timers:
		var cached: Dictionary = _rigs.get(id, {})
		if not (cached.get("rig_view") is SpriteView) or not _dash_dirs.has(id):
			continue
		var rv := cached.rig_view as SpriteView
		var team: int = _world.fighters[id].team if _world.fighters.has(id) else 0
		var col: Color = Palette.TEAM_SCARF[clampi(team, 0, Palette.TEAM_SCARF.size() - 1)]
		var k := clampf(_trail_timers[id] / TRAIL_TIME, 0.0, 1.0)
		var dir: Vector2 = _dash_dirs[id]
		var o := rv.global_position - Vector2(0, rv.body_size().y * 0.5)
		var n := dir.orthogonal() * DASH_STREAK_WIDTH * 0.5 * k
		var tail := o - dir * DASH_STREAK_LEN * (1.0 - 0.3 * k)
		var near := col
		near.a = DASH_STREAK_ALPHA * k
		var far := col
		far.a = 0.0
		_fx.draw_polygon(PackedVector2Array([o + n, o - n, tail]), PackedColorArray([near, near, far]))


## Atılma: kılıç ekseni (nişan) boyunca ince, doğrusal çizgi; hilal yok.
func _draw_lunge_streaks() -> void:
	for st in _lunge_streaks:
		var cached: Dictionary = _rigs.get(st.id, {})
		if not (cached.get("rig_view") is SpriteView):
			continue
		var k := clampf(st.t / LUNGE_STREAK_TIME, 0.0, 1.0)
		var dir: Vector2 = st.aim
		var hand: Vector2 = (cached.rig_view as SpriteView).bone_global_position(&"hand")
		var a := hand - dir * LUNGE_STREAK_BACK
		var b := hand + dir * LUNGE_STREAK_LEN
		var n := dir.orthogonal() * LUNGE_STREAK_WIDTH * 0.5
		var c := SPARK_COLOR_LIGHT
		c.a = k
		var z := c
		z.a = 0.0
		_fx.draw_polygon(PackedVector2Array([a + n * 0.2, a - n * 0.2, b - n, b + n]), PackedColorArray([z, z, c, c]))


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
			from = _fx.to_local(_rigs[p.owner_id].rig_view.bone_global_position(&"hand"))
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


## Çizimli karakterde görüntü gövde kutusundan uzun olabilir (sarık, kılıç); çubuk/bayrak işareti onun üstüne konur.
func _visual_height(f: Fighter) -> float:
	var cached: Dictionary = _rigs.get(f.id, {})
	if cached.get("rig_view") is SpriteView:
		return (cached.rig_view as SpriteView).visual_height()
	return 0.0


func _draw_fighter_overlay(f: Fighter) -> void:
	if not f.alive:
		return
	var feet := _interp.pos_of("f%d" % f.id, alpha)
	var top := feet.y - maxf(f.size().y, _visual_height(f))
	if f.carrying != -1:
		_fx.draw_circle(Vector2(feet.x, top - 6.0), 5.0, Palette.TEAM_BODY[f.carrying])
		_fx.draw_circle(Vector2(feet.x, top - 6.0), 3.0, Palette.TEAM_ACCENT[f.carrying])
	# can çubuğu (oyuncununki HUD'da)
	if f.id != _player_id:
		var top_left := Vector2(feet.x - BAR_WIDTH * 0.5, top - 16.0)
		_fx.draw_rect(Rect2(top_left, Vector2(BAR_WIDTH, 4.0)), Color(0, 0, 0, 0.6))
		_fx.draw_rect(Rect2(top_left, Vector2(BAR_WIDTH * float(f.hp) / float(f.def.hp), 4.0)), Color("#4ade80"))


## Evre ilerlemesi (0..1), AnimSelect ile aynı (ara değerlemeli).
func _phase_u(f: Fighter) -> float:
	var dur := Combat.phase_duration(f, f.attack_kind, f.attack_phase)
	return 1.0 if dur <= 0.0 else clampf((f.attack_t + alpha * AnimSelect.TICK_DT) / dur, 0.0, 1.0)


## Savurma topuzunun duruşu (yalnızca görüntü): {"a": gövde merkezinden yerel açı (0 = ileri, + = aşağı), "r": uzaklık, "wave": 0..1}.
## Hazırlıkta aşağı-geriden başlayıp geriden dönerek vuruş yayının başına gelir; vuruşta sim'deki yay (−açı/2..+açı/2, menzil)
## boyunca süpürür; toparlanmada çarpıp aşağı sarkar.
func _swing_pose(f: Fighter, u: float) -> Dictionary:
	var reach: float = f.def.swing_range
	var half := deg_to_rad(f.def.swing_arc_deg) * 0.5
	var phi := atan2(f.attack_aim.y, maxf(absf(f.attack_aim.x), 0.0001))
	var start := phi - half  ## vuruş yayının başı
	var end := phi + half
	match f.attack_phase:
		Combat.PHASE_WINDUP:
			var hang := deg_to_rad(SWING_HANG_DEG)
			var e := pow(u, 1.6)
			return {"a": lerpf(hang, start + TAU, e), "r": lerpf(SWING_HANG_REACH, 1.0, e * e) * reach, "wave": 0.0}
		Combat.PHASE_ACTIVE:
			return {"a": lerpf(start, end, u) + TAU, "r": reach, "wave": 0.0}
		_:
			var e := 1.0 - pow(1.0 - u, 2.0)
			return {"a": lerpf(end, deg_to_rad(SWING_REST_DEG), e) + TAU, "r": lerpf(1.0, 0.3, e) * reach, "wave": 1.0 - u}


## Zincirci savurması: elden topuza halkalı zincir; topuz vuruş yayında. Boyalı zincir karelerden silinmiştir.
func _draw_swing_chains() -> void:
	for id in _world.fighters:
		var f: Fighter = _world.fighters[id]
		var cached: Dictionary = _rigs.get(id, {})
		if not f.alive or f.attack_kind != &"swing" or f.attack_phase == Combat.PHASE_NONE or not (cached.get("rig_view") is SpriteView):
			continue
		var rv := cached.rig_view as SpriteView
		if not rv.visible:
			continue
		var sx := float(AnimSelect.visual_facing(f))
		var center := rv.global_position - Vector2(0, f.size().y * 0.5)
		var pose := _swing_pose(f, _phase_u(f))
		var a: float = pose.a
		var mace := center + Vector2(sx * cos(a), sin(a)) * float(pose.r)
		_draw_rope(_fx.to_local(rv.hand_point()), _fx.to_local(mace), a, sx, f.def.swing_range, pose.wave)


## El → topuz: gevşeklikle sarkan, süpürme yönünün tersine geride kalan, toparlanmada dalgalanan halkalı zincir + topuz.
func _draw_rope(hand: Vector2, mace: Vector2, a: float, sx: float, length: float, wave: float) -> void:
	var d := hand.distance_to(mace)
	var axis := (mace - hand) / maxf(d, 0.001)
	var perp := Vector2(-axis.y, axis.x)
	var tangent := Vector2(-sx * sin(a), cos(a))  # topuzun dönme yönü
	var lag := -tangent.dot(perp) * SWING_LAG * length  # geride kalan yana eğrilik
	var slack := sqrt(maxf(length * length * 0.8 - d * d, 0.0)) * SWING_SLACK
	var ctrl := (hand + mace) * 0.5 + perp * lag + Vector2(0, slack)
	var pts := PackedVector2Array()
	for i in CHAIN_LINKS + 1:
		var t := float(i) / CHAIN_LINKS
		var p := hand.lerp(ctrl, t).lerp(ctrl.lerp(mace, t), t)
		p += perp * (SWING_WAVE * wave * sin(t * TAU * 1.5 - _time * 40.0) * sin(t * PI))
		pts.append(p)
	for i in CHAIN_LINKS:
		_fx.draw_line(pts[i], pts[i + 1], CHAIN_LINK_DARK, 3.0)
		_fx.draw_line(pts[i], pts[i + 1], CHAIN_LINK_LIGHT if i % 2 == 0 else CHAIN_LINK_LIGHT.darkened(0.25), 1.5)
	var m := pts[CHAIN_LINKS]
	for k in MACE_SPIKES:
		var dir := Vector2.from_angle(TAU * k / MACE_SPIKES + a * 2.0)
		_fx.draw_line(m + dir * MACE_RADIUS * 0.8, m + dir * (MACE_RADIUS + 4.0), MACE_DARK, 2.5)
	_fx.draw_circle(m, MACE_RADIUS, MACE_DARK)
	_fx.draw_circle(m - Vector2(2.0, 2.0), MACE_RADIUS * 0.55, MACE_LIGHT)


## Hazırlığın son anında silah ucunda parlak yıldız: rakip gelen saldırıyı okuyabilsin. Yalnızca görüntü.
func _draw_glints() -> void:
	for id in _world.fighters:
		var f: Fighter = _world.fighters[id]
		var cached: Dictionary = _rigs.get(id, {})
		if not f.alive or f.attack_phase != Combat.PHASE_WINDUP or not GLINT_KINDS.has(f.attack_kind) or not (cached.get("rig_view") is SpriteView):
			continue
		var rv := cached.rig_view as SpriteView
		var dur := Combat.phase_duration(f, f.attack_kind, f.attack_phase)
		var window := minf(GLINT_TIME, dur)
		var remain := dur - (f.attack_t + alpha * AnimSelect.TICK_DT)
		if remain > window or not rv.visible:
			continue
		var k := clampf(1.0 - remain / maxf(window, 0.001), 0.0, 1.0)
		var sx := float(AnimSelect.visual_facing(f))
		var p: Vector2
		match f.attack_kind:
			&"swing":
				var center := rv.global_position - Vector2(0, f.size().y * 0.5)
				var pose := _swing_pose(f, _phase_u(f))
				p = center + Vector2(sx * cos(pose.a), sin(pose.a)) * float(pose.r)
			&"rock":
				p = rv.hand_point()
			_:  # kılıç ucu: izin başladığı yönde elden uzağa
				var hand := rv.bone_global_position(&"hand")
				hand.y = rv.global_position.y - rv.body_size().y * SLASH_HAND_HEIGHT
				var sweep0 := 0.0
				if f.attack_kind == &"combo":
					sweep0 = (SLASH_SWEEP_DEG[clampi(f.attack_step, 0, SLASH_SWEEP_DEG.size() - 1)] as Array)[0]
				var phi := atan2(f.attack_aim.y, absf(f.attack_aim.x)) + deg_to_rad(sweep0)
				p = hand + Vector2(sx * cos(phi), sin(phi)) * GLINT_BLADE_LEN
		_draw_glint(_fx.to_local(p), k)


func _draw_glint(p: Vector2, k: float) -> void:
	var sz := GLINT_SIZE * (0.45 + 0.55 * k)
	var c := Color(1, 1, 1, 0.55 + 0.45 * k)
	_fx.draw_line(p - Vector2(sz, 0), p + Vector2(sz, 0), c, 2.0)
	_fx.draw_line(p - Vector2(0, sz), p + Vector2(0, sz), c, 2.0)
	var dg := sz * 0.55
	_fx.draw_line(p - Vector2(dg, dg), p + Vector2(dg, dg), c, 1.5)
	_fx.draw_line(p - Vector2(dg, -dg), p + Vector2(dg, -dg), c, 1.5)
	_fx.draw_circle(p, sz * 0.3, SPARK_COLOR_LIGHT)
	_fx.draw_circle(p, sz * 0.18, Color.WHITE)
