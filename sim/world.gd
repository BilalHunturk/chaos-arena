class_name World
extends RefCounted
## Simülasyonun kökü. Her step() sabit sırayla bir adım ilerletir:
##   1) hareket  2) saldırı/yetenek  3) mermiler, alan efektleri ve kanama  4) ölüm/yeniden doğma
##   5) bayrak kapma  6) tick++
## Olaylar (events) görüntü katmanı ve ağ için; her adımın başında temizlenir.

var map: MapData
var tick := 0
var fighters := {}  ## id -> Fighter
var projectiles: Array = []
var walls: Array = []
var barricades: Array = []  ## kırılabilir tarafsız harita barikatları {id, rect, hp, max_hp, respawn_timer}
var pickups: Array = []  ## harita küreleri {id, kind ("heal"|"buff"), pos, respawn_timer}
var hazards: Array = []  ## yer yarığı dalgaları, yankı kesisi hatları vb.
var events: Array[Dictionary] = []
var ctf: CtfRules
var stats := {}  ## dövüşçü id -> maç istatistiği (bkz. STAT_KEYS); maç sonu ekranı ve ödüller için
var next_entity_id := 1
var countdown_timer := 0.0  ## maç başlangıcı geri sayımı (> 0 iken dünya donar)
var _spawn_counter := [0, 0]


func _init(p_map: MapData, p_mode := CtfRules.MODE_CTF) -> void:
	map = p_map
	ctf = CtfRules.new(p_map, p_mode)
	_init_barricades()
	_init_pickups()


func _init_barricades() -> void:
	barricades.clear()
	for r in map.barricades:
		barricades.append({
			"id": new_entity_id(), "rect": r,
			"hp": Tuning.BARRICADE_HP, "max_hp": Tuning.BARRICADE_HP, "respawn_timer": 0.0,
		})


func _init_pickups() -> void:
	pickups.clear()
	for pk in map.pickups:
		pickups.append({"id": new_entity_id(), "kind": pk.kind, "pos": pk.pos, "respawn_timer": 0.0})


func new_entity_id() -> int:
	next_entity_id += 1
	return next_entity_id - 1


func facing_for(team: int) -> int:
	return 1 if ctf.side_of(team) == 0 else -1


func add_fighter(id: int, team: int, char_id: StringName, loadout: Array = []) -> Fighter:
	var f := Fighter.new(id, team, char_id, loadout)
	fighters[id] = f
	f.spawn_at(_next_spawn(team), facing_for(team))
	return f


## Devre arası taraf değişiminde geçici varlıkları temizler, barikatları onarır ve herkesi yeni tarafında doğurur.
func on_halftime_swap() -> void:
	projectiles.clear()
	walls.clear()
	hazards.clear()
	for b in barricades:
		b.hp = b.max_hp
		b.respawn_timer = 0.0
	for pk in pickups:
		pk.respawn_timer = 0.0
	_spawn_counter = [0, 0]
	var ids := fighters.keys()
	ids.sort()
	for id in ids:
		var f: Fighter = fighters[id]
		f.spawn_at(_next_spawn(f.team), facing_for(f.team))


func start_countdown(sec: float = Tuning.MATCH_COUNTDOWN) -> void:
	countdown_timer = maxf(sec, 0.0)


