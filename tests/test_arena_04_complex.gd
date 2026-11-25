extends CombatTestCase
## Kompleks CS x LoL haritası (arena_04 "Kaos Vadisi"):
## Pusu çalısı gizlenmesi (*), bağlı geçit/portal (1<->2), şifa çeşmesi (+) ve Kaos Rünü (!).

const ARENA_04 := "res://maps/arena_04.txt"


func test_arena_04_complete_structure_and_clear_spawns():
	var m := MapData.load_file(ARENA_04)
	assert_true(m != null, "arena_04 yüklendi")
	assert_eq(m.width, 136)
	assert_eq(m.height, 42)
	assert_true(m.asymmetric)
	assert_eq(m.zone_names.size(), 5, "5 bölge adı")
	assert_eq(m.barricades.size(), 3, "3 kırılabilir barikat")
	assert_eq(m.portals.size(), 2, "1 bağlı geçit çifti")
	assert_eq(m.pickups.size(), 3, "2 şifa + 1 Kaos Rünü")
	var world := World.new(m)
	for side in 2:
		assert_eq(m.spawns[side].size(), 3)
		for p: Vector2 in m.spawns[side]:
			for id in CharacterDefs.IDS:
				var s: Vector2 = CharacterDefs.get_def(id).body_size
				var r := Rect2(p.x - s.x * 0.5, p.y - s.y, s.x, s.y)
				assert_true(not m.rect_hits_solid(r), "%s gömülü %s" % [id, str(p)])
				for b in world.barricades:
					assert_true(not r.intersects(b.rect), "%s barikatta %s" % [id, str(p)])


func test_brush_stealth_and_breaks_on_attack_or_flag():
	var m := MapData.load_file(ARENA_04)
	w = World.new(m)
	var f := w.add_fighter(1, 0, &"blade")
	# Sol nehir çalısı x=56..59, y=37..38
	f.pos = Vector2(57.5 * 32.0, 39.0 * 32.0)
	f.invuln = 0.0
	w.step({})
	assert_true(f.stealthed, "çalıda gizlendi")
	# Saldırı başlatınca gizlilik bozulur
	w.step({1: press(true, false, Vector2.RIGHT)})
	assert_true(not f.stealthed, "saldırınca gizlilik bozuldu")
	run(0.5)
	w.step({})
	assert_true(f.stealthed, "saldırı bitince çalıda yeniden gizlendi")
	# Bayrak taşırken gizlenemez
	f.carrying = 1
	w.step({})
	assert_true(not f.stealthed, "bayrak taşıyıcı çalıda gizlenemez")


func test_portal_warps_and_respects_cooldown():
	var m := MapData.load_file(ARENA_04)
	w = World.new(m)
	var f := w.add_fighter(1, 0, &"chain")
	var p1: Vector2 = m.portals[0].pos if int(m.portals[0].id) == 1 else m.portals[1].pos
	var p2: Vector2 = m.portals[1].pos if int(m.portals[0].id) == 1 else m.portals[0].pos
	f.pos = Vector2(p1.x, p1.y + f.size().y * 0.5)
	var warped := false
	w.step({})
	for ev in w.events:
		if ev.type == "portal" and ev.target == 1:
			warped = true
	assert_true(warped, "Portal 1 -> Portal 2 ışınlandı")
	assert_near(f.pos.x, p2.x, 2.0, "Portal 2 konumuna geçti")
	assert_true(f.portal_cd > 0.5, "hemen geri ışınlanmaması için bekleme var")
	# Bir sonraki adımda geri ışınlanmaz
	w.step({})
	assert_near(f.pos.x, p2.x, 4.0)


func test_heal_shrine_heals_only_when_injured():
	var m := MapData.load_file(ARENA_04)
	w = World.new(m)
	var f := w.add_fighter(1, 0, &"chain")
	var heal_pk: Dictionary
	for pk in w.pickups:
		if pk.kind == "heal":
			heal_pk = pk
			break
	f.pos = Vector2(heal_pk.pos.x, heal_pk.pos.y + f.size().y * 0.5)
	w.step({})
	assert_eq(float(heal_pk.respawn_timer), 0.0, "tam candayken şifa harcanmaz")
	f.hp = 50
	w.step({})
	assert_eq(f.hp, 50 + Tuning.HEAL_AMOUNT, "yaralıyken iyileştirdi")
	assert_true(float(heal_pk.respawn_timer) > 10.0, "yenilenme süresine girdi")


func test_kaos_rune_buffs_speed_and_damage():
	var m := MapData.load_file(ARENA_04)
	w = World.new(m)
	var a := w.add_fighter(1, 0, &"blade")
	var e := w.add_fighter(2, 1, &"chain")
	e.invuln = 0.0
	var base_speed := a.run_speed()
	var buff_pk: Dictionary
	for pk in w.pickups:
		if pk.kind == "buff":
			buff_pk = pk
			break
	a.pos = Vector2(buff_pk.pos.x, buff_pk.pos.y + a.size().y * 0.5)
	w.step({})
	assert_true(a.buff_timer > 7.0, "Kaos Rünü alındı")
	assert_near(a.run_speed(), base_speed * Tuning.BUFF_SPEED_MULT, 0.5, "koşu hızı +%25 arttı")
	w.apply_damage(e, 20, a, Vector2.RIGHT, &"combo", e.center())
	assert_eq(e.hp, 100 - int(round(20.0 * Tuning.BUFF_DMG_MULT)), "hasar +%25 arttı")
