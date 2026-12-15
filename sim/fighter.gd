class_name Fighter
extends RefCounted
## Bir dövüşçünün durumu ve hareketi. pos kutunun alt-ortası.

const DEADZONE := 0.2

var id: int
var team: int
var char_id: StringName
var def: Dictionary

## Seçili özel yetenekler: Yuva 1 (Sağ Tık), Yuva 2 (Q / E).
var special1_id: StringName = &""
var special2_id: StringName = &""

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var facing := 1
var hp := 0
var alive := false
var respawn_timer := 0.0
var on_floor := false
var jumps_left := Tuning.MAX_JUMPS
var jump_buffer := 0.0  ## serbest harekete dönünce uygulanacak bekleyen zıplama
var drop_timer := 0.0  ## > 0 iken tek yönlü platformların içinden geçilir
var coyote := 0.0  ## > 0 iken kenardan yürüyerek düşmüş dövüşçü hâlâ yer zıplaması yapabilir

var dash_charges := Tuning.DASH_CHARGES  ## kalan dash hakkı
var dash_ready: bool:  ## en az bir dash hakkı var
	get:
		return dash_charges > 0
var dash_cd := 0.0  ## sıradaki hakkın dolmasına kalan süre (haklar doluysa 0)
var dash_timer := 0.0
var dash_dir := Vector2.RIGHT
var since_dash := 999.0
var dash_used_in_air := false
var just_dashed := false  ## bu adımda dash başladı (olay üretmek için)
var just_slingshot := false  ## bu adımda duvar kancasından sapan zıplaması yapıldı
var dash_strike_ready := 0.0  ## dash bitiminde Dash-Strike penceresi (sn)
var perfect_dodge_lock := 0.0  ## aynı dash içinde birden çok mükemmel kaçış tetiklenmesin
var hit_refill_lock := 0.0  ## Kılıççı: > 0 iken isabetle dash yenilemesi yok (son yenilemeden beri bir dash beklemesi geçmedi)
var invuln := 0.0
var swap_window := 0.0  ## doğuş sonrası serbest karakter değiştirme penceresi (sn)
var pending_char_id: StringName = &""  ## sonraki doğuşta uygulanacak bekleyen karakter
var pending_slot1: StringName = &""
var pending_slot2: StringName = &""

var carrying := -1  ## taşınan bayrağın takımı, yoksa -1 (2: Altın Sancak)
var stealthed := false  ## pusu çalısında (*) gizli mi
var portal_cd := 0.0  ## geçit (portal) tekrar kullanım beklemesi
var buff_timer := 0.0  ## Kaos Rünü (!) kalan süre (+%25 hız & hasar)
var fermans: Array[StringName] = []  ## bu maçta seçilmiş Ferman Kartları
var slow_mult := Tuning.HIT_SLOW_MULT  ## aktif yavaşlatma çarpanı (Ayaz Darbesi daha güçlü)
var dash_start_pos := Vector2.ZERO
var just_flame_dash := false  ## Alev İzi fermanı: dash bittiğinde alev hattı bırakır

var attack_cd := 0.0
var special_cd := 0.0   ## Yuva 1 bekleme süresi
var special2_cd := 0.0  ## Yuva 2 bekleme süresi
var combo_step := 0
var combo_timer := 0.0
var attack_kind: StringName = &""  ## &"" yok; combo lunge crescent echo swing hook whirl anchor rock wall fissure orbit
var attack_phase := 0  ## Combat.PHASE_*
var attack_t := 0.0  ## bu evrede geçen süre
var attack_aim := Vector2.RIGHT
var attack_step := 0  ## kombo vuruş indeksi
var attack_is_dash_strike := false  ## bu saldırı Dash-Strike ile başladı (+menzil, +hasar)
var attack_hit_ids: Array[int] = []
var clash_ids: Array[int] = []  ## bu vuruşta çarpışılan rakipler
var attack_buffer := 0.0  ## sıradaki saldırı tamponu (kalan süre)
var buffer_slot := 0  ## 0: temel saldırı, 1: Özel 1, 2: Özel 2
var buffer_special: bool:  ## geriye dönük uyumluluk: tampondaki basış özel yetenek mi
	get:
		return buffer_slot > 0
	set(v):
		buffer_slot = 1 if v else 0
