class_name World
extends RefCounted
## Simülasyonun kökü. Her step() sabit sırayla bir adım ilerletir:
##   1) hareket  2) saldırı/yetenek  3) mermiler  4) ölüm/yeniden doğma
##   5) bayrak kapma  6) tick++
## Olaylar (events) görüntü katmanı ve ağ için; her adımın başında temizlenir.

var map: MapData
var tick := 0
var fighters := {}  ## id -> Fighter
var projectiles: Array = []
var walls: Array = []
var events: Array[Dictionary] = []
var ctf: CtfRules
var next_entity_id := 1
var _spawn_counter := [0, 0]


func _init(p_map: MapData) -> void:
	map = p_map
	ctf = CtfRules.new(p_map)


func new_entity_id() -> int:
	next_entity_id += 1
	return next_entity_id - 1


func add_fighter(id: int, team: int, char_id: StringName) -> Fighter:
	var f := Fighter.new(id, team, char_id)
	fighters[id] = f
	f.spawn_at(_next_spawn(team))
	return f


func step(inputs: Dictionary) -> void:
	events.clear()
	if ctf.winner != -1:
		return  # maç bitti: dünya donar
	var dt := 1.0 / Tuning.TICK_RATE
	var ids := fighters.keys()
	ids.sort()

	# 1) hareket
	for id in ids:
		var f: Fighter = fighters[id]
		if not f.alive:
			continue
		var input: InputFrame = inputs.get(id, InputFrame.empty())
		f.step_movement(input, map, blockers_for(f), dt)
		if f.just_dashed:
			events.append({"type": "dash", "target": f.id, "dir": f.dash_dir})

	# 2) saldırı / yetenek
	for id in ids:
		var f: Fighter = fighters[id]
		if not f.alive:
			continue
		Combat.handle_input(self, f, inputs.get(id, InputFrame.empty()), dt)

	# 3) mermiler ve duvarlar
	Combat.step_projectiles(self, dt)

	# 4) ölüm / yeniden doğma
	for id in ids:
		var f: Fighter = fighters[id]
		if f.alive:
			continue
		f.respawn_timer -= dt
		if f.respawn_timer <= 0.0:
			f.spawn_at(_next_spawn(f.team))
			events.append({"type": "respawn", "target": f.id})

	# 5) bayrak kapma, süre, kazanan
	ctf.step(self, dt)

	tick += 1


func apply_damage(target: Fighter, amount: int, source: Fighter, dir: Vector2, kind: StringName = &"", hit_pos: Vector2 = Vector2.INF) -> void:
	if source != null and source.team == target.team:
		return
	if not target.can_be_hit():
		return
	target.hp = maxi(target.hp - amount, 0)
	target.slow_timer = Tuning.HIT_SLOW_TIME
	var src_id := source.id if source != null else -1
	var pos := hit_pos if hit_pos != Vector2.INF else target.center()
	events.append({"type": "hit", "target": target.id, "source": src_id, "amount": amount, "pos": pos, "kind": kind})
	if target.hp <= 0:
		target.alive = false
		target.respawn_timer = Tuning.RESPAWN_TIME
		target.vel = Vector2.ZERO
		target.cancel_attack()
		ctf.on_fighter_died(self, target)
		events.append({"type": "death", "target": target.id, "source": src_id})


## Dövüşçüyü engelleyen ek dikdörtgenler (rakip takımın toprak duvarları).
func blockers_for(f: Fighter) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for wall in walls:
		if wall.team != f.team and not wall.ignore_ids.has(f.id):
			out.append(wall.rect)
	return out


func _next_spawn(team: int) -> Vector2:
	var list: Array = map.spawns[team]
	if list.is_empty():
		return map.base_pos[team]
	var p: Vector2 = list[_spawn_counter[team] % list.size()]
	_spawn_counter[team] += 1
	return p
