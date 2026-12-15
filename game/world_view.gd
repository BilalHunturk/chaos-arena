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
## Ekran sarsıntısı "travma" modeli (Eiserloh): olaylar travma ekler, kayma = SHAKE_MAX × travma², travma doğrusal söner.
## Yalnızca yerel oyuncunun vurduğu ya da yediği olaylar sarsar; vuruş yönünde kısa bir itki de eklenir.
const SHAKE_MAX := 12.0  ## travma 1'deki en büyük kayma (px)
const SHAKE_HIT := 0.5  ## travma: hafif vuruş (~3 px)
const SHAKE_HEAVY := 0.75  ## ağır vuruş (bitirici, atılma, kesinti) (~7 px)
const SHAKE_DEATH := 0.9  ## öldürme/ölme (~10 px)
const TRAUMA_DECAY := 4.0  ## travma/sn: hafif ~0,12 sn, ölüm ~0,22 sn
const KICK_HIT := 3.0  ## vuruş yönündeki itki (px)
const KICK_HEAVY := 7.0
const KICK_DECAY := 30.0  ## itkinin üstel sönme hızı (1/sn)
const STOP_JITTER := 3.0  ## isabet donmasında vurulanın titremesi (px; yerde yatay, havada dikey; giderek azalır)
const STOP_JITTER_FREQ := 95.0
const CARRIER_PULSE_FREQ := 6.0  ## taşıyıcı parıltısının nabız hızı (rad/sn)
const BLOOD_COLOR := Color("#c0182f")
const BLOOD_GRAVITY := 900.0
const BLEED_DRIP_EVERY := 0.12  ## kanayan dövüşçüden damla aralığı (sn)
const INTERRUPT_COLOR := Color("#ff9d3a")

var alpha := 0.0
var debug_hitboxes := false  ## F4: vuruş alanı katmanı
var shake_offset := Vector2.ZERO
var shake_scale := 1.0

