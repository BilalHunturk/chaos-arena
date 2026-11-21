class_name Fighter
extends RefCounted
## Bir dövüşçünün durumu ve hareketi. pos kutunun alt-ortası.

const DEADZONE := 0.2

var id: int
var team: int
var char_id: StringName
var def: Dictionary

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

var dash_ready := true
var dash_cd := 0.0
var dash_timer := 0.0
var dash_dir := Vector2.RIGHT
var since_dash := 999.0
var dash_used_in_air := false
var just_dashed := false  ## bu adımda dash başladı (olay üretmek için)
var invuln := 0.0

var carrying := -1  ## taşınan bayrağın takımı, yoksa -1

var attack_cd := 0.0
var special_cd := 0.0
var combo_step := 0
var combo_timer := 0.0
var attack_kind: StringName = &""  ## &"" yok; combo lunge swing hook rock wall
var attack_phase := 0  ## Combat.PHASE_*
var attack_t := 0.0  ## bu evrede geçen süre
var attack_aim := Vector2.RIGHT
var attack_step := 0  ## kombo vuruş indeksi
var attack_hit_ids: Array[int] = []
var attack_buffer := 0.0  ## sıradaki saldırı tamponu (kalan süre)
var buffer_special := false  ## tampondaki basış özel yetenek mi
var root_left := 0.0  ## vuruş evresinde kalan öne kayma (px; Combat)
var root_speed := 0.0  ## vuruş evresi kayma hızı (px/sn); evre süresi 0 ise 0

var pull_vel := Vector2.ZERO
var pull_timer := 0.0
var slow_timer := 0.0  ## isabet sonrası koşu yavaşlaması kalan süre

var lunge_timer := 0.0
var lunge_vel := Vector2.ZERO
var lunging := false  ## atılma vuruşu sürüyor (Combat temizler)
var lunge_hit := false


func _init(p_id: int, p_team: int, p_char_id: StringName) -> void:
	id = p_id
	team = p_team
	char_id = p_char_id
	def = CharacterDefs.get_def(p_char_id)
	hp = def.hp


func spawn_at(p: Vector2) -> void:
	pos = p
	vel = Vector2.ZERO
	facing = 1 if team == 0 else -1
	hp = def.hp
	alive = true
	respawn_timer = 0.0
	invuln = Tuning.SPAWN_INVULN
	jumps_left = Tuning.MAX_JUMPS
	jump_buffer = 0.0
	drop_timer = 0.0
	dash_ready = true
	dash_cd = 0.0
	dash_timer = 0.0
	dash_used_in_air = false
	pull_timer = 0.0
	slow_timer = 0.0
	carrying = -1
	combo_step = 0
	combo_timer = 0.0
	lunge_timer = 0.0
	lunging = false
	cancel_attack()


## Saldırı evresini ve vuruş listesini sıfırlar; bekleme süresi geri verilmez.
func cancel_attack() -> void:
	attack_kind = &""
	attack_phase = Combat.PHASE_NONE
	attack_t = 0.0
	attack_step = 0
	attack_hit_ids.clear()
	attack_buffer = 0.0
	root_left = 0.0
	root_speed = 0.0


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
	var s: float = def.run_speed
	if carrying >= 0:
		s *= Tuning.CARRIER_SPEED_MULT
	if slow_timer > 0.0:
		s *= Tuning.HIT_SLOW_MULT
	return s


