class_name SpriteSet
extends RefCounted
## Çizimli karakterin kare kümesi (assets/characters/<id>/frames.json, tools/slice_sprites.py çıktısı).
## Kare eşlemesi saf ve statik (map_frame); dokular yalnızca örnekte yüklenir.

const ROOT := "res://assets/characters/"
const PHASE_ORDER := ["windup", "active", "recovery"]  ## 6 karelik saldırıda sırayla 0–1 / 2–3 / 4–5
const JUMP_RISE_FIRST := 1  ## zıplama karelerinden yükselişte kullanılan ilk kare
const JUMP_RISE_COUNT := 4  ## yükseliş kare sayısı (1–4)
const LOOP_ANIMS := ["idle", "run", "fall", "dash"]  ## u ile doğrudan kare seçilen döngü/akış klipleri

const SLASH_FRAMES := 4  ## kılıç izi kare sayısı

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
			frames.append({"texture": load(dir + String(e.file)) as Texture2D, "anchor": Vector2(a[0], a[1])})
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


## Klip adı + u → {"anim": String, "index": int}. counts: anim -> kare sayısı.
## idle/run/fall/dash doğrudan; jump yükselişte kare 1–4; <anim>_<windup|active|recovery> altı karenin 2'şerli
## dilimi; bilinmeyen ad idle'a düşer.
static func map_frame(clip_name: String, u: float, counts: Dictionary) -> Dictionary:
	u = clampf(u, 0.0, 1.0)
	for i in PHASE_ORDER.size():
		var suffix: String = "_" + PHASE_ORDER[i]
		if clip_name.ends_with(suffix):
			var base := clip_name.trim_suffix(suffix)
			if counts.has(base) and base not in LOOP_ANIMS and base != "jump":
				var per: int = maxi(floori(float(counts[base]) / PHASE_ORDER.size()), 1)
				return {"anim": base, "index": mini(i * per + mini(floori(u * per), per - 1), int(counts[base]) - 1)}
	if clip_name == "jump" and counts.has("jump"):
		var n: int = counts.jump
		return {"anim": "jump", "index": mini(JUMP_RISE_FIRST + mini(floori(u * JUMP_RISE_COUNT), JUMP_RISE_COUNT - 1), n - 1)}
	if clip_name in LOOP_ANIMS and counts.has(clip_name):
		var n: int = counts[clip_name]
		return {"anim": clip_name, "index": clampi(floori(u * n), 0, n - 1)}
	var idle_n: int = counts.get("idle", 1)
	return {"anim": "idle", "index": clampi(floori(u * idle_n), 0, idle_n - 1)}


## {"texture", "anchor", "anim", "index"}; anchor = dokuda ayak-orta noktası (piksel).
func frame_for(clip_name: String, u: float) -> Dictionary:
	var counts := {}
	for a in anims:
		counts[String(a)] = (anims[a] as Array).size()
	var m := map_frame(clip_name, u, counts)
	var e: Dictionary = (anims[StringName(m.anim)] as Array)[m.index]
	return {"texture": e.texture, "anchor": e.anchor, "anim": m.anim, "index": m.index}