func request_fighter_loadout(id: int, char_id: StringName, s1: StringName, s2: StringName, allow_anytime := false) -> Dictionary:
	var f: Fighter = fighters.get(id)
	if f == null or not CharacterDefs.IDS.has(char_id):
		return {"applied": false, "queued": false}
	var pool := CharacterDefs.ability_pool(char_id)
	var defaults := CharacterDefs.default_loadout(char_id)
	var slot1: StringName = s1 if pool.has(s1) else defaults[0]
	var slot2: StringName = s2 if pool.has(s2) and s2 != slot1 else (defaults[1] if defaults[1] != slot1 else defaults[0])
	if allow_anytime or (f.alive and f.swap_window > 0.0 and f.carrying == -1):
		if f.alive:
			var new_size: Vector2 = CharacterDefs.get_def(char_id).body_size
			var resolved := _resolve_swap_pos(f, new_size)
			if resolved == Vector2.INF:
				if allow_anytime:
					return {"applied": false, "queued": false}
				f.pending_char_id = char_id
				f.pending_slot1 = slot1
				f.pending_slot2 = slot2
				return {"applied": false, "queued": true}
			f.pos = resolved
		f.apply_character_swap(char_id, slot1, slot2)
		f.pending_char_id = &""
		f.pending_slot1 = &""
		f.pending_slot2 = &""
		return {"applied": true, "queued": false}
	f.pending_char_id = char_id
	f.pending_slot1 = slot1
	f.pending_slot2 = slot2
	return {"applied": false, "queued": true}


func _swap_rect_blocked(p: Vector2, sz: Vector2, blockers: Array[Rect2]) -> bool:
	var r := Rect2(p.x - sz.x * 0.5, p.y - sz.y, sz.x, sz.y)
	if map.rect_hits_solid(r):
		return true
	for b in blockers:
		if r.intersects(b):
			return true
	return false


func _resolve_swap_pos(f: Fighter, new_size: Vector2) -> Vector2:
	var blockers := blockers_for(f)
	if not _swap_rect_blocked(f.pos, new_size, blockers):
		return f.pos
	var old_size := f.size()
	var max_dx := ceili(maxf(0.0, new_size.x - old_size.x) * 0.5) + 1
	var max_dy := ceili(maxf(0.0, new_size.y - old_size.y)) + 1
	for dx in range(1, max_dx + 1):
		for sign_x in [-1.0, 1.0]:
			var cand := f.pos + Vector2(sign_x * float(dx), 0.0)
			if not _swap_rect_blocked(cand, new_size, blockers):
				return cand
	for dy in range(1, max_dy + 1):
		var cand := f.pos + Vector2(0.0, float(dy))
		if not _swap_rect_blocked(cand, new_size, blockers):
			return cand
	for dy in range(1, max_dy + 1):
		for dx in range(1, max_dx + 1):
			for sign_x in [-1.0, 1.0]:
				var cand := f.pos + Vector2(sign_x * float(dx), float(dy))
				if not _swap_rect_blocked(cand, new_size, blockers):
					return cand
	return Vector2.INF


func step(inputs: Dictionary) -> void:
	events.clear()
	if ctf.winner != -1:
		return  # maç bitti: dünya donar
	var dt := 1.0 / Tuning.TICK_RATE
	if countdown_timer > 0.0:
		countdown_timer = maxf(countdown_timer - dt, 0.0)
		if countdown_timer <= 0.0:
			events.append({"type": "match_start"})
		tick += 1
		return
	var ids := fighters.keys()
	ids.sort()

	# 1) hareket
	for id in ids:
		var f: Fighter = fighters[id]
		if not f.alive:
			continue
		f.swap_window = maxf(f.swap_window - dt, 0.0)
		var input: InputFrame = inputs.get(id, InputFrame.empty())
		f.step_movement(input, map, blockers_for(f), dt)
		if f.just_dashed:
			events.append({"type": "dash", "target": f.id, "dir": f.dash_dir})
		if f.just_slingshot:
			events.append({"type": "slingshot", "target": f.id, "pos": f.center()})
		if f.just_slammed:
			Combat.spawn_fissure_waves(self, f)
		if f.just_flame_dash:
			f.swap_window = 0.0
			hazards.append({
				"id": new_entity_id(), "kind": "flame_trail", "owner_id": f.id, "team": f.team,
				"a": f.dash_start_pos, "b": f.center(), "timer": 1.6, "max_timer": 1.6,
				"tick": 0.0, "damage": 8,
			})

	# 2) saldırı / yetenek
	for id in ids:
		var f: Fighter = fighters[id]
		if not f.alive:
			continue
		Combat.handle_input(self, f, inputs.get(id, InputFrame.empty()), dt)

	# 3) mermiler, duvarlar, sürekli yetenekler, alan tehlikeleri, barikatlar, geçitler, küreler ve kanama
	Combat.step_projectiles(self, dt)
	Combat.step_abilities(self, dt)
	_step_barricades(dt)
	_step_portals_and_pickups(dt)
	for id in ids:
		var f: Fighter = fighters[id]
		if f.alive:
			f.stealthed = map.rect_in_brush(f.rect()) and f.carrying == -1 and f.attack_phase == Combat.PHASE_NONE and f.whirl_timer <= 0.0
			Combat.step_bleed(self, f, dt)
		else:
			f.stealthed = false

	# 4) ölüm / yeniden doğma
	for id in ids:
		var f: Fighter = fighters[id]
		if f.alive:
			continue
		f.respawn_timer -= dt
		if f.respawn_timer <= 0.0:
			f.spawn_at(_next_spawn(f.team), facing_for(f.team))
			events.append({"type": "respawn", "target": f.id})

	# 5) bayrak kapma, süre, kazanan
	ctf.step(self, dt)

	_tally()
	tick += 1