var _world: World
var _interp: RenderInterp
var _player_id := 0
var _trauma := 0.0
var _kick := Vector2.ZERO
var _jitter_life := {}  ## vurulan dövüşçü id -> titremenin toplam süresi
var _time := 0.0
var _flashes := {}  ## dövüşçü id -> kalan süre
var _jitter := {}  ## vurulan dövüşçü id -> kalan titreme süresi (isabet donması)
var _drip_clock := {}  ## kanayan dövüşçü id -> sonraki damlaya kalan süre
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
var _rings: Array = []  ## genişleyen vurgu halkaları {pos, r0, r1, color, t, life}
var _beams: Array = []  ## yankı patlaması ışınları {a, b, color, t, life}
var _callouts: Array = []  ## kısa dövüş etiketleri {pos, text, color, t, life}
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
	_trauma = 0.0
	_kick = Vector2.ZERO
	_flashes.clear()
	_jitter.clear()
	_jitter_life.clear()
	_drip_clock.clear()
	_trail_timers.clear()
	_ghost_clock.clear()
	_dash_dirs.clear()
	_lunge_streaks.clear()
	_ghosts.clear()
	_blur.clear()
	_blur_clock.clear()
	_arcs.clear()
	_rings.clear()
	_beams.clear()
	_callouts.clear()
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
				if e.kind == &"bleed":
					_flashes[e.target] = FLASH_TIME * 0.5
					_add_blood(e.pos, 7, 200.0)
					continue
				var heavy: bool = e.get("heavy", false)
				if _involves_player(e):
					_add_trauma(SHAKE_HEAVY if heavy else SHAKE_HIT, e.get("dir", Vector2.ZERO), KICK_HEAVY if heavy else KICK_HIT)
				_flashes[e.target] = FLASH_TIME
				_jitter[e.target] = Tuning.HITSTOP_HEAVY if heavy else Tuning.HITSTOP_LIGHT
				_jitter_life[e.target] = _jitter[e.target]
				_add_sparks(e.pos, e.kind)
				if e.kind == &"lunge":
					_add_blood(e.pos, 10, 320.0)
			"interrupt":
				if _involves_player(e):
					_add_trauma(SHAKE_HEAVY)
				for i in 12:  # kesinti: turuncu, uzun ışınlar
					_sparks.append({"pos": e.pos, "vel": Vector2.from_angle(TAU * i / 12.0) * 420.0,
						"kind": "line", "len": 22.0, "size": 3.0, "color": INTERRUPT_COLOR, "t": SPARK_TIME})
				_add_callout(e.pos - Vector2(0, 28), "KESİNTİ!", INTERRUPT_COLOR)
			"clash":
				if e.get("a", -1) == _player_id or e.get("b", -1) == _player_id:
					_add_trauma(SHAKE_HEAVY)
				_rings.append({"pos": e.pos, "r0": 10.0, "r1": 74.0, "color": Color("#fff3a1"), "t": 0.22, "life": 0.22})
				for i in 14:
					_sparks.append({"pos": e.pos, "vel": Vector2.from_angle(TAU * i / 14.0) * randf_range(260.0, 480.0),
						"kind": "line", "len": 20.0, "size": 2.6, "color": Color("#fff3a1"), "t": SPARK_TIME * 1.1})
				_add_callout(e.pos - Vector2(0, 32), "ÇARPIŞMA!", Color("#fde047"))
			"perfect_dodge":
				if e.get("target", -1) == _player_id:
					_add_trauma(0.3)
				_rings.append({"pos": e.pos, "r0": 14.0, "r1": 88.0, "color": Color("#67e8f9"), "t": 0.26, "life": 0.26})
				_add_callout(e.pos - Vector2(0, 36), "MÜKEMMEL KAÇIŞ!", Color("#67e8f9"))
			"bleed_detonate":
				if _involves_player(e):
					_add_trauma(SHAKE_DEATH)
				_rings.append({"pos": e.pos, "r0": 12.0, "r1": 92.0, "color": BLOOD_COLOR, "t": 0.28, "life": 0.28})
				_add_blood(e.pos, 18, 420.0)
				_add_callout(e.pos - Vector2(0, 34), "KAN PATLAMASI!", Color("#fb7185"))
			"deflect":
				_rings.append({"pos": e.pos, "r0": 8.0, "r1": 52.0, "color": Color.WHITE, "t": 0.18, "life": 0.18})
				for i in 8:
					_sparks.append({"pos": e.pos, "vel": Vector2.from_angle(TAU * i / 8.0) * 340.0,
						"kind": "line", "len": 14.0, "size": 2.0, "color": Color.WHITE, "t": SPARK_TIME})
				_add_callout(e.pos - Vector2(0, 24), "KESİLDİ!", Color.WHITE)
			"wall_shatter", "wall_break":
				if _involves_player(e):
					_add_trauma(SHAKE_HEAVY if e.type == "wall_shatter" else SHAKE_HIT)
				for i in 12:
					var a := randf_range(-PI, 0.0)
					_sparks.append({"pos": e.pos, "vel": Vector2.from_angle(a) * randf_range(160.0, 380.0),
						"kind": "stone", "len": 0.0, "size": randf_range(3.5, 6.5), "color": STONE_COLOR, "t": SPARK_TIME * 1.6})
				if e.type == "wall_shatter":
					_add_callout(e.pos - Vector2(0, 30), "ŞARAPNEL!", Color("#fbbf24"))
			"barricade_break":
				_add_trauma(0.45)
				for i in 14:
					var a := randf_range(-PI, 0.0)
					_sparks.append({"pos": e.pos, "vel": Vector2.from_angle(a) * randf_range(140.0, 360.0),
						"kind": "stone", "len": 0.0, "size": randf_range(3.0, 6.0), "color": Palette.BARRICADE_WOOD_LIGHT, "t": SPARK_TIME * 1.8})
				_add_callout(e.pos - Vector2(0, 32), "BARİKAT KIRILDI!", Color("#fbbf24"))
			"portal":
				_rings.append({"pos": e.from, "r0": 8.0, "r1": 58.0, "color": Color("#a855f7"), "t": 0.25, "life": 0.25})
				_rings.append({"pos": e.to, "r0": 52.0, "r1": 10.0, "color": Color("#38bdf8"), "t": 0.25, "life": 0.25})
			"pickup_heal":
				_rings.append({"pos": e.pos, "r0": 10.0, "r1": 64.0, "color": Color("#4ade80"), "t": 0.28, "life": 0.28})
				_add_callout(e.pos - Vector2(0, 26), "+%d CAN" % Tuning.HEAL_AMOUNT, Color("#4ade80"))
			"pickup_buff":
				if e.get("target", -1) == _player_id:
					_add_trauma(0.4)
				_rings.append({"pos": e.pos, "r0": 14.0, "r1": 88.0, "color": Color("#fbbf24"), "t": 0.32, "life": 0.32})
				_add_callout(e.pos - Vector2(0, 32), "KAOS RÜNÜ!", Color("#fbbf24"))
			"halftime":
				_sparks.clear()
				_beams.clear()
				_rings.clear()
				_trail_timers.clear()
				_blur.clear()
			"fissure_slam":
				if _involves_player(e):
					_add_trauma(SHAKE_HEAVY, Vector2.DOWN, KICK_HEAVY)
				for i in 10:
					_sparks.append({"pos": e.pos, "vel": Vector2(randf_range(-280.0, 280.0), randf_range(-240.0, -60.0)),
						"kind": "stone", "len": 0.0, "size": randf_range(3.0, 5.5), "color": STONE_COLOR, "t": SPARK_TIME * 1.4})
			"echo_burst":
				if _involves_player(e):
					_add_trauma(SHAKE_HEAVY)
				_beams.append({"a": e.a, "b": e.b, "color": Palette.TEAM_SCARF[clampi(int(e.team), 0, 1)], "t": 0.24, "life": 0.24})
			"anchor_bind":
				_rings.append({"pos": e.pos, "r0": 18.0, "r1": 70.0, "color": CHAIN_LINK_LIGHT, "t": 0.24, "life": 0.24})
				_add_callout(e.pos - Vector2(0, 34), "BAĞLANDI!", Color("#fcd34d"))
			"slingshot":
				_rings.append({"pos": e.pos, "r0": 10.0, "r1": 56.0, "color": Color("#fde68a"), "t": 0.2, "life": 0.2})
			"death":
				if _involves_player(e):
					_add_trauma(SHAKE_DEATH)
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


## Olay yerel oyuncuyu ilgilendiriyor mu (vuran ya da vurulan)? Başkalarının kavgası ekranı sarsmaz.
func _add_callout(pos: Vector2, text: String, color: Color) -> void:
	_callouts.append({"pos": pos, "text": text, "color": color, "t": 0.72, "life": 0.72})


func _involves_player(e: Dictionary) -> bool:
	return e.get("target", -1) == _player_id or e.get("source", -1) == _player_id


