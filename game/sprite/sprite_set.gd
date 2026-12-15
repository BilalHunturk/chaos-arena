class_name SpriteSet
extends RefCounted
## Çizimli karakterin kare kümesi (assets/characters/<id>/frames.json, tools/slice_sprites.py çıktısı).
## Kare eşlemesi saf ve statik (map_frame); dokular yalnızca örnekte yüklenir.

const ROOT := "res://assets/characters/"
const PHASE_ORDER := ["windup", "active", "recovery"]  ## 12 karelik saldırıda sırayla 0–3 / 4–7 / 8–11
const JUMP_RISE_FIRST := 1  ## zıplama karelerinden yükselişte kullanılan ilk kare
const JUMP_RISE_COUNT := 4  ## yükseliş kare sayısı (1–4)
const LOOP_ANIMS := ["idle", "run", "fall", "dash"]  ## u ile doğrudan kare seçilen döngü/akış klipleri

const SLASH_FRAMES := 4  ## kılıç izi kare sayısı

## Saldırı evresi içinde doğrusal olmayan kare süreleri: anim -> evre -> [[kare, ağırlık], ...] (ağırlıklar evre süresinin
## oranı, toplam 1). 12 kare: 0–3 hazırlık, 4–7 vuruş, 8–11 toparlanma. Hazırlık son (anahtar) pozda durur, vuruşta bulanık
## (smear) kare en kısa, temas pozu en uzun; toparlanma yavaşlayarak durulur. "default" tablosu listelenmeyen saldırılara
## uygulanır. Sim'de değil: yalnızca görüntü; evre süreleri sim'den gelir.
const ATTACK_FRAMES := 12  ## saldırı kare sayısı (evre başına 4)
const TIMING := {
	"default": {
		"windup": [[0, 0.18], [1, 0.2], [2, 0.22], [3, 0.4]],
		"active": [[4, 0.2], [5, 0.1], [6, 0.4], [7, 0.3]],
		"recovery": [[8, 0.18], [9, 0.2], [10, 0.24], [11, 0.38]],
	},
	"combo3": {  # tepeden ağır savurma: tepe pozu biraz daha uzun tutulur
		"windup": [[0, 0.14], [1, 0.16], [2, 0.2], [3, 0.5]],
	},
	# Okçu: ok atışlarında vuruş evresi 0 sn (ok o adımda çıkar), 4–7 bırakma kareleri hiç görünmezdi. Toparlanma
	# bırakma pozuyla başlar (yayın titrediği kare en uzun), sonra yay indirilir.
	"arrow": {
		"recovery": [[4, 0.22], [5, 0.14], [6, 0.12], [7, 0.1], [8, 0.1], [9, 0.1], [10, 0.1], [11, 0.12]],
	},
	"volley": {
		"recovery": [[4, 0.22], [5, 0.14], [6, 0.12], [7, 0.1], [8, 0.1], [9, 0.1], [10, 0.1], [11, 0.12]],
	},
	# geri sıçrama: toparlanma havada geçer; iniş kareleri (8–11) gösterilmez, sonrasını düşme/iniş klipleri alır
	"vault": {
		"recovery": [[4, 0.2], [5, 0.35], [6, 0.25], [7, 0.2]],
	},
	"caltrop": {
		"recovery": [[4, 0.25], [5, 0.2], [6, 0.15], [7, 0.1], [9, 0.15], [11, 0.15]],
	},
}

static var _cache := {}

var char_id: StringName
var anims := {}  ## anim -> Array[{texture: Texture2D, anchor: Vector2}]
var fx := {}  ## efekt adı -> Array[{texture, anchor}] (çapa = savurmanın başladığı uç)
var _fx_length := {}  ## efekt adı -> tam efektin tuval içindeki uzunluğu (piksel)


static func exists(id: StringName) -> bool:
	return (_cache.has(id) and _cache[id] != null) or FileAccess.file_exists("%s%s/frames.json" % [ROOT, id])


## Karakterin kare kümesi; çizimi yoksa null. Önbellekli.
static func for_char(id: StringName) -> SpriteSet:
	if not _cache.has(id):
		_cache[id] = _load(id)
	return _cache[id]