## Ağ istemcisinin yerel tahmini: step() içinde tek dövüşçüye düşen kısım, aynı sırayla (hareket → saldırı →
## sürekli yetenekler). Diğer dövüşçüler, mermiler ve bayrak ilerletilmez; onları sunucu paketleri getirir.
func predict_fighter(f: Fighter, input: InputFrame) -> void:
	if ctf.winner != -1 or countdown_timer > 0.0 or f == null or not f.alive:
		return
	var dt := 1.0 / Tuning.TICK_RATE
	f.step_movement(input, map, blockers_for(f), dt)
	Combat.handle_input(self, f, input, dt)
	Combat.step_fighter_abilities(self, f, dt)


const STAT_KEYS :=["kills", "deaths", "damage", "captures", "pickups", "returns"]


func stats_of(id: int) -> Dictionary:
	if not stats.has(id):
		var d := {}
		for k in STAT_KEYS:
			d[k] = 0
		stats[id] = d
	return stats[id]


## Bu adımın olaylarından istatistik toplar (yalnızca simülasyon olayları; görüntüden bağımsız).
func _tally() -> void:
	for e in events:
		var src: int = e.get("source", -1)
		match e.type:
			"hit":
				if src != -1:
					stats_of(src).damage += int(e.amount)
			"death":
				stats_of(e.target).deaths += 1
				if src != -1 and src != e.target:
					stats_of(src).kills += 1
			"capture":
				stats_of(src).captures += 1
			"pickup":
				stats_of(src).pickups += 1
			"return":
				if src != -1:
					stats_of(src).returns += 1


## Yakın saldırılar: isabette saldıran da donar ve havada tutunma uygulanır.
const MELEE_KINDS: Array[StringName] = [&"combo", &"swing", &"lunge", &"crescent"]