func _add_trauma(amount: float, dir := Vector2.ZERO, kick := 0.0) -> void:
	_trauma = clampf(maxf(_trauma, amount), 0.0, 1.0)
	if dir != Vector2.ZERO:
		_kick += dir.normalized() * kick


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
	var reach: float = Combat.melee_shape(src, &"combo").x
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
	var shape := Combat.melee_shape(src, e.kind)
	if shape == Vector2.ZERO:
		return
	_arcs.append({"pos": src.center(), "dir": e.dir, "range": shape.x, "half": deg_to_rad(shape.y) * 0.5,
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
	_trauma = maxf(_trauma - TRAUMA_DECAY * delta, 0.0)
	_kick *= exp(-KICK_DECAY * delta)
	shake_offset = (Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * SHAKE_MAX * _trauma * _trauma + _kick) * maxf(shake_scale, 0.0)
	for id in _flashes.keys():
		_flashes[id] -= delta
		if _flashes[id] <= 0.0:
			_flashes.erase(id)
	for id in _jitter.keys():
		_jitter[id] -= delta
		if _jitter[id] <= 0.0:
			_jitter.erase(id)
			_jitter_life.erase(id)
	_update_bleed_drips(delta)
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
	_tick_list(_rings, delta)
	_tick_list(_beams, delta)
	for co in _callouts:
		co.pos.y -= 42.0 * delta
	_tick_list(_callouts, delta)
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
		elif s.kind == "drop":
			s.vel.y += BLOOD_GRAVITY * delta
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
		if _jitter.has(id):  # isabet donmasında vurulan yerinde titrer: yerde yatay, havada dikey; giderek azalır
			var amp := STOP_JITTER * clampf(_jitter[id] / maxf(_jitter_life.get(id, 1.0), 0.001), 0.0, 1.0)
			var wob := sin(_time * STOP_JITTER_FREQ) * amp
			if f.on_floor:
				view.position.x += wob
			else:
				view.position.y += wob
		if view is SpriteView:
			(view as SpriteView).apply(sel.name, sel.u, AnimSelect.visual_facing(f))
		else:
			var rv := view as RigView
			rv.apply(rv.rig.clip(sel.name).sample(sel.u), AnimSelect.visual_facing(f))
		view.set_flash(_flashes.get(id, 0.0) / FLASH_TIME)
		var blink := f.invuln > 0.0 and int(f.invuln * 20.0) % 2 == 0
		var alpha_vis := 0.55 if blink else 1.0
		# LoL pusu çalısı gizlenmesi: dost/kendin yarı saydam görünür; düşman yakında değilse görünmez!
		if f.stealthed:
			var me: Fighter = _world.fighters.get(_player_id)
			if me != null and f.team != me.team and f.center().distance_to(me.center()) > Tuning.BRUSH_REVEAL_DIST:
				alpha_vis = 0.0
			else:
				alpha_vis = minf(alpha_vis, 0.42)
		view.modulate.a = alpha_vis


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
	_draw_barricades()
	_draw_portals_and_pickups()
	_draw_koth_zone()
	_draw_bases()
	_draw_walls()
	_draw_carrier_glow()
	_draw_flags()
	_draw_projectiles()


## Bayrak taşıyıcının arkasında taşınan bayrağın renginde nabız gibi atan parıltı (uzaktan seçilsin).
func _draw_carrier_glow() -> void:
	var pulse := 0.5 + 0.5 * sin(_time * CARRIER_PULSE_FREQ)
	for id in _world.fighters:
		var f: Fighter = _world.fighters[id]
		if not f.alive or f.carrying == -1:
			continue
		var c := _interp.pos_of("f%d" % id, alpha) - Vector2(0, f.size().y * 0.5)
		var col := Color("#facc15") if f.carrying == CtfRules.NEUTRAL_FLAG else Palette.TEAM_SCARF[clampi(f.carrying, 0, 1)]
		var r := f.size().y * 0.75
		for i in 3:
			col.a = (0.10 + 0.08 * pulse) * (3 - i) / 3.0
			draw_circle(c, r * (0.7 + 0.25 * i + 0.08 * pulse), col)


## Surları Tut (KOTH) hakimiyet bölgesi: yer çemberi, ışık sütunu ve sahiplik rengi.
func _draw_koth_zone() -> void:
	if _world.ctf.mode != CtfRules.MODE_KOTH:
		return
	var zc: Vector2 = _world.ctf.zone_pos - Vector2(0, 36.0)
	var r: float = _world.ctf.zone_radius
	var own: int = _world.ctf.zone_owner
	var col := Color("#fde047") if own == -1 else (Color("#3b82f6") if own == 0 else (Color("#ef4444") if own == 1 else Color("#fb923c")))
	var pulse := 0.5 + 0.5 * sin(_time * (10.0 if own == 2 else 4.0))
	draw_circle(zc, r, Color(col, 0.12 + 0.08 * pulse))
	draw_arc(zc, r, 0.0, TAU, 48, Color(col, 0.85), 3.5)
	draw_arc(zc, r - 8.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(_world.ctf.zone_timer / CtfRules.KOTH_ROTATE_TIME, 0.0, 1.0), 40, Color(1, 1, 1, 0.55), 2.0)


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
			if kind == MapData.WIND:
				_draw_wind_tile(cx, cy, t)
			elif kind == MapData.BRUSH:
				_draw_brush_tile(cx, cy, t)
			elif kind == MapData.ONE_WAY:
				_draw_beam(map, cx, cy, t)
			elif kind == MapData.SOLID or kind == MapData.PAD:
				_draw_tile(map, cx, cy, t, kind == MapData.PAD)


func _draw_brush_tile(cx: int, cy: int, t: float) -> void:
	var x := cx * t
	var y := cy * t
	var sway := sin(_time * 2.4 + float(cx) * 0.9) * 3.0
	draw_rect(Rect2(x, y + 4.0, t, t - 4.0), Color("#1e462a", 0.55))
	for k in 3:
		var bx := x + 6.0 + k * 10.0
		var pts := PackedVector2Array([
			Vector2(bx - 5.0, y + t),
			Vector2(bx + sway, y + 3.0 + float((cx + k) % 2) * 5.0),
			Vector2(bx + 5.0, y + t),
		])
		draw_colored_polygon(pts, Color("#2c6b3d", 0.82) if k % 2 == 0 else Color("#3c8c4f", 0.78))


func _draw_portals_and_pickups() -> void:
	# Bağlı geçitler (1 <-> 2): dönen mor-camgöbeği halka
	for pt in _world.map.portals:
		var p: Vector2 = pt.pos
		var c1 := Color("#a855f7") if int(pt.id) == 1 else Color("#38bdf8")
		var c2 := Color("#38bdf8") if int(pt.id) == 1 else Color("#a855f7")
		draw_circle(p, 24.0, Color(c1, 0.22))
		draw_arc(p, 22.0, _time * 4.0, _time * 4.0 + PI * 1.4, 20, c1, 3.5)
		draw_arc(p, 15.0, -_time * 5.2, -_time * 5.2 + PI * 1.3, 18, c2, 2.5)
		draw_circle(p, 6.0, Color(1, 1, 1, 0.75))

	# Şifa çeşmeleri (+) ve Kaos Rünü (!)
	var bob := sin(_time * 4.5) * 4.0
	for pk in _world.pickups:
		var p: Vector2 = pk.pos
		var is_heal: bool = pk.kind == "heal"
		var col := Color("#4ade80") if is_heal else Color("#fbbf24")
		var max_r := Tuning.HEAL_RESPAWN if is_heal else Tuning.BUFF_RESPAWN
		if float(pk.respawn_timer) > 0.0:
			var prog := 1.0 - clampf(float(pk.respawn_timer) / maxf(max_r, 0.01), 0.0, 1.0)
			draw_arc(p, 16.0, 0.0, TAU, 24, Color(0, 0, 0, 0.3), 3.0)
			draw_arc(p, 16.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 24, Color(col, 0.75), 3.0)
			continue
		var cp := p + Vector2(0, bob)
		draw_circle(cp, 20.0, Color(col, 0.22))
		if is_heal:
			draw_rect(Rect2(cp.x - 10.0, cp.y - 3.5, 20.0, 7.0), col)
			draw_rect(Rect2(cp.x - 3.5, cp.y - 10.0, 7.0, 20.0), col)
		else:
			var dia := PackedVector2Array([cp + Vector2(0, -14), cp + Vector2(12, 0), cp + Vector2(0, 14), cp + Vector2(-12, 0)])
			draw_colored_polygon(dia, col)
			draw_polyline(dia + PackedVector2Array([dia[0]]), Color.WHITE, 2.0)


func _draw_wind_tile(cx: int, cy: int, t: float) -> void:
	var x := cx * t
	var y := cy * t
	var col := Palette.WIND_COLOR
	col.a = 0.14
	draw_rect(Rect2(x, y, t, t), col)
	# Yukarı akan rüzgâr çizgileri
	var phase := fposmod(_time * 2.8 + float(cx) * 0.37 + float(cy) * 0.21, 1.0)
	var sy := y + t * (1.0 - phase)
	var sx := x + t * (0.28 + 0.44 * fposmod(float(cx * 3 + cy) * 0.29, 1.0))
	var streak := Palette.WIND_COLOR
	streak.a = sin(phase * PI) * 0.65
	draw_line(Vector2(sx, sy), Vector2(sx, maxf(y, sy - 14.0)), streak, 2.0)


func _draw_tile(map: MapData, cx: int, cy: int, t: float, pad: bool) -> void:
	var x := cx * t
	var y := cy * t
	var zone := map.zone_index_at(x + t * 0.5) if map.asymmetric else 1
	var body_col := Palette.FORT_GROUND if zone == 0 else (Palette.BAZAAR_GROUND if zone == 2 else Palette.GROUND)
	var top_col := Palette.FORT_TOP if zone == 0 else (Palette.BAZAAR_TOP if zone == 2 else Palette.GROUND_TOP)
	var line := Palette.FORT_LINE if zone == 0 else (Palette.BAZAAR_LINE if zone == 2 else Palette.GROUND_LINE)
	draw_rect(Rect2(x, y, t, t), body_col)
	var half := t * 0.5
	draw_rect(Rect2(x, y + half - 1.0, t, 1.0), line)
	var off := 0.0 if (cx + cy) % 2 == 0 else half
	draw_rect(Rect2(x + off + t * 0.25, y, 1.0, half - 1.0), line)
	draw_rect(Rect2(x + fposmod(off + half, t) + t * 0.25, y + half, 1.0, half), line)
	if not map.is_solid(cx, cy - 1):
		draw_rect(Rect2(x, y, t, TILE_TOP_H), top_col)
		# Hisar sur dişleri (her çift karoda küçük kale mazgalı vurgusu)
		if map.asymmetric and zone == 0 and cy > 2 and cy < map.height - 3 and cx % 2 == 0:
			draw_rect(Rect2(x + 4.0, y - 4.0, t - 8.0, 4.0), top_col)
	if pad:  # ped: üstünde açık yukarı ok
		var m := Vector2(x + half, y + half)
		draw_colored_polygon(PackedVector2Array([m + Vector2(0, -9), m + Vector2(9, 2), m + Vector2(4, 2),
			m + Vector2(4, 9), m + Vector2(-4, 9), m + Vector2(-4, 2), m + Vector2(-9, 2)]), Palette.PAD_MARK)


## Tek yönlü platform: Hisar'da demir/taş köprü, Orta'da ahşap kiriş, Çarşı'da çizgili pazar tentesi!
func _draw_beam(map: MapData, cx: int, cy: int, t: float) -> void:
	var x := cx * t
	var y := cy * t
	var zone := map.zone_index_at(x + t * 0.5) if map.asymmetric else 1
	var beam_col := Palette.FORT_BEAM if zone == 0 else (Palette.BAZAAR_BEAM if zone == 2 else Palette.BEAM)
	var top_col := Palette.FORT_BEAM_TOP if zone == 0 else (Palette.BAZAAR_BEAM_TOP if zone == 2 else Palette.BEAM_TOP)
	draw_rect(Rect2(x, y, t, BEAM_H), beam_col)
	if map.asymmetric and zone == 2 and cx % 2 == 0:
		# Kapalı Çarşı çizgili tente deseni
		draw_rect(Rect2(x, y, t * 0.5, BEAM_H), top_col)
	draw_rect(Rect2(x, y, t, 2.0), top_col)
	draw_rect(Rect2(x + 3.0, y + BEAM_H, 3.0, 4.0), beam_col)
	draw_rect(Rect2(x + t - 6.0, y + BEAM_H, 3.0, 4.0), beam_col)


## Kırılabilir harita barikatları: sağlamken ahşap + demir şeritli kapı, kırılınca yeniden kurulum çerçevesi.
func _draw_barricades() -> void:
	for b in _world.barricades:
		var r: Rect2 = b.rect
		if int(b.hp) <= 0:
			var prog := 1.0 - clampf(float(b.respawn_timer) / maxf(Tuning.BARRICADE_RESPAWN, 0.01), 0.0, 1.0)
			draw_rect(r, Color(Palette.BARRICADE_WOOD, 0.14))
			draw_rect(r, Color(Palette.BARRICADE_WOOD_LIGHT, 0.45), false, 1.5)
			var fill_h := r.size.y * prog
			draw_rect(Rect2(r.position.x, r.end.y - fill_h, r.size.x, fill_h), Color(Palette.BARRICADE_WOOD_LIGHT, 0.22))
			continue
		draw_rect(r, Palette.BARRICADE_WOOD)
		var planks := maxi(roundi(r.size.y / 24.0), 2)
		var ph := r.size.y / planks
		for i in planks:
			var py := r.position.y + i * ph
			draw_rect(Rect2(r.position.x + 2.0, py + 2.0, r.size.x - 4.0, ph - 4.0), Palette.BARRICADE_WOOD_LIGHT)
			if i % 2 == 1:
				draw_rect(Rect2(r.position.x, py - 2.0, r.size.x, 4.0), Palette.BARRICADE_IRON)
		draw_rect(r, Palette.BARRICADE_IRON, false, 2.0)
		var ratio := clampf(float(b.hp) / maxf(float(b.max_hp), 1.0), 0.0, 1.0)
		if ratio < 1.0:
			# Çatlak çizgileri ve can çubuğu
			var c := r.get_center()
			draw_line(c + Vector2(-10, -18), c + Vector2(8, 4), Color(0.1, 0.06, 0.04, 0.85), 2.0)
			draw_line(c + Vector2(8, 4), c + Vector2(-6, 22), Color(0.1, 0.06, 0.04, 0.85), 2.0)
			var bar := Rect2(r.position.x, r.position.y - 8.0, r.size.x, 4.0)
			draw_rect(bar, Color(0, 0, 0, 0.6))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Color("#fbbf24"))


func _draw_bases() -> void:
	for team in 2:
		var p := _world.ctf.base_of(team)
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
		if wall.has("hp") and wall.has("max_hp") and int(wall.hp) < int(wall.max_hp):
			var ratio := clampf(float(wall.hp) / maxf(float(wall.max_hp), 1.0), 0.0, 1.0)
			var bar := Rect2(r.position.x, r.position.y - 8.0, r.size.x, 4.0)
			draw_rect(bar, Color(0, 0, 0, 0.55))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Palette.TEAM_ACCENT[team])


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
		var is_gold := flag.team == CtfRules.NEUTRAL_FLAG
		var fill_c := Color("#facc15") if is_gold else Palette.TEAM_ACCENT[flag.team]
		var edge_c := Color("#fef08a") if is_gold else Palette.TEAM_BODY[flag.team]
		draw_line(p, top, Palette.GROUND_LINE, 3.0)
		var cloth := PackedVector2Array([top, top + Vector2(26, 8), top + Vector2(0, 16)])
		draw_colored_polygon(cloth, fill_c)
		draw_polyline(PackedVector2Array([cloth[0], cloth[1], cloth[2], cloth[0]]), edge_c, 2.0)
		if flag.state == FlagState.DROPPED:
			var left := clampf(flag.drop_timer / maxf(Tuning.FLAG_RETURN_TIME, 0.001), 0.0, 1.0)
			var ring_c := p - Vector2(0, 24)
			draw_arc(ring_c, 26.0, 0.0, TAU, 32, Color(0, 0, 0, 0.35), 5.0)
			draw_arc(ring_c, 26.0, -PI * 0.5, -PI * 0.5 + TAU * left, 32, fill_c, 4.0)


