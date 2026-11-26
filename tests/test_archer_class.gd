extends TestCase
## 4. oynanabilir sınıf Kemankeş (archer) temel saldırı, 3 özgün yetenek ve iskelet testleri.


func test_archer_primary_arrow_hits_enemy() -> void:
	var m := MapData.load_file("res://maps/arena_02.txt")
	var w := World.new(m)
	var a := w.add_fighter(1, 0, &"archer")
	var b := w.add_fighter(2, 1, &"blade")
	a.pos = Vector2(500.0, 500.0)
	b.pos = Vector2(760.0, 500.0)
	b.invuln = 0.0
	var hp0 := b.hp
	var inp := InputFrame.new()
	inp.attack = true
	inp.aim = Vector2.RIGHT
	w.step({1: inp, 2: InputFrame.empty()})
	for _i in 30:
		w.step({1: InputFrame.empty(), 2: InputFrame.empty()})
	assert_true(b.hp < hp0, "Kemankeş temel oku rakibe hasar vermeli")


func test_archer_volley_fires_three_arrows() -> void:
	var m := MapData.load_file("res://maps/arena_02.txt")
	var w := World.new(m)
	var a := w.add_fighter(1, 0, &"archer", [&"volley", &"vault"])
	a.pos = Vector2(500.0, 500.0)
	var inp := InputFrame.new()
	inp.special = true
	inp.aim = Vector2.RIGHT
	w.step({1: inp})
	var max_projs := 0
	for _i in 12:
		w.step({1: InputFrame.empty()})
		max_projs = maxi(max_projs, w.projectiles.size())
	assert_eq(max_projs, 3, "Yaylım Ateşi 3 ok birden fırlatmalı")


func test_archer_vault_leaps_backward_and_shoots_forward() -> void:
	var m := MapData.load_file("res://maps/arena_02.txt")
	var w := World.new(m)
	var a := w.add_fighter(1, 0, &"archer", [&"volley", &"vault"])
	a.pos = Vector2(600.0, 500.0)
	var inp := InputFrame.new()
	inp.special2 = true
	inp.aim = Vector2.RIGHT
	w.step({1: inp})
	var leaped_back := false
	var fired := false
	for _i in 10:
		w.step({1: InputFrame.empty()})
		if a.vel.x < -100.0:
			leaped_back = true
		if w.projectiles.size() > 0:
			fired = true
	assert_true(leaped_back, "Geri Sıçrama nişanın tersine zıplatmalı")
	assert_true(fired, "Geri Sıçrama öne ağır ok atmalı")


func test_archer_caltrop_damages_and_slows_enemy() -> void:
	var m := MapData.load_file("res://maps/arena_02.txt")
	var w := World.new(m)
	var a := w.add_fighter(1, 0, &"archer", [&"caltrop", &"vault"])
	var b := w.add_fighter(2, 1, &"chain")
	a.pos = Vector2(500.0, 500.0)
	b.pos = Vector2(900.0, 500.0)
	b.invuln = 0.0
	var inp := InputFrame.new()
	inp.special = true
	inp.aim = Vector2.RIGHT
	w.step({1: inp, 2: InputFrame.empty()})
	for _i in 8:
		w.step({1: InputFrame.empty(), 2: InputFrame.empty()})
	assert_true(w.hazards.size() >= 1, "Dikenli Tuzak sahada oluşmalı")
	var trap_pos: Vector2 = w.hazards[0].pos
	var hp0 := b.hp
	b.pos = trap_pos
	w.step({1: InputFrame.empty(), 2: InputFrame.empty()})
	assert_true(b.hp < hp0, "Dikenli Tuzak basan rakibe hasar vermeli")
	assert_true(b.slow_timer > 0.0, "Dikenli Tuzak basan rakibi yavaşlatmalı")


func test_archer_rig_builds_cleanly() -> void:
	var rig := CharacterRigs.get_rig(&"archer")
	assert_true(rig != null and not rig.parts.is_empty(), "Kemankeş iskeleti hatasız oluşturulmalı")