var root_left := 0.0  ## vuruş evresinde kalan öne kayma (px; Combat)
var root_speed := 0.0  ## vuruş evresi kayma hızı (px/sn); evre süresi 0 ise 0

var pull_vel := Vector2.ZERO
var pull_timer := 0.0
var pull_kind: StringName = &""  ## &"", &"hook_enemy", &"hook_wall", &"knockback"
var pull_source_id := -1
var slow_timer := 0.0  ## isabet sonrası koşu yavaşlaması kalan süre

var lunge_timer := 0.0
var lunge_vel := Vector2.ZERO
var lunging := false  ## atılma vuruşu sürüyor (Combat temizler)
var lunge_hit := false  ## bu atılmada en az bir isabet oldu
var lunge_hit_ids: Array[int] = []  ## bu atılmanın içinden geçip vurduğu rakipler

# Yeni özgün yetenek durumları
var whirl_timer := 0.0  ## Zincir Girdabı kalan süre (bu sırada serbest hareket!)
var whirl_tick := 0.0
var whirl_aim := Vector2.RIGHT

var tether_timer := 0.0  ## Mıhlı Çapa: > 0 iken tether_pos etrafındaki yarıçaptan çıkamaz
var tether_pos := Vector2.ZERO
var tether_radius := 0.0
var tether_owner := -1

var orbit_timer := 0.0  ## Toprakçı Dönen Taş Çemberi
var orbit_angle := 0.0
var orbit_hits := {}  ## rakip id -> son vuruşa kalan bekleme

var slamming := false  ## Toprakçı Yer Yarığı: havadan zemine çakılma
var slam_aim := Vector2.RIGHT
var just_slammed := false  ## bu adımda yere çakıldı

var echo_timer := 0.0  ## Kılıççı Yankı Kesisi ileri kayma
var echo_vel := Vector2.ZERO
var echo_start := Vector2.ZERO
var echo_active := false
var echo_hit_ids: Array[int] = []

var hitstop := 0.0  ## > 0 iken dövüşçü donar (isabet donması); dash basışı donmayı keser
var bleed_time := 0.0  ## kanamanın kalan süresi
var bleed_tick := 0.0  ## sıradaki kanama hasarına kalan süre
var bleed_interval := 1.0  ## kanama hasarları arası süre
var bleed_per_tick := 0.0  ## her kanama adımının hasarı (kesirli; artık bleed_carry'de birikir)
var bleed_carry := 0.0
var bleed_source := -1  ## kanamayı yapan dövüşçü (öldürme ona yazılır)


func _init(p_id: int, p_team: int, p_char_id: StringName, p_loadout: Array = []) -> void:
	id = p_id
	team = p_team
	char_id = p_char_id
	def = CharacterDefs.get_def(p_char_id)
	hp = def.hp
	var defaults := CharacterDefs.default_loadout(p_char_id)
	var s1: StringName = p_loadout[0] if p_loadout.size() >= 1 else defaults[0]
	var s2: StringName = p_loadout[1] if p_loadout.size() >= 2 else defaults[1]
	set_loadout(s1, s2)


func set_loadout(slot1: StringName, slot2: StringName) -> void:
	var pool := CharacterDefs.ability_pool(char_id)
	var defaults := CharacterDefs.default_loadout(char_id)
	special1_id = slot1 if pool.has(slot1) else defaults[0]
	special2_id = slot2 if pool.has(slot2) and slot2 != special1_id else (defaults[1] if defaults[1] != special1_id else defaults[0])