func _draw_projectiles() -> void:
	for p in _world.projectiles:
		if p.kind == "hook":
			continue  # kanca ve zinciri efekt katmanında çizilir
		var pos := _interp.pos_of("p%d" % p.id, alpha)
		var team: int = p.team
		if p.kind == "anchor":
			var dir: Vector2 = (p.vel as Vector2).normalized()
			var side := dir.orthogonal()
			draw_circle(pos, p.radius * 0.65, MACE_DARK)
			draw_line(pos - dir * 16.0, pos + dir * 12.0, CHAIN_LINK_LIGHT, 3.5)
			draw_line(pos - side * 14.0, pos + side * 14.0, Palette.TEAM_SCARF[team], 3.5)
			draw_circle(pos, p.radius * 0.35, Palette.TEAM_ACCENT[team])
			continue
		if p.kind == "arrow":
			var dir: Vector2 = (p.vel as Vector2).normalized()
			var side := dir.orthogonal()
			var tail := pos - dir * 24.0
			var tip := pos + dir * 14.0
			draw_line(tail, tip, Palette.LIGHT, 2.6)
			var head := PackedVector2Array([tip + dir * 5.0, tip - dir * 5.0 + side * 5.0, tip - dir * 5.0 - side * 5.0])
			draw_colored_polygon(head, Palette.TEAM_ACCENT[team])
			draw_line(tail + dir * 4.0, tail - dir * 2.0 + side * 5.0, Palette.TEAM_SCARF[team], 2.0)
			draw_line(tail + dir * 4.0, tail - dir * 2.0 - side * 5.0, Palette.TEAM_SCARF[team], 2.0)
			continue
		# taş: küçük, dönen T bloğu (Toprakçı'nın elindeki taşla aynı biçim), takım taş tonunda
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
	_draw_ability_fx()
	_draw_glints()
	_draw_hooks()
	for id in _world.fighters:
		_draw_fighter_overlay(_world.fighters[id])
	_draw_callouts()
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
			var shape := Combat.melee_shape(f, f.attack_kind)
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
		"drop":
			_fx.draw_circle(s.pos, s.size * (0.6 + 0.4 * k), c)


