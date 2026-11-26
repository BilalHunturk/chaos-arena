class_name CharacterDefs
extends RefCounted
## Karakter başına sayılar ve özgün yetenek havuzları. Kimlikler: chain, earth, blade.
## Her karakter 2 aktif özel yetenek yuvasına (Özel 1 / Özel 2) 3 özgün yetenekten seçim yapabilir.

const IDS: Array[StringName] = [&"chain", &"earth", &"blade", &"archer"]

## Her karakterin seçilebilir özel yetenek havuzu (sıra: varsayılan Yuva 1, varsayılan Yuva 2, 3. seçenek).
const ABILITY_POOL := {
	&"chain": [&"hook", &"whirl", &"anchor"],
	&"earth": [&"wall", &"fissure", &"orbit"],
	&"blade": [&"lunge", &"crescent", &"echo"],
	&"archer": [&"volley", &"vault", &"caltrop"],
}

## Varsayılan yetenek dizilimi [Özel 1 (Sağ Tık), Özel 2 (Q/E)].
const DEFAULT_LOADOUT := {
	&"chain": [&"hook", &"whirl"],
	&"earth": [&"wall", &"fissure"],
	&"blade": [&"lunge", &"crescent"],
	&"archer": [&"volley", &"vault"],
}

## Yetenek metadata'sı (HUD, yetenek seçimi paneli ve bekleme anahtarları için).
const ABILITY_INFO := {
	&"hook": {"name": "Kanca", "cd_key": "hook_cd", "desc": "Rakibi çeker; duvara takılınca sapan gibi fırlatır (zıplayarak kır)."},
	&"whirl": {"name": "Zincir Girdabı", "cd_key": "whirl_cd", "desc": "Koşup zıplarken zinciri 360° çevirir; bitişte savurup iter."},
	&"anchor": {"name": "Mıhlı Çapa", "cd_key": "anchor_cd", "desc": "Rakibi 2,6 sn zincirle çapaya bağlar; dash atsa bile kaçamaz."},
	&"wall": {"name": "Taş Duvar", "cd_key": "wall_cd", "desc": "Kırılabilir duvar örer; kendi kayanla vurunca şarapnel patlar!"},
	&"fissure": {"name": "Yer Yarığı", "cd_key": "fissure_cd", "desc": "Havadaysan yere çakılır, iki yana taş dişleri yayıp havaya fırlatır."},
	&"orbit": {"name": "Taş Çemberi", "cd_key": "orbit_cd", "desc": "Etrafında dönen 3 taş; yaklaşana vurur ve rakip mermiyi engeller."},
	&"lunge": {"name": "Delici Atılma", "cd_key": "lunge_cd", "desc": "İçinden geçip kanatır, dash yeniler; bitirici kanamayı patlatır!"},
	&"crescent": {"name": "Hilal Süpürmesi", "cd_key": "crescent_cd", "desc": "Sıçramalı geniş 300° kesi; rakipleri biçer ve mermileri keser."},
	&"echo": {"name": "Yankı Kesisi", "cd_key": "echo_cd", "desc": "İleri kayıp kesik izi bırakır; 0,45 sn sonra tüm hat patlar."},
	&"volley": {"name": "Yaylım Ateşi", "cd_key": "volley_cd", "desc": "Yelpaze şeklinde 3 hızlı ok birden fırlatır."},
	&"vault": {"name": "Geri Sıçrama", "cd_key": "vault_cd", "desc": "Nişanın tersine akrobatik sıçrarken öne ağır itici ok atar."},
	&"caltrop": {"name": "Dikenli Tuzak", "cd_key": "caltrop_cd", "desc": "Yere dikenli tuzak bırakır; basan rakipler hasar alır ve yavaşlar."},
}