func apply_character_swap(new_char: StringName, s1: StringName, s2: StringName) -> void:
	if not CharacterDefs.IDS.has(new_char):
		return
	char_id = new_char
	def = CharacterDefs.get_def(new_char)
	set_loadout(s1, s2)
	if alive:
		hp = max_hp()
	attack_cd = 0.0
	special_cd = 0.0
	special2_cd = 0.0
	combo_step = 0
	combo_timer = 0.0
	lunge_timer = 0.0
	lunging = false
	lunge_hit = false
	lunge_hit_ids.clear()
	clear_active_abilities()
	cancel_attack()


func spawn_at(p: Vector2, p_facing := 0) -> void:
	if pending_char_id != &"":
		apply_character_swap(pending_char_id, pending_slot1, pending_slot2)
		pending_char_id = &""
		pending_slot1 = &""
		pending_slot2 = &""
	pos = p
	vel = Vector2.ZERO
	facing = p_facing if p_facing != 0 else (1 if team == 0 else -1)
	hp = max_hp()
	alive = true
	respawn_timer = 0.0
	invuln = Tuning.SPAWN_INVULN
	swap_window = Tuning.SPAWN_SWAP_WINDOW
	jumps_left = Tuning.MAX_JUMPS
	jump_buffer = 0.0
	drop_timer = 0.0
	coyote = 0.0
	hit_refill_lock = 0.0
	dash_charges = max_dash_charges()
	dash_cd = 0.0
	dash_timer = 0.0
	dash_used_in_air = false
	dash_strike_ready = 0.0
	perfect_dodge_lock = 0.0
	just_slingshot = false
	just_flame_dash = false
	pull_timer = 0.0
	pull_kind = &""
	pull_source_id = -1
	hitstop = 0.0
	clear_bleed()
	slow_timer = 0.0
	slow_mult = Tuning.HIT_SLOW_MULT
	carrying = -1
	stealthed = false
	portal_cd = 0.0
	buff_timer = 0.0
	combo_step = 0
	combo_timer = 0.0
	lunge_timer = 0.0
	lunging = false
	special_cd = 0.0
	special2_cd = 0.0
	clear_active_abilities()
	cancel_attack()


func clear_active_abilities() -> void:
	whirl_timer = 0.0
	whirl_tick = 0.0
	tether_timer = 0.0
	tether_owner = -1
	orbit_timer = 0.0
	orbit_hits.clear()
	slamming = false
	just_slammed = false
	echo_timer = 0.0
	echo_active = false
	echo_hit_ids.clear()


## Saldırı evresini ve vuruş listesini sıfırlar; bekleme süresi geri verilmez.
func cancel_attack() -> void:
	attack_kind = &""
	attack_phase = Combat.PHASE_NONE
	attack_t = 0.0
	attack_step = 0
	attack_is_dash_strike = false
	attack_hit_ids.clear()
	clash_ids.clear()
	attack_buffer = 0.0
	buffer_slot = 0
	root_left = 0.0
	root_speed = 0.0


func clear_bleed() -> void:
	bleed_time = 0.0
	bleed_tick = 0.0
	bleed_per_tick = 0.0
	bleed_carry = 0.0
	bleed_source = -1


func has_ferman(id: StringName) -> bool:
	return fermans.has(id)


func add_ferman(id: StringName) -> bool:
	if fermans.has(id) or not FermanDefs.IDS.has(id):
		return false
	fermans.append(id)
	if id == &"iron_body" and alive:
		hp = mini(hp + 30, max_hp())
	elif id == &"double_dash":
		dash_charges = mini(dash_charges + 1, max_dash_charges())
	return true


func max_hp() -> int:
	return int(def.hp) + (30 if has_ferman(&"iron_body") else 0)


func max_dash_charges() -> int:
	return Tuning.DASH_CHARGES + (1 if has_ferman(&"double_dash") else 0)


func cd_mult() -> float:
	return 0.7 if has_ferman(&"quick_cd") else 1.0


## Tüm dash haklarını doldurur.
func refill_dash() -> void:
	dash_charges = max_dash_charges()
	dash_cd = 0.0
	dash_used_in_air = false