## Kan damlaları: yukarı-yana saçılıp düşer.
func _add_blood(pos: Vector2, count: int, speed: float) -> void:
	for i in count:
		var a := randf_range(-PI * 0.95, -PI * 0.05)
		_sparks.append({"pos": pos, "vel": Vector2.from_angle(a) * randf_range(speed * 0.3, speed),
			"kind": "drop", "len": 0.0, "size": randf_range(2.0, 3.5), "color": BLOOD_COLOR, "t": SPARK_TIME * 1.6})


## Kanayan dövüşçülerin gövdesinden aralıklarla damla düşer.
func _update_bleed_drips(delta: float) -> void:
	for id in _world.fighters:
		var f: Fighter = _world.fighters[id]
		if not f.alive or f.bleed_time <= 0.0:
			_drip_clock.erase(id)
			continue
		_drip_clock[id] = _drip_clock.get(id, 0.0) - delta
		if _drip_clock[id] > 0.0:
			continue
		_drip_clock[id] = BLEED_DRIP_EVERY
		var feet := _interp.pos_of("f%d" % id, alpha)
		var s := f.size()
		var p := feet + Vector2(randf_range(-0.35, 0.35) * s.x, -randf_range(0.35, 0.8) * s.y)
		_sparks.append({"pos": p, "vel": Vector2(randf_range(-30.0, 30.0), randf_range(-40.0, 10.0)),
			"kind": "drop", "len": 0.0, "size": randf_range(1.8, 2.8), "color": BLOOD_COLOR, "t": SPARK_TIME * 1.6})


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
		var is_gold := f.carrying == CtfRules.NEUTRAL_FLAG
		var outer := Color("#b45309") if is_gold else Palette.TEAM_BODY[f.carrying]
		var inner := Color("#facc15") if is_gold else Palette.TEAM_ACCENT[f.carrying]
		_fx.draw_circle(Vector2(feet.x, top - 6.0), 5.0, outer)
		_fx.draw_circle(Vector2(feet.x, top - 6.0), 3.0, inner)
	if f.id == _player_id:
		# Yerel oyuncu işareti: 6 kişilik kaosta kendini tek bakışta bulmak için küçük altın ok.
		var tip := Vector2(feet.x, top - 10.0)
		var tri := PackedVector2Array([tip, tip + Vector2(-6.0, -9.0), tip + Vector2(6.0, -9.0)])
		_fx.draw_colored_polygon(tri, Color("#fde047"))
		_fx.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0.1, 0.08, 0.04, 0.85), 1.5)
	else:
		var me: Fighter = _world.fighters.get(_player_id)
		if f.stealthed and me != null and f.team != me.team and f.center().distance_to(me.center()) > Tuning.BRUSH_REVEAL_DIST:
			return
		var top_left := Vector2(feet.x - BAR_WIDTH * 0.5, top - 16.0)
		_fx.draw_rect(Rect2(top_left, Vector2(BAR_WIDTH, 4.0)), Color(0, 0, 0, 0.6))
		_fx.draw_rect(Rect2(top_left, Vector2(BAR_WIDTH * float(f.hp) / float(f.def.hp), 4.0)), Color("#4ade80"))