func step_movement(input: InputFrame, map: MapData, blockers: Array[Rect2], dt: float) -> void:
	just_dashed = false
	if not alive:
		return
	invuln = maxf(invuln - dt, 0.0)
	slow_timer = maxf(slow_timer - dt, 0.0)
	since_dash += dt
	jump_buffer = maxf(jump_buffer - dt, 0.0)
	drop_timer = maxf(drop_timer - dt, 0.0)
	if not dash_ready:
		dash_cd = maxf(dash_cd - dt, 0.0)
		if dash_cd <= 0.0:
			dash_ready = true
			dash_used_in_air = false
	# Bayrak taşıyıcıda iniş yenilemesi yok (hop-dash cezayı kaldırmasın).
	if carrying < 0 and not dash_ready and dash_used_in_air and on_floor and since_dash >= Tuning.DASH_LAND_REFILL_MIN:
		dash_ready = true
		dash_cd = 0.0
		dash_used_in_air = false

	var attacking := attack_phase != Combat.PHASE_NONE
	if attacking:
		pass  # saldırı sırasında yürüyüş girdisi yönü değiştirmez
	elif input.move.x > DEADZONE:
		facing = 1
	elif input.move.x < -DEADZONE:
		facing = -1

	var pulled := pull_timer > 0.0
	var pull_ended := false
	if pulled:
		pull_timer -= dt
		pull_ended = pull_timer <= 0.0
		vel = pull_vel  # kanca çekişi: girdi yok sayılır
		dash_timer = 0.0
		lunge_timer = 0.0
		if input.jump:
			jump_buffer = Tuning.JUMP_BUFFER_TIME
	elif lunge_timer > 0.0:
		dash_timer = 0.0
		if input.jump:
			jump_buffer = Tuning.JUMP_BUFFER_TIME
	elif input.dash and dash_ready and dash_timer <= 0.0 and not _finisher_locked():
		_start_dash(input.move)

	if pulled:
		pass
	elif lunge_timer > 0.0:
		vel = lunge_vel  # atılma vuruşu: yerçekimi yok
		lunge_timer -= dt
		if lunge_timer <= 0.0:
			vel *= Tuning.DASH_END_SPEED_MULT
	elif dash_timer > 0.0:
		if input.jump:
			jump_buffer = Tuning.JUMP_BUFFER_TIME
		vel = dash_dir * Tuning.DASH_SPEED
		dash_timer -= dt
		if dash_timer <= 0.0:
			vel *= Tuning.DASH_END_SPEED_MULT
	else:
		var accel := Tuning.GROUND_ACCEL if on_floor else Tuning.AIR_ACCEL
		var jump_in := input.jump
		if attacking:
			# Saldırı sırasında koşu yok: yerde durulur, havada ivme korunur; zıplama tampona gider.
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
		# Tek yönlü platformda aşağı + zıpla: zıplama yok, platformun içinden inilir.
		var dropping := jump_in and input.move.y > 0.5 and on_floor and map.one_way_floor_under(pos, size())
		if dropping:
			drop_timer = Tuning.DROP_THROUGH_TIME
			jump_buffer = 0.0
		if not dropping and not attacking and (input.jump or jump_buffer > 0.0) and jumps_left > 0:
			vel.y = -Tuning.JUMP_VELOCITY
			jumps_left -= 1
			jump_buffer = 0.0
		vel.y = minf(vel.y + Tuning.GRAVITY * dt, Tuning.MAX_FALL)

	var r := GridPhysics.move_box(map, pos, size(), vel, dt, blockers, drop_timer <= 0.0)
	pos = r.pos
	vel = r.vel
	if pull_ended:
		vel *= Tuning.DASH_END_SPEED_MULT  # çekiş bitince savrulma azalsın
	var was_on_floor := on_floor
	on_floor = r.on_floor
	if on_floor:
		jumps_left = Tuning.MAX_JUMPS
	elif was_on_floor and jumps_left == Tuning.MAX_JUMPS:
		jumps_left = Tuning.MAX_JUMPS - 1  # yürüyerek düştü: yalnızca hava zıplaması kalır
	if r.on_pad:
		vel.y = -Tuning.PAD_VELOCITY
		jumps_left = Tuning.MAX_JUMPS
		on_floor = false


## Kılıççı bitirici vuruşunun toparlanması (ayara bağlı): dash ile kesilemez.
func _finisher_locked() -> bool:
	return Tuning.BLADE_FINISHER_DASH_LOCK and attack_kind == &"combo" and attack_phase == Combat.PHASE_RECOVERY 		and attack_step >= def.combo_damage.size() - 1


func _start_dash(move: Vector2) -> void:
	if attack_phase == Combat.PHASE_WINDUP or attack_phase == Combat.PHASE_RECOVERY:
		cancel_attack()  # vuruş anı iptal edilmez
	if move.length() < DEADZONE:
		dash_dir = Vector2(facing, 0)
	else:
		var a := snappedf(move.angle(), PI / 4.0)
		dash_dir = Vector2.from_angle(a)
	dash_timer = Tuning.DASH_TIME
	dash_ready = false
	dash_cd = Tuning.DASH_COOLDOWN * (Tuning.CARRIER_DASH_CD_MULT if carrying >= 0 else 1.0)
	since_dash = 0.0
	dash_used_in_air = not on_floor
	invuln = maxf(invuln, Tuning.DASH_IFRAMES)
	just_dashed = true