## Kılıççı isabet yenilemesi: dash bekleme döngüsü başına en fazla bir kez. Kullanıldıysa false döner.
func try_hit_refill() -> bool:
	if hit_refill_lock > 0.0:
		return false
	hit_refill_lock = Tuning.DASH_COOLDOWN
	refill_dash()
	return true


## Mükemmel kaçış: dash i-frame sırasında darbe savuşturulunca bekleme süresinin bir kısmı iade edilir.
func on_perfect_dodge() -> void:
	perfect_dodge_lock = Tuning.DASH_TIME + 0.05
	var refund := _dash_recharge_time() * Tuning.PERFECT_DODGE_CD_REFUND
	if dash_charges < max_dash_charges():
		dash_cd -= refund
		if dash_cd <= 0.0:
			dash_charges += 1
			dash_cd = 0.0 if dash_charges >= max_dash_charges() else _dash_recharge_time() + dash_cd
			if dash_charges >= max_dash_charges():
				dash_used_in_air = false


func _dash_recharge_time() -> float:
	return Tuning.DASH_COOLDOWN * (Tuning.CARRIER_DASH_CD_MULT if carrying >= 0 else 1.0)


## Karaktere özgü gövde boyutu (alt-orta noktalı kutu).
func size() -> Vector2:
	return def.body_size


func rect() -> Rect2:
	var s := size()
	return Rect2(pos.x - s.x * 0.5, pos.y - s.y, s.x, s.y)


func center() -> Vector2:
	return pos - Vector2(0, size().y * 0.5)


func can_be_hit() -> bool:
	return alive and invuln <= 0.0


func run_speed() -> float:
	var s: float = def.run_speed * Tuning.RUN_SPEED_MULT
	if carrying >= 0:
		s *= Tuning.CARRIER_SPEED_MULT
	if slow_timer > 0.0:
		s *= slow_mult
	if whirl_timer > 0.0:
		s *= float(def.get("whirl_move_mult", 0.88))
	if buff_timer > 0.0:
		s *= Tuning.BUFF_SPEED_MULT
	if has_ferman(&"berserk") and hp <= int(float(max_hp()) * 0.4):
		s *= 1.35
	return s


