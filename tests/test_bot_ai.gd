extends TestCase
## BotAi mod-duyarlı hedefleme ve Ferman seçimi birim testleri.


func test_bot_moves_toward_koth_zone() -> void:
	var m := MapData.load_file("res://maps/arena_02.txt")
	var w := World.new(m, CtfRules.MODE_KOTH)
	var b := w.add_fighter(1, 0, &"blade")
	w.add_fighter(2, 1, &"chain")
	# Botu bölgenin soluna koy, sağa (bölgeye) yürümesini bekle
	b.pos = w.ctf.zone_pos + Vector2(-420.0, 0.0)
	var fr := BotAi.compute_input(w, 1)
	assert_true(fr.move.x > 0.0, "KOTH modunda bot kontrol bölgesine doğru yürümeli")


func test_bot_carries_golden_flag_to_enemy_base() -> void:
	var m := MapData.load_file("res://maps/arena_02.txt")
	var w := World.new(m, CtfRules.MODE_CENTER_FLAG)
	var b := w.add_fighter(1, 0, &"chain")
	w.add_fighter(2, 1, &"blade")
	var nf: FlagState = w.ctf.flags[0]
	b.pos = nf.pos
	b.carrying = CtfRules.NEUTRAL_FLAG
	nf.carrier_id = 1
	nf.state = FlagState.CARRIED
	var enemy_base: Vector2 = w.ctf.base_of(1)
	var expected_dir := signf(enemy_base.x - b.center().x)
	var fr := BotAi.compute_input(w, 1)
	assert_eq(signf(fr.move.x), expected_dir, "Sancak Topu'nda bayrak taşıyan bot rakip kaleye koşmalı")


func test_bot_picks_valid_ferman_without_duplicates() -> void:
	var m := MapData.load_file("res://maps/arena_02.txt")
	var w := World.new(m, CtfRules.MODE_CTF)
	var b := w.add_fighter(1, 0, &"earth")
	var p1 := BotAi.pick_ferman_for_bot(b, 42)
	assert_true(p1 != &"", "Bot geçerli bir Ferman seçmeli")
	b.add_ferman(p1)
	var p2 := BotAi.pick_ferman_for_bot(b, 42)
	assert_true(p2 != &"" and p2 != p1, "Bot sahip olduğu Fermanı tekrar seçmemeli")