const DEFS := {
	&"chain": {  # Zincirli savaşçı — orta menzil, yüksek hareketlilik ve kalabalık kontrolü
		"name": "Zincirci",
		"hp": 100, "run_speed": 495.0, "body_size": Vector2(35, 84),
		# 3'lü zincir kombosu: daha hızlı, gövde temaslı ve geniş yaylı
		"swing_damage": [15, 18, 25], "swing_range": 210.0, "swing_arc_deg": 76.0, "swing3_arc_deg": 120.0,
		"swing_cd": 0.16, "swing_window": 0.55,
		"swing1_windup": 0.06, "swing1_active": 0.085, "swing1_recovery": 0.10,
		"swing2_windup": 0.05, "swing2_active": 0.085, "swing2_recovery": 0.10,
		"swing3_windup": 0.11, "swing3_active": 0.105, "swing3_recovery": 0.17,
		"swing1_root": 8.0 * Tuning.CHAR_SCALE, "swing2_root": 10.0 * Tuning.CHAR_SCALE, "swing3_root": 18.0 * Tuning.CHAR_SCALE,
		"swing3_knockback": 45.0 * Tuning.CHAR_SCALE,
		# Özel 1: Kanca
		"hook_speed": 1650.0 * Tuning.CHAR_SCALE, "hook_range": 820.0, "hook_cd": 3.2, "hook_pull_speed": 1100.0,
		"hook_damage": 8, "hook_max_pull_time": 0.9, "hook_stop_gap": 40.0 * Tuning.CHAR_SCALE, "hook_radius": 24.0,
		"hook_windup": 0.10, "hook_active": 0.0, "hook_recovery": 0.10,
		# Özel 2: Zincir Girdabı (hareketli 360° alan yeteneği)
		"whirl_damage": 9, "whirl_finisher_damage": 18, "whirl_radius": 168.0, "whirl_duration": 1.05,
		"whirl_tick": 0.21, "whirl_cd": 5.0, "whirl_move_mult": 0.88, "whirl_knockback": 55.0 * Tuning.CHAR_SCALE,
		"whirl_windup": 0.05, "whirl_active": 0.0, "whirl_recovery": 0.06,
		# Özel 3: Mıhlı Çapa (zincirle bağlama)
		"anchor_damage": 12, "anchor_speed": 1350.0 * Tuning.CHAR_SCALE, "anchor_range": 700.0, "anchor_radius": 22.0,
		"anchor_tether_radius": 175.0, "anchor_duration": 2.6, "anchor_cd": 5.5,
		"anchor_windup": 0.08, "anchor_active": 0.0, "anchor_recovery": 0.09,
	},
	&"earth": {  # Toprak büken — uzak/orta menzil, saha şekillendirme ve şarapnel sinerjisi
		"name": "Toprakçı",
		"hp": 90, "run_speed": 275.0 * Tuning.CHAR_SCALE, "body_size": Vector2(76, 84),
		"rock_damage": 22, "rock_speed": 1050.0 * Tuning.CHAR_SCALE, "rock_radius": 12.0 * Tuning.CHAR_SCALE,
		"rock_cd": 0.50, "rock_range": 1050.0 * Tuning.CHAR_SCALE,
		"rock_windup": 0.08, "rock_active": 0.0, "rock_recovery": 0.10, "rock_root": 0.0,
		# Özel 1: Taş Duvar (kırılabilir + kendi kayanla şarapnel patlatma)
		"wall_size": Vector2(32, 96) * Tuning.CHAR_SCALE, "wall_life": 4.5, "wall_hp": 65,
		"wall_gap": 14.0 * Tuning.CHAR_SCALE, "wall_cd": 6.0, "wall_shatter_damage": 18, "wall_pop_vel": 520.0,
		"wall_windup": 0.09, "wall_active": 0.0, "wall_recovery": 0.11, "wall_root": 0.0,
		# Özel 2: Yer Yarığı (havadan çakılma + iki yana taş dalgası)
		"fissure_damage": 24, "fissure_range": 340.0, "fissure_speed": 940.0, "fissure_height": 78.0,
		"fissure_launch": 600.0, "fissure_slam_speed": 1350.0, "fissure_cd": 4.8,
		"fissure_windup": 0.08, "fissure_active": 0.0, "fissure_recovery": 0.11, "fissure_root": 0.0,
		# Özel 3: Dönen Taş Çemberi
		"orbit_damage": 14, "orbit_count": 3, "orbit_radius": 98.0, "orbit_speed": 5.4,
		"orbit_duration": 4.5, "orbit_hit_cd": 0.38, "orbit_cd": 6.0,
		"orbit_windup": 0.07, "orbit_active": 0.0, "orbit_recovery": 0.08, "orbit_root": 0.0,
	},
	&"blade": {  # Kılıç ustası — en hızlı, keskin kombolar, kanama patlatma ve mermi kesme
		"name": "Kılıççı",
		"hp": 100, "run_speed": 330.0 * Tuning.CHAR_SCALE, "body_size": Vector2(38, 77),
		"combo_damage": [14, 16, 24], "combo_range": 74.0 * Tuning.CHAR_SCALE, "combo_hit_cd": 0.15,
		"combo_window": 0.55, "combo_arc_deg": 145.0,
		"combo1_windup": 0.035, "combo1_active": 0.07, "combo1_recovery": 0.065,
		"combo2_windup": 0.045, "combo2_active": 0.07, "combo2_recovery": 0.075,
		"combo3_windup": 0.075, "combo3_active": 0.08, "combo3_recovery": 0.14,
		"combo1_root": 14.0 * Tuning.CHAR_SCALE, "combo2_root": 16.0 * Tuning.CHAR_SCALE, "combo3_root": 26.0 * Tuning.CHAR_SCALE,
		"combo3_knockback": 38.0 * Tuning.CHAR_SCALE,
		# Özel 1: Delici Atılma + kanama patlatma sinerjisi
		"lunge_damage": 30, "lunge_distance": 235.0 * Tuning.CHAR_SCALE, "lunge_time": 0.14, "lunge_cd": 4.5,
		"lunge_windup": 0.05, "lunge_recovery": 0.09,
		"lunge_bleed_pct": 0.03, "lunge_bleed_interval": 1.0, "lunge_bleed_time": 5.0, "lunge_detonate_bonus": 10,
		# Özel 2: Hilal Süpürmesi (geniş alan + mermi kesme)
		"crescent_damage": 24, "crescent_radius": 172.0, "crescent_arc_deg": 300.0,
		"crescent_leap": 125.0 * Tuning.CHAR_SCALE, "crescent_knockback": 42.0 * Tuning.CHAR_SCALE, "crescent_cd": 4.2,
		"crescent_windup": 0.055, "crescent_active": 0.095, "crescent_recovery": 0.09,
		# Özel 3: Yankı Kesisi (ileri çizgi + gecikmeli patlama)
		"echo_damage": 12, "echo_burst_damage": 24, "echo_distance": 215.0 * Tuning.CHAR_SCALE,
		"echo_delay": 0.45, "echo_width": 48.0, "echo_cd": 5.2,
		"echo_windup": 0.05, "echo_active": 0.10, "echo_recovery": 0.08,
	},
	&"archer": {  # Kemankeş — çevik uzak menzil, ok yağmuru, geri sıçrama ve alan tuzağı
		"name": "Kemankeş",
		"hp": 88, "run_speed": 318.0 * Tuning.CHAR_SCALE, "body_size": Vector2(36, 78),
		# Temel saldırı: hızlı ok
		"arrow_damage": 19, "arrow_speed": 1480.0 * Tuning.CHAR_SCALE, "arrow_radius": 9.0,
		"arrow_cd": 0.40, "arrow_range": 1220.0 * Tuning.CHAR_SCALE,
		"arrow_windup": 0.06, "arrow_active": 0.0, "arrow_recovery": 0.08, "arrow_root": 0.0,
		# Özel 1: Yaylım Ateşi (3'lü ok yelpazesi)
		"volley_damage": 14, "volley_speed": 1420.0 * Tuning.CHAR_SCALE, "volley_radius": 8.0,
		"volley_range": 920.0 * Tuning.CHAR_SCALE, "volley_spread_deg": 11.0, "volley_cd": 4.4,
		"volley_windup": 0.08, "volley_active": 0.0, "volley_recovery": 0.10, "volley_root": 0.0,
		# Özel 2: Geri Sıçrama + Ağır Ok
		"vault_damage": 20, "vault_speed": 1550.0 * Tuning.CHAR_SCALE, "vault_radius": 11.0,
		"vault_range": 1000.0 * Tuning.CHAR_SCALE, "vault_leap_x": 560.0, "vault_leap_y": 440.0,
		"vault_knockback": 40.0 * Tuning.CHAR_SCALE, "vault_cd": 4.8,
		"vault_windup": 0.04, "vault_active": 0.0, "vault_recovery": 0.08, "vault_root": 0.0,
		# Özel 3: Dikenli Tuzak (yavaşlatan yer tuzağı)
		"caltrop_damage": 16, "caltrop_radius": 58.0, "caltrop_duration": 7.0,
		"caltrop_slow_time": 1.6, "caltrop_slow_mult": 0.55, "caltrop_cd": 5.5,
		"caltrop_windup": 0.05, "caltrop_active": 0.0, "caltrop_recovery": 0.07, "caltrop_root": 0.0,
	},
}