func step_movement(input: InputFrame, map: MapData, blockers: Array[Rect2], dt: float) -> void:
	just_dashed = false
	just_slingshot = false
	just_slammed = false
	just_flame_dash = false
	if not alive:
		return
	if hitstop > 0.0:
		# İsabet donması: her şey durur; zıplama tampona gider, dash basışı donmayı kırar.
		if input.dash and dash_ready and dash_timer <= 0.0 and pull_timer <= 0.0 and lunge_timer <= 0.0 and echo_timer <= 0.0:
			hitstop = 0.0
		else:
			hitstop = maxf(hitstop - dt, 0.0)
			if input.jump:
				jump_buffer = Tuning.JUMP_BUFFER_TIME
			return
	invuln = maxf(invuln - dt, 0.0)
	slow_timer = maxf(slow_timer - dt, 0.0)
	portal_cd = maxf(portal_cd - dt, 0.0)
	buff_timer = maxf(buff_timer - dt, 0.0)
	since_dash += dt
	dash_strike_ready = maxf(dash_strike_ready - dt, 0.0)
	perfect_dodge_lock = maxf(perfect_dodge_lock - dt, 0.0)
	if tether_timer > 0.0:
		tether_timer = maxf(tether_timer - dt, 0.0)
		if tether_timer <= 0.0:
			tether_owner = -1
	if dash_timer <= 0.0:  # dash boyunca basılan zıplama dash bitene dek saklanır
		jump_buffer = maxf(jump_buffer - dt, 0.0)
	drop_timer = maxf(drop_timer - dt, 0.0)
	hit_refill_lock = maxf(hit_refill_lock - dt, 0.0)
	if coyote > 0.0:
		coyote -= dt
		if coyote <= 0.0 and not on_floor and jumps_left == Tuning.MAX_JUMPS:
			jumps_left = Tuning.MAX_JUMPS - 1
	if dash_charges < max_dash_charges():
		dash_cd -= dt
		if dash_cd <= 0.0:
			dash_charges += 1
			dash_cd = dash_cd + _dash_recharge_time() if dash_charges < max_dash_charges() else 0.0
			if dash_charges >= max_dash_charges():
				dash_used_in_air = false
	# Havada dash kullanıldıysa yere inince tüm haklar dolar. Bayrak taşıyıcıda yok.
	if carrying < 0 and dash_used_in_air and on_floor and since_dash >= Tuning.DASH_LAND_REFILL_MIN:
		refill_dash()

	var attacking := attack_phase != Combat.PHASE_NONE
	if attacking:
		pass
	elif input.move.x > DEADZONE:
		facing = 1
	elif input.move.x < -DEADZONE:
		facing = -1

	var pulled := pull_timer > 0.0
	var pull_ended := false
	# Duvar kancası sapanı: duvara çekilirken zıplayınca momentumla fırlatır!
	if pulled and pull_kind == &"hook_wall" and input.jump:
		pull_timer = 0.0
		pull_kind = &""
		pulled = false
		vel = Vector2(clampf(pull_vel.x * Tuning.HOOK_SLINGSHOT_X_BOOST, -Tuning.DASH_SPEED, Tuning.DASH_SPEED), -Tuning.HOOK_SLINGSHOT_Y)
		jumps_left = maxi(jumps_left, 1)
		coyote = 0.0
		jump_buffer = 0.0
		just_slingshot = true
	elif pulled:
		pull_timer -= dt
		pull_ended = pull_timer <= 0.0
		if pull_ended:
			pull_kind = &""
			pull_source_id = -1
		vel = pull_vel
		dash_timer = 0.0
		lunge_timer = 0.0
		echo_timer = 0.0
		if input.jump:
			jump_buffer = Tuning.JUMP_BUFFER_TIME
	elif slamming:
		vel = Vector2(0.0, float(def.get("fissure_slam_speed", 1350.0)))
		dash_timer = 0.0
	elif lunge_timer > 0.0:
		dash_timer = 0.0
		if input.jump:
			jump_buffer = Tuning.JUMP_BUFFER_TIME
	elif echo_timer > 0.0:
		dash_timer = 0.0
		if input.jump:
			jump_buffer = Tuning.JUMP_BUFFER_TIME
	elif input.dash and dash_ready and dash_timer <= 0.0 and not _finisher_locked():
		_start_dash(input.move)

	if pulled or slamming or just_slingshot:
		if just_slingshot:
			vel.y = minf(vel.y + Tuning.GRAVITY * dt, Tuning.MAX_FALL)
	elif lunge_timer > 0.0:
		vel = lunge_vel
		lunge_timer -= dt
		if lunge_timer <= 0.0:
			vel *= Tuning.DASH_END_SPEED_MULT
	elif echo_timer > 0.0:
		vel = echo_vel
		echo_timer -= dt
		if echo_timer <= 0.0:
			vel *= Tuning.DASH_END_SPEED_MULT
	elif dash_timer > 0.0:
		if input.jump:
			jump_buffer = Tuning.JUMP_BUFFER_TIME
		vel = dash_dir * Tuning.DASH_SPEED
		dash_timer -= dt
		if dash_timer <= 0.0:
			vel *= Tuning.DASH_END_SPEED_MULT
			dash_strike_ready = Tuning.DASH_STRIKE_WINDOW
			if has_ferman(&"flame_dash"):
				just_flame_dash = true
	else:
		var accel := Tuning.GROUND_ACCEL if on_floor else Tuning.AIR_ACCEL
		var jump_in := input.jump
		if attacking:
			if on_floor:
				vel.x = move_toward(vel.x, 0.0, Tuning.GROUND_ACCEL * dt)
			if input.jump:
				jump_buffer = Tuning.JUMP_BUFFER_TIME
			jump_in = false
		else:
			var target := clampf(input.move.x, -1.0, 1.0) * run_speed()
			if absf(input.move.x) <= DEADZONE:
				target = 0.0
			vel.x = move_toward(vel.x, target, accel * dt)
		var dropping := jump_in and input.move.y > 0.5 and on_floor and map.one_way_floor_under(pos, size())
		if dropping:
			drop_timer = Tuning.DROP_THROUGH_TIME
			jump_buffer = 0.0
		if not dropping and not attacking and (input.jump or jump_buffer > 0.0) and jumps_left > 0:
			vel.y = -Tuning.JUMP_VELOCITY
			jumps_left -= 1
			jump_buffer = 0.0
			coyote = 0.0
		if map.rect_in_wind(rect()):
			vel.y = move_toward(vel.y, -Tuning.WIND_UP_SPEED, Tuning.WIND_ACCEL * dt)
			jumps_left = maxi(jumps_left, 1)
		else:
			vel.y = minf(vel.y + Tuning.GRAVITY * dt, Tuning.MAX_FALL)

	var r := GridPhysics.move_box(map, pos, size(), vel, dt, blockers, drop_timer <= 0.0)
	pos = r.pos
	vel = r.vel

	# Mıhlı Çapa sınırı: bağlı dövüşçü çapa yarıçapından dışarı çıkarsa geri çekilir (dash dahil!).
	if tether_timer > 0.0 and tether_radius > 0.0:
		var offset := center() - tether_pos
		var dist := offset.length()
		if dist > tether_radius:
			var inward := -offset.normalized()
			var excess := dist - tether_radius
			var corr := GridPhysics.move_box(map, pos, size(), inward * excess, 1.0, blockers, true)
			pos = corr.pos
			dash_timer = 0.0
			if vel.dot(-inward) > 0.0:
				vel -= (-inward) * vel.dot(-inward)

	if pull_ended:
		vel *= Tuning.DASH_END_SPEED_MULT
	var was_on_floor := on_floor
	on_floor = r.on_floor
	if slamming and on_floor:
		slamming = false
		just_slammed = true
	if on_floor:
		jumps_left = Tuning.MAX_JUMPS
		coyote = 0.0
	elif was_on_floor and jumps_left == Tuning.MAX_JUMPS:
		if drop_timer > 0.0 or vel.y < 0.0:
			jumps_left = Tuning.MAX_JUMPS - 1
		else:
			coyote = Tuning.COYOTE_TIME
	if r.on_pad:
		vel.y = -Tuning.PAD_VELOCITY
		jumps_left = Tuning.MAX_JUMPS
		coyote = 0.0
		on_floor = false