static func _load(id: StringName) -> SpriteSet:
	var dir := "%s%s/" % [ROOT, id]
	var f := FileAccess.open(dir + "frames.json", FileAccess.READ)
	if f == null:
		return null
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary) or not d.has("anims"):
		return null
	var ss := SpriteSet.new()
	ss.char_id = id
	for anim in d.anims:
		var frames: Array = []
		for e in d.anims[anim]:
			var a: Array = e.anchor
			var h: Array = e.get("hand", [])  # isteğe bağlı: elin dokudaki konumu (zincir buradan çıkar)
			frames.append({"texture": load(dir + String(e.file)) as Texture2D, "anchor": Vector2(a[0], a[1]),
				"hand": Vector2(h[0], h[1]) if h.size() == 2 else Vector2.INF})
		ss.anims[StringName(anim)] = frames
	var fxd: Dictionary = d.get("fx", {})
	for name in fxd:
		if not (fxd[name] is Array):
			continue
		var frames: Array = []
		for e in fxd[name]:
			var a: Array = e.anchor
			frames.append({"texture": load(dir + String(e.file)) as Texture2D, "anchor": Vector2(a[0], a[1])})
		ss.fx[StringName(name)] = frames
		ss._fx_length[StringName(name)] = float(fxd.get(String(name) + "_length", 0.0))
	return ss


## Efektin tam uzunluğu (piksel); yoksa 0.
func fx_length(name: StringName) -> float:
	return _fx_length.get(name, 0.0)


## Efekt ilerlemesi k (0..1) -> kare indeksi.
static func fx_frame_index(k: float, count: int) -> int:
	return clampi(floori(k * count), 0, count - 1)


## Evre içi u (0..1) → kare indeksi, TIMING tablosuna göre (u arttıkça indeks azalmaz). count: o animasyonun kare sayısı;
## tabloda sığmayan kare varsa ya da evre bilinmiyorsa eşit dilimlere düşer. phase: "windup" | "active" | "recovery".
static func frame_index(anim: String, phase: String, u: float, count := ATTACK_FRAMES) -> int:
	u = clampf(u, 0.0, 1.0)
	var pi := PHASE_ORDER.find(phase)
	var table: Dictionary = TIMING.get(anim, {})
	var seq: Array = table.get(phase, TIMING.default.get(phase, []))
	var ok := pi >= 0 and not seq.is_empty() and count == ATTACK_FRAMES
	if ok:
		for e in seq:
			if int(e[0]) >= count:
				ok = false
	if not ok:  # eşit dilim: kare sayısı / 3'er
		var per: int = maxi(floori(float(count) / PHASE_ORDER.size()), 1)
		return mini(maxi(pi, 0) * per + mini(floori(u * per), per - 1), count - 1)
	var acc := 0.0
	for e in seq:
		acc += float(e[1])
		if u < acc - 0.000001:
			return int(e[0])
	return int((seq[-1] as Array)[0])


## Klip adı + u → {"anim": String, "index": int}. counts: anim -> kare sayısı.
## idle/run/fall/dash doğrudan; jump yükselişte kare 1–4; <anim>_<windup|active|recovery> 12 karenin 4'erli
## dilimi (TIMING); bilinmeyen ad idle'a düşer.
static func map_frame(clip_name: String, u: float, counts: Dictionary) -> Dictionary:
	u = clampf(u, 0.0, 1.0)
	for i in PHASE_ORDER.size():
		var suffix: String = "_" + PHASE_ORDER[i]
		if clip_name.ends_with(suffix):
			var base := clip_name.trim_suffix(suffix)
			if counts.has(base) and base not in LOOP_ANIMS and base != "jump":
				return {"anim": base, "index": frame_index(base, PHASE_ORDER[i], u, int(counts[base]))}
	if clip_name == "jump" and counts.has("jump"):
		var n: int = counts.jump
		return {"anim": "jump", "index": mini(JUMP_RISE_FIRST + mini(floori(u * JUMP_RISE_COUNT), JUMP_RISE_COUNT - 1), n - 1)}
	if clip_name in LOOP_ANIMS and counts.has(clip_name):
		var n: int = counts[clip_name]
		return {"anim": clip_name, "index": clampi(floori(u * n), 0, n - 1)}
	var idle_n: int = counts.get("idle", 1)
	return {"anim": "idle", "index": clampi(floori(u * idle_n), 0, idle_n - 1)}


## {"texture", "anchor", "hand" (yoksa Vector2.INF), "anim", "index"}; anchor = dokuda ayak-orta noktası (piksel).
func frame_for(clip_name: String, u: float) -> Dictionary:
	var counts := {}
	for a in anims:
		counts[String(a)] = (anims[a] as Array).size()
	var m := map_frame(clip_name, u, counts)
	var e: Dictionary = (anims[StringName(m.anim)] as Array)[m.index]
	return {"texture": e.texture, "anchor": e.anchor, "hand": e.hand, "anim": m.anim, "index": m.index}
