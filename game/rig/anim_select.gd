class_name AnimSelect
extends RefCounted
## Dövüşçü durumundan {"name": klip adı, "u": 0..1 ilerleme} seçer. Ölü: name "".

const MOVE_THRESHOLD := 20.0  ## bu hızın üstü "run"
const IDLE_PERIOD := 1.2  ## bekleme döngüsü süresi (sn)
const DEFAULT_STRIDE := 90.0
const _ANIM_NAMES := {
	&"lunge": "lunge", &"crescent": "combo3", &"echo": "lunge",
	&"swing": "swing", &"hook": "hook", &"whirl": "swing", &"anchor": "hook",
	&"rock": "rock", &"wall": "wall", &"fissure": "wall", &"orbit": "wall",
}
const _PHASE_SUFFIX := {Combat.PHASE_WINDUP: "windup", Combat.PHASE_ACTIVE: "active", Combat.PHASE_RECOVERY: "recovery"}


const AIM_DEADZONE := 0.05  ## nişan x bileşeni bunun altındaysa yön facing'den alınır
const TICK_DT := 1.0 / Tuning.TICK_RATE


## Görsel bakış yönü: saldırı/atılma sürerken nişan yönü (sim facing'i hareket girdisinden gelir).
static func visual_facing(f: Fighter) -> int:
	if (f.attack_phase != Combat.PHASE_NONE or f.lunging) and absf(f.attack_aim.x) >= AIM_DEADZONE:
		return int(signf(f.attack_aim.x))
	return f.facing


## alpha: iki sim adımı arası ara değerleme (0..1); visual_x: ara değerlenmiş ayak x'i (NAN = sim konumu).
static func select(f: Fighter, time: float, alpha := 0.0, visual_x := NAN) -> Dictionary:
	if not f.alive:
		return {"name": "", "u": 0.0}
	if f.attack_phase != Combat.PHASE_NONE and f.attack_kind != &"":
		var anim: String
		if f.attack_kind == &"combo":
			anim = "combo%d" % (clampi(f.attack_step, 0, 2) + 1)
		else:
			anim = _ANIM_NAMES.get(f.attack_kind, str(f.attack_kind))
		var dur := Combat.phase_duration(f, f.attack_kind, f.attack_phase)
		var u := 1.0 if dur <= 0.0 else clampf((f.attack_t + alpha * TICK_DT) / dur, 0.0, 1.0)
		return {"name": "%s_%s" % [anim, _PHASE_SUFFIX[f.attack_phase]], "u": u}
	if f.dash_timer > 0.0 or f.pull_timer > 0.0 or f.lunge_timer > 0.0 or f.echo_timer > 0.0:
		var du := 0.5
		if f.dash_timer > 0.0:
			du = clampf(1.0 - f.dash_timer / Tuning.DASH_TIME, 0.0, 1.0)
		return {"name": "dash", "u": du}
	if not f.on_floor:
		if f.vel.y < 0.0:
			return {"name": "jump", "u": clampf(1.0 + f.vel.y / Tuning.JUMP_VELOCITY, 0.0, 1.0)}
		return {"name": "fall", "u": clampf(f.vel.y / Tuning.MAX_FALL, 0.0, 1.0)}
	if absf(f.vel.x) > MOVE_THRESHOLD:
		var stride := CharacterRigs.get_rig(f.char_id).run_stride * Tuning.CHAR_SCALE  # iskelet ölçeksiz; yol ölçekli
		if stride <= 0.0:
			stride = DEFAULT_STRIDE
		var x := f.pos.x if is_nan(visual_x) else visual_x
		return {"name": "run", "u": fmod(absf(x) / stride, 1.0)}
	return {"name": "idle", "u": fmod(maxf(time, 0.0) / IDLE_PERIOD, 1.0)}