## Kılıççı bitirici vuruşunun toparlanması (ayara bağlı): dash ile kesilemez.
func _finisher_locked() -> bool:
	return Tuning.BLADE_FINISHER_DASH_LOCK and attack_kind == &"combo" and attack_phase == Combat.PHASE_RECOVERY \
		and attack_step >= def.combo_damage.size() - 1


func _start_dash(move: Vector2) -> void:
	if attack_phase == Combat.PHASE_WINDUP or attack_phase == Combat.PHASE_RECOVERY:
		cancel_attack()  # vuruş anı iptal edilmez
	if whirl_timer > 0.0:
		whirl_timer = 0.0  # dash girdabı güvenli biçimde sonlandırır
	if move.length() < DEADZONE:
		dash_dir = Vector2(facing, 0)
	else:
		var a := snappedf(move.angle(), PI / 4.0)
		dash_dir = Vector2.from_angle(a)
	dash_timer = Tuning.DASH_TIME
	dash_start_pos = center()
	dash_strike_ready = 0.0
	if dash_charges >= max_dash_charges():
		dash_cd = _dash_recharge_time()
	dash_charges -= 1
	since_dash = 0.0
	dash_used_in_air = dash_used_in_air or not on_floor
	invuln = maxf(invuln, Tuning.DASH_IFRAMES)
	just_dashed = true
