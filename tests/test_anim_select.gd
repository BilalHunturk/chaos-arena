extends TestCase
## AnimSelect: dövüşçü durumundan klip adı ve ilerleme seçimi.


func _f(char_id := &"blade") -> Fighter:
	var f := Fighter.new(1, 0, char_id)
	f.spawn_at(Vector2(200, 400))
	f.on_floor = true
	return f


func test_idle_run_jump_fall_dash():
	var f := _f()
	assert_eq(AnimSelect.select(f, 0.3).name, "idle")
	f.vel.x = 200.0
	assert_eq(AnimSelect.select(f, 0.3).name, "run")
	f.on_floor = false
	f.vel = Vector2(0, -300)
	assert_eq(AnimSelect.select(f, 0.3).name, "jump")
	f.vel = Vector2(0, 300)
	assert_eq(AnimSelect.select(f, 0.3).name, "fall")
	f.dash_timer = Tuning.DASH_TIME * 0.5
	var d := AnimSelect.select(f, 0.3)
	assert_eq(d.name, "dash")
	assert_near(d.u, 0.5, 0.001)
	f.dash_timer = 0.0
	f.pull_timer = 0.2
	assert_eq(AnimSelect.select(f, 0.3).name, "dash", "çekiş = dash")


func test_run_u_follows_distance():
	var f := _f()
	f.vel.x = 300.0
	f.pos.x = 0.0
	var u0: float = AnimSelect.select(f, 0.0).u
	f.pos.x = 45.0 * Tuning.CHAR_SCALE  # iskelet adımı 90 px × ölçek
	var u1: float = AnimSelect.select(f, 0.0).u
	assert_near(u0, 0.0, 0.0001)
	assert_near(u1, 0.5, 0.0001)


func test_attack_phase_mapping():
	var f := _f()
	f.attack_kind = &"combo"
	f.attack_step = 1
	f.attack_phase = Combat.PHASE_WINDUP
	f.attack_t = Combat.phase_duration(f, &"combo", Combat.PHASE_WINDUP) * 0.5
	var s := AnimSelect.select(f, 0.0)
	assert_eq(s.name, "combo2_windup")
	assert_near(s.u, 0.5, 0.001)
	f.attack_phase = Combat.PHASE_RECOVERY
	f.attack_step = 2
	f.attack_t = 0.0
	assert_eq(AnimSelect.select(f, 0.0).name, "combo3_recovery")
	# Saldırı klibi, dash'ten ve havadan önce gelir
	f.dash_timer = 0.1
	f.on_floor = false
	assert_eq(AnimSelect.select(f, 0.0).name, "combo3_recovery")


func test_lunge_active_beats_dash():
	var f := _f()
	f.attack_kind = &"lunge"
	f.attack_phase = Combat.PHASE_ACTIVE
	f.lunge_timer = 0.1
	f.attack_t = 0.05
	var s := AnimSelect.select(f, 0.0)
	assert_eq(s.name, "lunge_active")
	assert_near(s.u, 0.05 / Combat.lunge_duration(f), 0.001)


func test_instant_phase_u_is_one():
	var f := _f(&"chain")
	f.attack_kind = &"hook"
	f.attack_phase = Combat.PHASE_ACTIVE  # hook_active = 0
	f.attack_t = 0.0
	var s := AnimSelect.select(f, 0.0)
	assert_eq(s.name, "hook_active")
	assert_near(s.u, 1.0, 0.0001)


func test_dead_returns_empty():
	var f := _f()
	f.alive = false
	var s := AnimSelect.select(f, 1.0)
	assert_eq(s.name, "")


func test_visual_facing_follows_attack_aim():
	var f := _f()
	f.facing = 1
	assert_eq(AnimSelect.visual_facing(f), 1, "saldırı yok: facing")
	f.attack_phase = Combat.PHASE_WINDUP
	f.attack_aim = Vector2(-1, 0)
	assert_eq(AnimSelect.visual_facing(f), -1, "arkaya nişan: çevrilir")
	f.attack_aim = Vector2(0.01, -1)
	assert_eq(AnimSelect.visual_facing(f), 1, "dikey nişan: facing")
	f.attack_phase = Combat.PHASE_NONE
	f.attack_aim = Vector2(-1, 0)
	assert_eq(AnimSelect.visual_facing(f), 1, "saldırı bitti: facing")
	f.lunging = true
	assert_eq(AnimSelect.visual_facing(f), -1, "atılma sırasında nişan yönü")


func test_attack_u_interpolates_with_alpha():
	var f := _f()
	f.attack_kind = &"combo"
	f.attack_step = 0
	f.attack_phase = Combat.PHASE_WINDUP
	var dur := Combat.phase_duration(f, &"combo", Combat.PHASE_WINDUP)
	f.attack_t = dur * 0.25
	var u0: float = AnimSelect.select(f, 0.0, 0.0).u
	assert_near(u0, 0.25, 0.0001, "alpha 0 = eski sonuç")
	var u1: float = AnimSelect.select(f, 0.0, 0.5).u
	assert_near(u1, 0.25 + 0.5 * DT / dur, 0.0001, "alpha yarım adım ilerletir")
	f.attack_t = dur
	assert_near(AnimSelect.select(f, 0.0, 1.0).u, 1.0, 0.0001, "1'e kırpılır")


func test_run_u_uses_visual_x():
	var f := _f()
	f.vel.x = 300.0
	f.pos.x = 0.0
	var u: float = AnimSelect.select(f, 0.0, 0.0, 45.0 * Tuning.CHAR_SCALE).u
	assert_near(u, 0.5, 0.0001)