## Donma kademeleri: hafif HITSTOP_LIGHT, ağır HITSTOP_HEAVY, öldüren yakın vuruş HITSTOP_KILL (yalnızca saldırana).
## heavy: ağır vuruş (kombo bitiricisi, atılma, özel yetenek) — daha uzun donma ve rakibin hazırlıktaki saldırısını keser.
## Kanama (kind &"bleed") dokunulmazlığı, yavaşlatmayı ve donmayı atlar.
func apply_damage(target: Fighter, amount: int, source: Fighter, dir: Vector2, kind: StringName = &"", hit_pos: Vector2 = Vector2.INF, heavy := false) -> void:
	if source != null and source.team == target.team:
		return
	var bleed := kind == &"bleed"
	if not target.alive:
		return
	var src_id := source.id if source != null else -1
	# Mükemmel Kaçış: dash i-frame içindeyken darbe gelirse bekleme iadesi + geri bildirim!
	if not bleed and not target.can_be_hit():
		if target.dash_timer > 0.0 and target.invuln > 0.0 and target.perfect_dodge_lock <= 0.0:
			target.on_perfect_dodge()
			events.append({"type": "perfect_dodge", "target": target.id, "source": src_id, "pos": target.center()})
		return
	if not bleed and source != null:
		var mult := 1.0
		if source.buff_timer > 0.0:
			mult *= Tuning.BUFF_DMG_MULT
		if source.has_ferman(&"heavy_impact") and MELEE_KINDS.has(kind):
			mult *= 1.2
		if source.has_ferman(&"berserk") and source.hp <= int(float(source.max_hp()) * 0.4):
			mult *= 1.35
		if mult != 1.0:
			amount = int(round(float(amount) * mult))
	target.hp = maxi(target.hp - amount, 0)
	if amount > 0:
		target.swap_window = 0.0
	var pos := hit_pos if hit_pos != Vector2.INF else target.center()
	events.append({"type": "hit", "target": target.id, "source": src_id, "amount": amount, "pos": pos, "kind": kind, "heavy": heavy, "dir": dir})
	if not bleed:
		if source != null and source.has_ferman(&"frost_edge"):
			target.slow_timer = maxf(target.slow_timer, 0.6)
			target.slow_mult = 0.55
		else:
			target.slow_timer = maxf(target.slow_timer, Tuning.HIT_SLOW_TIME)
			target.slow_mult = Tuning.HIT_SLOW_MULT
		if source != null and source.alive and source.has_ferman(&"vampiric") and MELEE_KINDS.has(kind):
			var heal := maxi(1, int(round(float(amount) * 0.3)))
			source.hp = mini(source.hp + heal, source.max_hp())
		var stop := Tuning.HITSTOP_HEAVY if heavy else Tuning.HITSTOP_LIGHT
		target.hitstop = maxf(target.hitstop, stop)
		if source != null and MELEE_KINDS.has(kind):
			source.hitstop = maxf(source.hitstop, stop)
			# Havada yakın dövüş asılı kalması (air-hang): ikisi de taş gibi düşmeden kombo bağlanabilsin.
			if not target.on_floor:
				target.vel.y = minf(target.vel.y, -Tuning.AIR_HIT_LIFT)
			if not source.on_floor:
				source.vel.y = minf(source.vel.y, -Tuning.AIR_HIT_LIFT)
		if heavy and target.attack_phase == Combat.PHASE_WINDUP:
			target.cancel_attack()  # kesinti: bekleme süresi geri verilmez
			events.append({"type": "interrupt", "target": target.id, "source": src_id, "pos": target.center()})
	if target.hp <= 0:
		if not bleed and source != null and MELEE_KINDS.has(kind):
			source.hitstop = maxf(source.hitstop, Tuning.HITSTOP_KILL)
		target.alive = false
		target.respawn_timer = Tuning.RESPAWN_TIME
		target.vel = Vector2.ZERO
		target.cancel_attack()
		target.clear_bleed()
		target.clear_active_abilities()
		target.hitstop = 0.0
		target.pull_timer = 0.0
		target.pull_kind = &""
		target.pull_source_id = -1
		ctf.on_fighter_died(self, target)
		events.append({"type": "death", "target": target.id, "source": src_id})


## Toprak duvarına hasar verir; canı biterse yıkılır.
func damage_wall(wall: Dictionary, amount: int) -> bool:
	if not wall.has("hp"):
		return false
	wall.hp -= amount
	if wall.hp <= 0:
		wall.life = 0.0
		events.append({"type": "wall_break", "pos": (wall.rect as Rect2).get_center(), "team": wall.team})
		return true
	return false


## Kırılabilir harita barikatına hasar verir; canı biterse geçici olarak yıkılır.
func damage_barricade(b: Dictionary, amount: int) -> bool:
	if int(b.hp) <= 0:
		return false
	b.hp -= amount
	if int(b.hp) <= 0:
		b.hp = 0
		b.respawn_timer = Tuning.BARRICADE_RESPAWN
		events.append({"type": "barricade_break", "pos": (b.rect as Rect2).get_center()})
		return true
	return false


