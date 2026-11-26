class_name BotAi
extends RefCounted
## Mod-duyarlı deterministik bot yapay zekâsı (sim/ katmanı — saf RefCounted).
## Klasik CTF, Sancak Topu (Center Flag) ve Surları Tut (KOTH) modlarında hedefe
## odaklanır; yakındaki rakiplerle sınıfına uygun mesafeden savaşır.


static func compute_input(world: World, bot_id: int) -> InputFrame:
	var fr := InputFrame.new()
	var bot: Fighter = world.fighters.get(bot_id)
	if bot == null or not bot.alive or world.ctf.winner != -1:
		return fr

	var enemy := _nearest_enemy(world, bot)
	var objective := _objective_pos(world, bot, enemy)
	var obj_diff := objective - bot.center()
	var obj_dist := obj_diff.length()
	var tick := world.tick + bot_id * 23

	# Hedef rakip varsa ona nişan al, yoksa gidiş yönüne bak
	var enemy_diff := (enemy.center() - bot.center()) if enemy != null else obj_diff
	var enemy_dist := enemy_diff.length() if enemy != null else 99999.0
	var aim_vec := enemy_diff if enemy != null and enemy_dist < 760.0 else obj_diff
	fr.aim = aim_vec.normalized() if aim_vec.length() > 1.0 else Vector2(bot.facing, 0.0)

	# Bayrak taşırken öncelik hedef kaleye ulaşmak
	var carrying := bot.carrying != -1
	var engage_dist := _engage_distance(bot.char_id)
	var move_diff := obj_diff
	if not carrying and enemy != null and enemy_dist < engage_dist and obj_dist < 420.0:
		# Yakın mesafede çatışma pozisyonu al
		var ideal := _ideal_distance(bot.char_id)
		if enemy_dist > ideal + 30.0:
			move_diff = enemy_diff
		elif enemy_dist < ideal - 65.0 and (bot.char_id == &"earth" or bot.char_id == &"archer"):
			move_diff = -enemy_diff
		else:
			move_diff = obj_diff

	if absf(move_diff.x) > 18.0:
		fr.move.x = signf(move_diff.x)

	# Platform tırmanma ve hareketli zıplama
	if (move_diff.y < -85.0 and tick % 26 == 0) or (bot.on_floor and tick % 105 == 0 and obj_dist > 140.0):
		fr.jump = true

	# Atılma (savunma, takip veya bayrak taşıma hızlanması)
	if bot.dash_ready:
		if enemy != null and enemy.attack_phase == Combat.PHASE_WINDUP and enemy_dist < 210.0 and tick % 18 == 0:
			fr.dash = true
			fr.move = Vector2(-signf(enemy_diff.x), -0.35).normalized()
		elif carrying and obj_dist > 220.0 and tick % 65 == 0:
			fr.dash = true
			fr.move = obj_diff.normalized()
		elif obj_dist > 340.0 and tick % 95 == 0:
			fr.dash = true
			fr.move = obj_diff.normalized()

	# Savaş kararları (yakında düşman varsa)
	if enemy != null:
		_apply_combat(fr, bot, enemy_dist, tick)

	return fr


static func pick_ferman_for_bot(bot: Fighter, seed_val: int) -> StringName:
	var choices := FermanDefs.draw_choices(bot.fermans, seed_val, 3)
	if choices.is_empty():
		return &""
	# Sınıfa göre ufak tercih: yakın dövüşçüler ağır darbe/kan emici, menzilciler seri hamle/buzul sever
	var preferred: Array = [&"quick_cd", &"frost_edge", &"double_dash"] if (bot.char_id == &"earth" or bot.char_id == &"archer") else [&"vampiric", &"heavy_impact", &"flame_dash"]
	for p in preferred:
		if choices.has(p):
			return p
	return choices[0]


static func _nearest_enemy(world: World, bot: Fighter) -> Fighter:
	var best: Fighter = null
	var best_d := 1e12
	var my_pos := bot.center()
	for id in world.fighters:
		var f: Fighter = world.fighters[id]
		if f.team == bot.team or not f.alive:
			continue
		var d := my_pos.distance_squared_to(f.center())
		if d < best_d:
			best_d = d
			best = f
	return best


static func _objective_pos(world: World, bot: Fighter, enemy: Fighter) -> Vector2:
	var ctf := world.ctf
	if ctf.mode == CtfRules.MODE_KOTH:
		# Surları Tut: dönen bölgeye gir ve tut
		return ctf.zone_pos

	if ctf.mode == CtfRules.MODE_CENTER_FLAG:
		var nf: FlagState = ctf.flags[0] if not ctf.flags.is_empty() else null
		if bot.carrying == CtfRules.NEUTRAL_FLAG:
			# Altın Sancağı rakip kaleye götür
			return ctf.base_of(1 - bot.team)
		if nf != null:
			if nf.carrier_id == -1:
				return nf.pos
			var carrier: Fighter = world.fighters.get(nf.carrier_id)
			if carrier != null and carrier.alive:
				return carrier.center()
		return ctf.zone_pos

	# Klasik CTF
	if bot.carrying != -1:
		return ctf.base_of(bot.team)
	var own_flag: FlagState = ctf.flags[bot.team] if bot.team < ctf.flags.size() else null
	if own_flag != null and own_flag.state != FlagState.AT_BASE:
		if own_flag.carrier_id != -1 and world.fighters.has(own_flag.carrier_id):
			return world.fighters[own_flag.carrier_id].center()
		return own_flag.pos
	var enemy_flag: FlagState = ctf.flags[1 - bot.team] if (1 - bot.team) < ctf.flags.size() else null
	if enemy_flag != null and enemy_flag.carrier_id == -1:
		# Rakip yakınsa önce savaş, değilse bayrağa ilerle
		if enemy != null and bot.center().distance_to(enemy.center()) < 320.0:
			return enemy.center()
		return enemy_flag.pos
	return enemy.center() if enemy != null else ctf.base_of(1 - bot.team)


static func _ideal_distance(char_id: StringName) -> float:
	match char_id:
		&"blade": return 110.0
		&"chain": return 175.0
		&"earth": return 360.0
		&"archer": return 430.0
	return 180.0


static func _engage_distance(char_id: StringName) -> float:
	match char_id:
		&"earth", &"archer": return 620.0
	return 360.0


static func _apply_combat(fr: InputFrame, bot: Fighter, dist: float, tick: int) -> void:
	if bot.char_id == &"earth" or bot.char_id == &"archer":
		var max_r := 660.0 if bot.char_id == &"archer" else 580.0
		if dist < max_r and bot.attack_cd <= 0.0 and tick % 20 == 0:
			fr.attack = true
		elif dist < 380.0 and bot.special2_cd <= 0.0 and tick % 38 == 0:
			fr.special2 = true
		elif dist < 520.0 and bot.special_cd <= 0.0 and tick % 48 == 0:
			fr.special = true
	else:
		var melee_r := 150.0 if bot.char_id == &"blade" else 210.0
		if dist <= melee_r and tick % 14 == 0:
			fr.attack = true
		elif dist <= 185.0 and bot.special2_cd <= 0.0 and tick % 35 == 0:
			fr.special2 = true
		elif dist > 150.0 and dist < 460.0 and bot.special_cd <= 0.0 and tick % 45 == 0:
			fr.special = true