## Yeni özgün yeteneklerin görsel efektleri: Zincir Girdabı, Mıhlı Çapa, Taş Çemberi, Yer Yarığı, Yankı Kesisi, Halkalar.
func _draw_ability_fx() -> void:
	for id in _world.fighters:
		var f: Fighter = _world.fighters[id]
		if not f.alive:
			continue
		var feet := _interp.pos_of("f%d" % id, alpha)
		var c := feet - Vector2(0, f.size().y * 0.5)
		var col := Palette.TEAM_SCARF[clampi(f.team, 0, Palette.TEAM_SCARF.size() - 1)]
		# Kaos Rünü güçlendirme aurası
		if f.buff_timer > 0.0:
			var pulse := 0.5 + 0.5 * sin(_time * 12.0)
			_fx.draw_arc(c, f.size().y * 0.58 + pulse * 5.0, 0.0, TAU, 28, Color("#fbbf24", 0.75), 3.0)
			_fx.draw_circle(c, f.size().y * 0.52, Color("#fbbf24", 0.14))
		# Zincir Girdabı: 360° hızla dönen çift zincir + topuz halkası!
		if f.whirl_timer > 0.0:
			var rad: float = float(f.def.get("whirl_radius", 168.0))
			var spin := _time * 18.0
			var fill := col
			fill.a = 0.12
			_fx.draw_circle(c, rad, fill)
			_fx.draw_arc(c, rad, 0.0, TAU, 36, Color(col, 0.55), 3.0)
			for k in 2:
				var a := spin + float(k) * PI
				var tip := c + Vector2.from_angle(a) * rad
				_fx.draw_line(c, tip, CHAIN_LINK_DARK, 4.0)
				_fx.draw_line(c, tip, CHAIN_LINK_LIGHT, 2.0)
				_fx.draw_circle(tip, MACE_RADIUS * 1.15, MACE_DARK)
				_fx.draw_circle(tip - Vector2(2, 2), MACE_RADIUS * 0.55, MACE_LIGHT)
				_fx.draw_arc(c, rad, a - 0.85, a, 12, Color(Palette.LIGHT, 0.7), 3.5)
		# Mıhlı Çapa bağı: bağlı dövüşçü etrafında halka + zincir çizgisi!
		if f.tether_timer > 0.0:
			var tp: Vector2 = f.tether_pos
			var tr: float = f.tether_radius
			_fx.draw_arc(tp, tr, 0.0, TAU, 32, Color("#fbbf24", 0.45), 2.0)
			_fx.draw_line(tp, c, CHAIN_LINK_DARK, 4.5)
			_fx.draw_line(tp, c, Color("#fbbf24", 0.9), 2.0)
			_fx.draw_circle(tp, 8.0, MACE_DARK)
			_fx.draw_circle(tp, 4.0, Color("#fbbf24"))
		# Toprakçı Dönen Taş Çemberi: 3 yörünge T-taşı!
		if f.orbit_timer > 0.0:
			var count := int(f.def.get("orbit_count", 3))
			var rad := float(f.def.get("orbit_radius", 98.0))
			_fx.draw_arc(c, rad, 0.0, TAU, 28, Color(Palette.stone_light(f.team), 0.35), 2.0)
			for i in count:
				var a := f.orbit_angle + TAU * float(i) / float(count)
				var sp := c + Vector2.from_angle(a) * rad
				var poly := _t_poly(sp, 24.0, 24.0, a * 2.0)
				_fx.draw_colored_polygon(poly, Palette.stone_light(f.team))
				_fx.draw_polyline(poly + PackedVector2Array([poly[0]]), Palette.TEAM_BODY[f.team], 2.0)
		# Hilal Süpürmesi: geniş 300° takım rengi hilal yayı!
		if f.attack_kind == &"crescent" and f.attack_phase == Combat.PHASE_ACTIVE:
			var rad: float = float(f.def.get("crescent_radius", 172.0))
			var half := deg_to_rad(float(f.def.get("crescent_arc_deg", 300.0))) * 0.5
			var base := f.attack_aim.angle()
			var u := _phase_u(f)
			var cur := lerpf(base - half, base + half, u)
			_fx.draw_arc(c, rad * 0.92, base - half, cur, 28, Color(col, 0.55), 14.0)
			_fx.draw_arc(c, rad, base - half, cur, 28, Color(Palette.FLASH, 0.9), 4.0)

	# Alan tehlikeleri: Yer Yarığı taş dişleri ve Yankı Kesisi çizgileri
	for h in _world.hazards:
		var team: int = clampi(int(h.team), 0, 1)
		if h.kind == "fissure":
			var p: Vector2 = h.pos
			var dir_x: float = float(h.dir)
			var ht: float = float(h.height)
			var spike := PackedVector2Array([
				p + Vector2(-22.0, 0.0),
				p + Vector2(dir_x * 6.0, -ht),
				p + Vector2(22.0, 0.0),
			])
			_fx.draw_colored_polygon(spike, Palette.stone(team))
			_fx.draw_polyline(PackedVector2Array([spike[0], spike[1], spike[2], spike[0]]), Palette.TEAM_ACCENT[team], 2.5)
			var trail := PackedVector2Array([
				p + Vector2(-dir_x * 36.0, 0.0),
				p + Vector2(-dir_x * 16.0, -ht * 0.55),
				p + Vector2(0.0, 0.0),
			])
			_fx.draw_colored_polygon(trail, Palette.stone_light(team))
		elif h.kind == "echo_line":
			var a: Vector2 = h.a
			var b: Vector2 = h.b
			var prog := 1.0 - clampf(float(h.timer) / maxf(float(h.max_timer), 0.001), 0.0, 1.0)
			var col := Palette.TEAM_SCARF[team]
			_fx.draw_line(a, b, Color(col, 0.35 + 0.55 * prog), 4.0 + 6.0 * prog)
			_fx.draw_line(a, b, Color(Palette.FLASH, 0.65 + 0.35 * prog), 1.5 + 2.5 * prog)
		elif h.kind == "flame_trail":
			var a: Vector2 = h.a
			var b: Vector2 = h.b
			var k := clampf(float(h.timer) / maxf(float(h.max_timer), 0.001), 0.0, 1.0)
			_fx.draw_line(a, b, Color("#f97316", 0.75 * k), 14.0 * k)
			_fx.draw_line(a, b, Color("#fef08a", 0.9 * k), 5.0 * k)
		elif h.kind == "caltrop":
			var p: Vector2 = h.pos
			var rad: float = float(h.radius)
			var col := Palette.TEAM_ACCENT[team]
			_fx.draw_line(p - Vector2(rad, 1.0), p + Vector2(rad, 1.0), Color(col, 0.45), 3.0)
			for off in [-rad * 0.6, -rad * 0.2, rad * 0.2, rad * 0.6]:
				var sp := PackedVector2Array([p + Vector2(off - 7.0, 0.0), p + Vector2(off, -14.0), p + Vector2(off + 7.0, 0.0)])
				_fx.draw_colored_polygon(sp, MACE_DARK)
				_fx.draw_polyline(PackedVector2Array([sp[0], sp[1], sp[2], sp[0]]), col, 1.6)

	# Genişleyen etki halkaları (Clash, Perfect Dodge, Patlama, Deflect)
	for rg in _rings:
		var k := 1.0 - clampf(float(rg.t) / maxf(float(rg.life), 0.001), 0.0, 1.0)
		var r := lerpf(float(rg.r0), float(rg.r1), k)
		var col: Color = rg.color
		col.a = (1.0 - k) * 0.9
		_fx.draw_arc(rg.pos, r, 0.0, TAU, 32, col, lerpf(5.0, 1.5, k))

	# Yankı patlaması ışınları
	for bm in _beams:
		var k := clampf(float(bm.t) / maxf(float(bm.life), 0.001), 0.0, 1.0)
		var col: Color = bm.color
		col.a = k * 0.85
		_fx.draw_line(bm.a, bm.b, col, 26.0 * k)
		_fx.draw_line(bm.a, bm.b, Color(1, 1, 1, k), 8.0 * k)


