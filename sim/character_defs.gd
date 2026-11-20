class_name CharacterDefs
extends RefCounted
## Karakter başına sayılar. Karakterler özgündür; kimlikler: chain, earth, blade.

const IDS: Array[StringName] = [&"chain", &"earth", &"blade"]

const DEFS := {
	&"chain": {  # Zincirli savaşçı — orta/yakın menzil, kaçanı yakalar
		"name": "Zincirci",
		"hp": 100, "run_speed": 330.0, "body_size": Vector2(20, 48),
		"swing_damage": 14, "swing_range": 110.0, "swing_arc_deg": 100.0, "swing_cd": 0.45,
		"swing_windup": 0.08, "swing_active": 0.08, "swing_recovery": 0.14,
		"hook_speed": 1500.0, "hook_range": 330.0, "hook_cd": 5.0, "hook_pull_speed": 1100.0,
		"hook_damage": 5, "hook_max_pull_time": 0.4, "hook_stop_gap": 40.0, "hook_radius": 4.0,
		"hook_windup": 0.08, "hook_active": 0.0, "hook_recovery": 0.12,
	},
	&"earth": {  # Toprak büken — uzak menzil, bölge kontrolü
		"name": "Toprakçı",
		"hp": 85, "run_speed": 320.0, "body_size": Vector2(36, 40),
		"rock_damage": 16, "rock_speed": 900.0, "rock_radius": 10.0, "rock_cd": 0.5, "rock_range": 1000.0,
		"rock_windup": 0.10, "rock_active": 0.0, "rock_recovery": 0.12,
		"wall_size": Vector2(32, 96), "wall_life": 4.0, "wall_gap": 14.0, "wall_cd": 7.0,
		"wall_windup": 0.12, "wall_active": 0.0, "wall_recovery": 0.14,
	},
	&"blade": {  # Kılıç ustası — yakın, en hızlı, güçlü vuruşlar
		"name": "Kılıççı",
		"hp": 100, "run_speed": 380.0, "body_size": Vector2(22, 44),
		"combo_damage": [10, 10, 18], "combo_range": 60.0, "combo_hit_cd": 0.18, "combo_window": 0.5, "combo_arc_deg": 120.0,
		"combo_windup": 0.05, "combo_active": 0.06, "combo_recovery": 0.08,
		"lunge_damage": 28, "lunge_distance": 220.0, "lunge_time": 0.15, "lunge_cd": 5.0,
		"lunge_windup": 0.06, "lunge_recovery": 0.10,  # lunge_active yok: lunge_time kullanılır
	},
}


static func get_def(char_id: StringName) -> Dictionary:
	return DEFS[char_id]
