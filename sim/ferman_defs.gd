class_name FermanDefs
extends RefCounted
## ROUNDS x Hades tarzı tur arası "Ferman Kartları" — her sayıdan sonra oyuncuya
## 3 özgün güçlendirme kartı sunulur; istatistikten çok oynanış fiilini değiştirir.

const IDS: Array[StringName] = [
	&"flame_dash", &"vampiric", &"double_dash", &"heavy_impact",
	&"quick_cd", &"iron_body", &"frost_edge", &"berserk",
]

const INFO := {
	&"flame_dash": {
		"name": "Alev İzi",
		"tag": "HAREKET",
		"color": "#fb923c",
		"desc": "Dash attığın hatta 1,6 sn yanan alev izi bırakır; geçen rakipleri yakar.",
	},
	&"vampiric": {
		"name": "Kan Emici",
		"tag": "HAYATTA KALMA",
		"color": "#f43f5e",
		"desc": "Yakın dövüş vuruşların verdiğin hasarın %30'u kadar can yeniler.",
	},
	&"double_dash": {
		"name": "Rüzgâr Adımı",
		"tag": "HAREKET",
		"color": "#38bdf8",
		"desc": "+1 ekstra Dash hakkı kazanırsın (art arda 2 kez dash!).",
	},
	&"heavy_impact": {
		"name": "Gök Gürlemesi",
		"tag": "SALDIRI",
		"color": "#facc15",
		"desc": "Tüm yakın saldırılar +%25 menzil ve +%20 hasar kazanır.",
	},
	&"quick_cd": {
		"name": "Sürat Fermanı",
		"tag": "YETENEK",
		"color": "#a78bfa",
		"desc": "Özel 1 ve Özel 2 bekleme süreleri %30 kısalır.",
	},
	&"iron_body": {
		"name": "Demir Zırh",
		"tag": "SAVUNMA",
		"color": "#94a3b8",
		"desc": "Azami canın +30 artar ve anında +30 can kazanırsın.",
	},
	&"frost_edge": {
		"name": "Ayaz Darbesi",
		"tag": "KONTROL",
		"color": "#67e8f9",
		"desc": "Vuruşların rakibi 0,6 sn boyunca %45 yavaşlatır.",
	},
	&"berserk": {
		"name": "Son Nefes",
		"tag": "RİSK",
		"color": "#ef4444",
		"desc": "Canın %40'ın altındayken +%35 hız ve +%35 hasar kazanırsın.",
	},
}


static func get_info(id: StringName) -> Dictionary:
	return INFO.get(id, {"name": String(id), "tag": "FERMAN", "color": "#fde047", "desc": ""})


## Sahip olunmayan fermanlardan deterministik olarak `count` adet kart çeker.
static func draw_choices(owned: Array[StringName], seed_val: int, count := 3) -> Array[StringName]:
	var pool: Array[StringName] = []
	for id in IDS:
		if not owned.has(id):
			pool.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var out: Array[StringName] = []
	for i in mini(count, pool.size()):
		out.append(pool[i])
	return out