func _draw_callouts() -> void:
	var font := ThemeDB.fallback_font
	for co in _callouts:
		var k := clampf(float(co.t) / maxf(float(co.life), 0.001), 0.0, 1.0)
		var col: Color = co.color
		col.a = minf(k * 1.6, 1.0)
		var p: Vector2 = co.pos
		_fx.draw_string(font, p + Vector2(-80, 1), co.text, HORIZONTAL_ALIGNMENT_CENTER, 160.0, 16, Color(0, 0, 0, col.a * 0.75))
		_fx.draw_string(font, p + Vector2(-80, 0), co.text, HORIZONTAL_ALIGNMENT_CENTER, 160.0, 16, col)


## Evre ilerlemesi (0..1), AnimSelect ile aynı (ara değerlemeli).
func _phase_u(f: Fighter) -> float:
	var dur := Combat.phase_duration(f, f.attack_kind, f.attack_phase)
	return 1.0 if dur <= 0.0 else clampf((f.attack_t + alpha * AnimSelect.TICK_DT) / dur, 0.0, 1.0)


## Savurma topuzunun duruşu (yalnızca görüntü): {"a": gövde merkezinden yerel açı (0 = ileri, + = aşağı), "r": uzaklık, "wave": 0..1}.
## Kombo vuruşuna göre (sim'deki yay ve menzil o vuruşunki):
##   1: hazırlıkta aşağı-geriden başın üstünden dönerek yayın üst ucuna gelir, yayı üstten alta süpürür;
##   2: hazırlıkta alttan sarkaç gibi öne gelir, yayı alttan üste süpürür (ters savurma);
##   3: hazırlıkta başın üstünde iki tur döner (bitirici uyarısı), geniş yayı üstten alta süpürür.
## Toparlanmada çarpıp aşağı sarkar.
func _swing_pose(f: Fighter, u: float) -> Dictionary:
	var shape := Combat.melee_shape(f, &"swing")
	var reach := shape.x
	var half := deg_to_rad(shape.y) * 0.5
	var phi := atan2(f.attack_aim.y, maxf(absf(f.attack_aim.x), 0.0001))
	var rising := f.attack_step == 1
	var start := phi + half if rising else phi - half  ## vuruş yayının başı
	var end := phi - half if rising else phi + half
	match f.attack_phase:
		Combat.PHASE_WINDUP:
			var hang := deg_to_rad(SWING_HANG_DEG)
			var e := pow(u, 1.6)
			var spins := 0.0 if rising else (2.0 if f.attack_step >= 2 else 1.0)  ## başın üstünden dönüş sayısı
			return {"a": lerpf(hang, start + TAU * spins, e) + (TAU if rising else 0.0),
				"r": lerpf(SWING_HANG_REACH, 1.0, e * e) * reach, "wave": 0.0, "spin": -1.0 if rising else 1.0}
		Combat.PHASE_ACTIVE:
			return {"a": lerpf(start, end, u) + TAU, "r": reach, "wave": 0.0, "spin": -1.0 if rising else 1.0}
		_:
			var e := 1.0 - pow(1.0 - u, 2.0)
			return {"a": lerpf(end, deg_to_rad(SWING_REST_DEG), e) + TAU, "r": lerpf(1.0, 0.3, e) * reach, "wave": 1.0 - u,
				"spin": 1.0}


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
		_draw_rope(_fx.to_local(rv.hand_point()), _fx.to_local(mace), a, sx, Combat.melee_shape(f, &"swing").x, pose.wave, pose.spin)


## El → topuz: gevşeklikle sarkan, süpürme yönünün tersine geride kalan, toparlanmada dalgalanan halkalı zincir + topuz.
## spin: topuzun açı artış yönü (+1 üstten alta, -1 ters savurma).
func _draw_rope(hand: Vector2, mace: Vector2, a: float, sx: float, length: float, wave: float, spin := 1.0) -> void:
	var d := hand.distance_to(mace)
	var axis := (mace - hand) / maxf(d, 0.001)
	var perp := Vector2(-axis.y, axis.x)
	var tangent := Vector2(-sx * sin(a), cos(a)) * spin  # topuzun dönme yönü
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