func _step_barricades(dt: float) -> void:
	for b in barricades:
		if int(b.hp) > 0:
			continue
		b.respawn_timer = maxf(float(b.respawn_timer) - dt, 0.0)
		if float(b.respawn_timer) <= 0.0:
			# İçinde dövüşçü duruyorsa o çıkana dek bekle
			var occupied := false
			for id in fighters:
				var f: Fighter = fighters[id]
				if f.alive and f.rect().intersects(b.rect):
					occupied = true
					break
			if not occupied:
				b.hp = b.max_hp
				events.append({"type": "barricade_rebuild", "pos": (b.rect as Rect2).get_center()})


func _step_portals_and_pickups(dt: float) -> void:
	# Geçitler (1 <-> 2 ışınlanma çifti)
	if map.portals.size() >= 2:
		var p1: Vector2 = Vector2.INF
		var p2: Vector2 = Vector2.INF
		for pt in map.portals:
			if int(pt.id) == 1:
				p1 = pt.pos
			elif int(pt.id) == 2:
				p2 = pt.pos
		if p1 != Vector2.INF and p2 != Vector2.INF:
			var ids := fighters.keys()
			ids.sort()
			for id in ids:
				var f: Fighter = fighters[id]
				if not f.alive or f.portal_cd > 0.0:
					continue
				if f.center().distance_to(p1) <= Tuning.PORTAL_RADIUS:
					_warp_fighter(f, p1, p2)
				elif f.center().distance_to(p2) <= Tuning.PORTAL_RADIUS:
					_warp_fighter(f, p2, p1)

	# Şifa çeşmeleri (+) ve Kaos Rünü (!)
	var fids := fighters.keys()
	fids.sort()
	for pk in pickups:
		if float(pk.respawn_timer) > 0.0:
			pk.respawn_timer = maxf(float(pk.respawn_timer) - dt, 0.0)
			continue
		for id in fids:
			var f: Fighter = fighters[id]
			if not f.alive or f.center().distance_to(pk.pos) > Tuning.PICKUP_RADIUS:
				continue
			if pk.kind == "heal":
				if f.hp >= int(f.def.hp):
					continue
				f.hp = mini(f.hp + Tuning.HEAL_AMOUNT, int(f.def.hp))
				pk.respawn_timer = Tuning.HEAL_RESPAWN
				events.append({"type": "pickup_heal", "target": f.id, "pos": pk.pos})
			else:
				f.buff_timer = Tuning.BUFF_DURATION
				pk.respawn_timer = Tuning.BUFF_RESPAWN
				events.append({"type": "pickup_buff", "target": f.id, "pos": pk.pos})
			break


func _warp_fighter(f: Fighter, from_p: Vector2, to_p: Vector2) -> void:
	f.pos = Vector2(to_p.x, to_p.y + f.size().y * 0.5)
	f.portal_cd = Tuning.PORTAL_COOLDOWN
	f.pull_timer = 0.0
	f.pull_kind = &""
	f.tether_timer = 0.0
	events.append({"type": "portal", "target": f.id, "from": from_p, "to": to_p})


## Dövüşçüyü engelleyen ek dikdörtgenler (rakip takımın toprak duvarları + sağlam harita barikatları).
func blockers_for(f: Fighter) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for wall in walls:
		if wall.team != f.team and not wall.ignore_ids.has(f.id):
			out.append(wall.rect)
	for b in barricades:
		if int(b.hp) > 0:
			out.append(b.rect)
	return out


func _next_spawn(team: int) -> Vector2:
	var list: Array = ctf.spawns_of(team)
	if list.is_empty():
		return ctf.base_of(team)
	var p: Vector2 = list[_spawn_counter[team] % list.size()]
	_spawn_counter[team] += 1
	return p
