class_name NetRoom
extends RefCounted
## Oda ve lobi durum makinesi (ağdan bağımsız saf mantık — birim test edilebilir).
## 4 harfli Türkçe dostu oda kodu (I, İ, ı, O, 0, 1, L hariç), takım dengeleme,
## karakter/yetenek seçimi, harita seçimi ve akşam boyu skor tablosu.

const CODE_ALPHABET := "ABCDEFGHJKMNPRSTUVYZ23456789"
const CODE_LEN := 4
const MAX_PLAYERS := 6
const STATE_LOBBY := 0
const STATE_MATCH := 1
const STATE_POST := 2

var code := ""
var host_id := -1
var state := STATE_LOBBY
var map_index := 0
var mode_index := 0  ## 0: Bayrak Kapma, 1: Sancak Topu, 2: Surları Tut
var room_name := ""
var is_private := false
var fill_bots := false
var bot_names := {}  ## bot_id (int) -> String
var players := {}  ## peer_id -> {id, name, team, char_id, slot1, slot2}
var session_wins := {}  ## peer_id -> int (odadaki toplam galibiyet)


static func generate_code(rng: RandomNumberGenerator = null) -> String:
	var r := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	var s := ""
	for i in CODE_LEN:
		s += CODE_ALPHABET[r.randi() % CODE_ALPHABET.length()]
	return s


static func normalize_code(raw: String) -> String:
	return raw.strip_edges().to_upper().replace(" ", "")


func _init(p_code := "") -> void:
	code = normalize_code(p_code) if p_code != "" else generate_code()


func player_count() -> int:
	return players.size()


func team_count(team: int) -> int:
	var n := 0
	for id in players:
		if int(players[id].team) == team:
			n += 1
	return n


func add_player(peer_id: int, player_name: String) -> Dictionary:
	if players.has(peer_id):
		return players[peer_id]
	if players.size() >= MAX_PLAYERS:
		return {}
	var clean := player_name.strip_edges().left(16)
	if clean == "":
		clean = "Oyuncu %d" % peer_id
	var team := 0 if team_count(0) <= team_count(1) else 1
	var char_id := _pick_free_char(team)
	var lo := CharacterDefs.default_loadout(char_id)
	var rec := {
		"id": peer_id, "name": clean, "team": team,
		"char_id": char_id, "slot1": lo[0], "slot2": lo[1],
	}
	players[peer_id] = rec
	if not session_wins.has(peer_id):
		session_wins[peer_id] = 0
	if host_id == -1:
		host_id = peer_id
	return rec


func _pick_free_char(team: int) -> StringName:
	for cid in CharacterDefs.IDS:
		var used := false
		for id in players:
			if int(players[id].team) == team and players[id].char_id == cid:
				used = true
				break
		if not used:
			return cid
	return CharacterDefs.IDS[0]


func remove_player(peer_id: int) -> void:
	players.erase(peer_id)
	if host_id == peer_id:
		var ids := players.keys()
		ids.sort()
		host_id = int(ids[0]) if not ids.is_empty() else -1


func set_team(peer_id: int, team: int) -> bool:
	if not players.has(peer_id) or (team != 0 and team != 1):
		return false
	if team_count(team) >= 3 and int(players[peer_id].team) != team:
		return false
	players[peer_id].team = team
	return true


func set_loadout(peer_id: int, char_id: StringName, slot1: StringName, slot2: StringName) -> bool:
	if not players.has(peer_id) or not CharacterDefs.IDS.has(char_id):
		return false
	var pool := CharacterDefs.ability_pool(char_id)
	var defaults := CharacterDefs.default_loadout(char_id)
	var s1 := slot1 if pool.has(slot1) else defaults[0]
	var s2 := slot2 if pool.has(slot2) and slot2 != s1 else (defaults[1] if defaults[1] != s1 else defaults[0])
	players[peer_id].char_id = char_id
	players[peer_id].slot1 = s1
	players[peer_id].slot2 = s2
	return true


func shuffle_teams(rng: RandomNumberGenerator = null) -> void:
	var ids := players.keys()
	ids.sort()
	var r := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	for i in range(ids.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var tmp = ids[i]
		ids[i] = ids[j]
		ids[j] = tmp
	for i in ids.size():
		players[ids[i]].team = i % 2


func record_winner(winner_team: int) -> void:
	if winner_team != 0 and winner_team != 1:
		return
	for id in players:
		if int(players[id].team) == winner_team:
			session_wins[id] = int(session_wins.get(id, 0)) + 1


func player_name_of(peer_id: int) -> String:
	if players.has(peer_id):
		return String(players[peer_id].name)
	if bot_names.has(peer_id):
		return String(bot_names[peer_id])
	return "Oyuncu %d" % peer_id


func to_dict() -> Dictionary:
	var list: Array = []
	var ids := players.keys()
	ids.sort()
	for id in ids:
		var p: Dictionary = players[id]
		list.append([p.id, p.name, p.team, String(p.char_id), String(p.slot1), String(p.slot2), int(session_wins.get(id, 0))])
	return {
		"code": code, "host_id": host_id, "state": state,
		"map_index": map_index, "mode_index": mode_index,
		"room_name": room_name, "is_private": is_private,
		"fill_bots": fill_bots, "bot_names": bot_names.duplicate(),
		"players": list,
	}


func apply_dict(d: Dictionary) -> void:
	code = String(d.get("code", code))
	host_id = int(d.get("host_id", -1))
	state = int(d.get("state", STATE_LOBBY))
	map_index = int(d.get("map_index", 0))
	mode_index = int(d.get("mode_index", 0))
	room_name = String(d.get("room_name", ""))
	is_private = bool(d.get("is_private", false))
	fill_bots = bool(d.get("fill_bots", false))
	bot_names.clear()
	var bn = d.get("bot_names", {})
	if bn is Dictionary:
		for k in bn:
			bot_names[int(k)] = String(bn[k])
	players.clear()
	session_wins.clear()
	for row in d.get("players", []):
		var id := int(row[0])
		players[id] = {
			"id": id, "name": String(row[1]), "team": int(row[2]),
			"char_id": StringName(row[3]), "slot1": StringName(row[4]), "slot2": StringName(row[5]),
		}
		session_wins[id] = int(row[6]) if row.size() > 6 else 0