## Canlı tanımlar: DEFS'in değiştirilebilir kopyası. Dövüşçüler bu sözlükleri paylaşır;
## ayar paneli bir değeri değiştirince sahadaki herkes hemen etkilenir.
static var _live := {}


static func get_def(char_id: StringName) -> Dictionary:
	if _live.is_empty():
		_live = DEFS.duplicate(true)
	return _live[char_id]


static func default_loadout(char_id: StringName) -> Array[StringName]:
	var src: Array = DEFAULT_LOADOUT.get(char_id, [])
	var out: Array[StringName] = []
	for a in src:
		out.append(a as StringName)
	return out


static func ability_pool(char_id: StringName) -> Array[StringName]:
	var src: Array = ABILITY_POOL.get(char_id, [])
	var out: Array[StringName] = []
	for a in src:
		out.append(a as StringName)
	return out


static func ability_info(ability_id: StringName) -> Dictionary:
	return ABILITY_INFO.get(ability_id, {"name": String(ability_id), "cd_key": "%s_cd" % ability_id, "desc": ""})


static func ability_cooldown(def: Dictionary, ability_id: StringName) -> float:
	var key: String = ability_info(ability_id).get("cd_key", "%s_cd" % ability_id)
	return float(def.get(key, 4.0))


## Canlı tanımları koddaki varsayılanlara döndürür (aynı sözlükler yerinde güncellenir).
static func reset_live() -> void:
	for id in IDS:
		var live := get_def(id)
		var base: Dictionary = DEFS[id]
		for k in base:
			live[k] = base[k].duplicate() if base[k] is Array else base[k]
