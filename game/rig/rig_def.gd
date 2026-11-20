class_name RigDef
extends RefCounted
## Kesme-figür iskeleti: kemikler (ağaç), düz çokgen parçalar, klipler. Saf veri.
## Kemik: {"name", "parent" (&"" = kök), "pos" (ebeveyn pivotuna göre), "z"}
## Parça: {"bone", "points" (kemik yerel), "color": "body"|"accent"|"light", "z"}
## Kemik dizisinde ebeveyn, çocuklarından ÖNCE gelmelidir. Köken (0,0) = ayak ortası.

const BASE_CLIPS: Array[String] = ["idle", "run", "jump", "fall", "dash"]
const PHASES: Array[String] = ["windup", "active", "recovery"]

var bones: Array = []
var parts: Array = []
var clips: Dictionary = {}  ## StringName -> AnimClip
var body_size := Vector2(24, 44)
var attack_anims: Array[String] = []  ## bu karakterin saldırı adları (combo1, swing ...)
var run_stride := 90.0  ## koşu döngüsü başına yol (piksel)


## Klip adı; yoksa "idle".
func clip(clip_name: String) -> AnimClip:
	var n := StringName(clip_name)
	if clips.has(n):
		return clips[n]
	return clips.get(&"idle")


func required_clips() -> Array[String]:
	var req: Array[String] = BASE_CLIPS.duplicate()
	for a in attack_anims:
		for p in PHASES:
			req.append("%s_%s" % [a, p])
	return req


func validate() -> Array[String]:
	var errs: Array[String] = []
	var names := {}
	for b in bones:
		names[b.name] = true
	if not names.has(&"hand"):
		errs.append("zorunlu kemik yok: hand (silah eli)")
	for b in bones:
		if b.parent != &"" and not names.has(b.parent):
			errs.append("bilinmeyen ebeveyn: %s -> %s" % [b.name, b.parent])
	for i in parts.size():
		var p: Dictionary = parts[i]
		if not names.has(p.bone):
			errs.append("parça %d bilinmeyen kemik: %s" % [i, p.bone])
		if (p.points as PackedVector2Array).size() < 3:
			errs.append("parça %d boş/geçersiz çokgen" % i)
		if not (str(p.color) in ["body", "accent", "light"]):
			errs.append("parça %d bilinmeyen renk: %s" % [i, p.color])
	for c in required_clips():
		if not clips.has(StringName(c)):
			errs.append("eksik klip: %s" % c)
	for n in clips:
		var clip_def: AnimClip = clips[n]
		for k in clip_def.keys:
			for bn in k.pose:
				if not names.has(StringName(bn)):
					errs.append("klip %s bilinmeyen kemik: %s" % [n, bn])
	return errs
