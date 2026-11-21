class_name CharacterDefs
extends RefCounted
## Karakter başına sayılar. Karakterler özgündür; kimlikler: chain, earth, blade.

const IDS: Array[StringName] = [&"chain", &"earth", &"blade"]

const DEFS := {
	&"chain": {  # Zincirli savaşçı — orta/yakın menzil, kaçanı yakalar
		"name": "Zincirci",
		"hp": 100, "run_speed": 330.0 * Tuning.CHAR_SCALE, "body_size": Vector2(35, 84),
		# Vuruş alanı çizime uyarlı: topuz ≈ 200 px uzanır, −9°..+31° süpürür (+~20° pay)
		"swing_damage": 14, "swing_range": 114.0 * Tuning.CHAR_SCALE, "swing_arc_deg": 64.0, "swing_cd": 0.45,
		"swing_windup": 0.08, "swing_active": 0.08, "swing_recovery": 0.14,
		"swing_root": 20.0 * Tuning.CHAR_SCALE,  # vuruş evresinde nişan yönünde toplam öne kayma (px)
		"hook_speed": 1500.0 * Tuning.CHAR_SCALE, "hook_range": 330.0 * Tuning.CHAR_SCALE, "hook_cd": 5.0, "hook_pull_speed": 1100.0 * Tuning.CHAR_SCALE,
		"hook_damage": 5, "hook_max_pull_time": 0.4, "hook_stop_gap": 40.0 * Tuning.CHAR_SCALE, "hook_radius": 4.0 * Tuning.CHAR_SCALE,
		"hook_windup": 0.08, "hook_active": 0.0, "hook_recovery": 0.12,
	},
	&"earth": {  # Toprak büken — uzak menzil, bölge kontrolü
		"name": "Toprakçı",
		"hp": 85, "run_speed": 320.0 * Tuning.CHAR_SCALE, "body_size": Vector2(76, 84),
		"rock_damage": 16, "rock_speed": 900.0 * Tuning.CHAR_SCALE, "rock_radius": 10.0 * Tuning.CHAR_SCALE, "rock_cd": 0.5, "rock_range": 1000.0 * Tuning.CHAR_SCALE,
		"rock_windup": 0.10, "rock_active": 0.0, "rock_recovery": 0.12, "rock_root": 6.0 * Tuning.CHAR_SCALE,  # süre 0: tek adım
		"wall_size": Vector2(32, 96) * Tuning.CHAR_SCALE, "wall_life": 4.0, "wall_gap": 14.0 * Tuning.CHAR_SCALE, "wall_cd": 7.0,
		"wall_windup": 0.12, "wall_active": 0.0, "wall_recovery": 0.14, "wall_root": 6.0 * Tuning.CHAR_SCALE,
	},
	&"blade": {  # Kılıç ustası — yakın, en hızlı, güçlü vuruşlar
		"name": "Kılıççı",
		"hp": 100, "run_speed": 380.0 * Tuning.CHAR_SCALE, "body_size": Vector2(38, 77),  # 22×44 × 1,75 (38,5 → 38)
		"combo_damage": [10, 10, 18], "combo_range": 60.0 * Tuning.CHAR_SCALE, "combo_hit_cd": 0.18, "combo_window": 0.5, "combo_arc_deg": 120.0,
		# Vuruşa özgü evreler: 1 hızlı yatay, 2 yükselen, 3 ağır bitirici (en uzun toparlanma)
		"combo1_windup": 0.04, "combo1_active": 0.06, "combo1_recovery": 0.07,
		"combo2_windup": 0.05, "combo2_active": 0.06, "combo2_recovery": 0.08,
		"combo3_windup": 0.08, "combo3_active": 0.07, "combo3_recovery": 0.16,
		# Vuruş evresinde nişan yönünde toplam öne kayma (px; duvara dayanınca durur): 1-2 küçük, bitirici büyük
		"combo1_root": 10.0 * Tuning.CHAR_SCALE, "combo2_root": 10.0 * Tuning.CHAR_SCALE, "combo3_root": 20.0 * Tuning.CHAR_SCALE,
		"lunge_damage": 28, "lunge_distance": 220.0 * Tuning.CHAR_SCALE, "lunge_time": 0.15, "lunge_cd": 5.0,
		"lunge_windup": 0.06, "lunge_recovery": 0.10,  # lunge_active yok: lunge_time kullanılır
	},
}


static func get_def(char_id: StringName) -> Dictionary:
	return DEFS[char_id]
