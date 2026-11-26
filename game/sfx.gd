class_name Sfx
extends Node2D
## Ses efektleri (yalnızca görüntü katmanı; simülasyon sesi bilmez). Her world.step'ten sonra olayları okur.
## Dosyalar assets/sfx/<ad>_<n>.wav (tools/gen_sfx.py üretir); her çalışta rastgele bir çeşit ve ±%3 perde seçilir.
## Sesler konumludur (AudioStreamPlayer2D): uzaktaki kavga kısık duyulur. M tuşu sesi kapatır/açar (main).

const DIR := "res://assets/sfx/"
const MAX_VARIANTS := 5
const POOL_SIZE := 24
const PITCH_JITTER := 0.03
const COMBO_PITCH_STEP := 1.06  ## kombonun her vuruşunda perde yarım ton kadar incelir
const MAX_DISTANCE := 2200.0  ## bu uzaklıktan ötesi duyulmaz (px)
## Ses başına seviye (dB). Vuruş sesleri en önde; savurma/dash arkada kalır.
const VOLUME := {
	"hit_light": -4.0, "hit_heavy": -1.0, "hit_kill": 0.0, "interrupt": -3.0,
	"swing_blade": -10.0, "swing_chain": -9.0, "throw_rock": -8.0, "hook_throw": -8.0, "wall_raise": -6.0,
	"dash": -12.0, "death": -5.0,
	"flag_pickup": -4.0, "flag_drop": -5.0, "flag_return": -6.0, "flag_capture": -2.0, "match_end": -2.0,
}
## Saldırı türü -> vuruş evresi başında çalan ses.
const ATTACK_SOUNDS := {
	&"combo": "swing_blade", &"lunge": "swing_blade", &"crescent": "swing_blade", &"echo": "swing_blade",
	&"swing": "swing_chain", &"hook": "hook_throw", &"whirl": "swing_chain", &"anchor": "hook_throw",
	&"rock": "throw_rock", &"wall": "wall_raise", &"fissure": "wall_raise", &"orbit": "wall_raise",
	&"arrow": "throw_rock", &"volley": "throw_rock", &"vault": "dash", &"caltrop": "wall_raise",
}
## Bayrak olayları kimin nerede olduğundan bağımsız duyulur (konumsuz, tam ses).
const GLOBAL_SOUNDS := ["flag_pickup", "flag_drop", "flag_return", "flag_capture", "match_end"]

var _streams := {}  ## ad -> Array[AudioStream]
var _pool: Array[AudioStreamPlayer2D] = []
var _global: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for sound in VOLUME:
		var list: Array[AudioStream] = []
		for i in MAX_VARIANTS:
			var path := "%s%s_%d.wav" % [DIR, sound, i]
			if ResourceLoader.exists(path):
				list.append(load(path))
		_streams[sound] = list
	for i in POOL_SIZE:
		var p := AudioStreamPlayer2D.new()
		p.max_distance = MAX_DISTANCE
		p.attenuation = 1.0
		add_child(p)
		_pool.append(p)
	for i in 4:
		var g := AudioStreamPlayer.new()
		add_child(g)
		_global.append(g)


## Bir sesi konumunda çalar. pitch: perde çarpanı (üstüne küçük rastgele sapma eklenir).
func play(sound: String, pos: Vector2, pitch := 1.0, extra_db := 0.0) -> void:
	var list: Array = _streams.get(sound, [])
	if list.is_empty():
		return
	var stream: AudioStream = list[_rng.randi() % list.size()]
	var vol: float = VOLUME.get(sound, 0.0) + extra_db
	var pt := pitch * (1.0 + _rng.randf_range(-PITCH_JITTER, PITCH_JITTER))
	if GLOBAL_SOUNDS.has(sound):
		var g := _global[_next % _global.size()]
		g.stream = stream
		g.volume_db = vol
		g.pitch_scale = pt
		g.play()
	else:
		var p := _pool[_next % _pool.size()]
		p.global_position = pos
		p.stream = stream
		p.volume_db = vol
		p.pitch_scale = pt
		p.play()
	_next += 1


## Her world.step'ten sonra çağrılır.
func consume_events(world: World) -> void:
	for e in world.events:
		match e.type:
			"hit":
				if e.kind == &"bleed":
					continue
				var src: Fighter = world.fighters.get(e.source)
				var step := src.attack_step if src != null and (e.kind == &"combo" or e.kind == &"swing") else 0
				play("hit_heavy" if e.heavy else "hit_light", e.pos, pow(COMBO_PITCH_STEP, step))
			"interrupt":
				play("interrupt", e.pos)
			"clash":
				play("interrupt", e.pos, 1.35, 2.0)
			"perfect_dodge":
				play("dash", e.pos, 1.55, 5.0)
			"bleed_detonate":
				play("hit_kill", e.pos, 1.15, 1.0)
			"deflect":
				play("interrupt", e.pos, 1.6, 0.0)
			"wall_shatter", "wall_break":
				play("wall_raise", e.pos, 1.35, 3.0)
			"barricade_break":
				play("wall_raise", e.pos, 0.82, 3.0)
			"portal":
				play("dash", e.to, 1.45, 3.0)
			"pickup_heal":
				play("flag_return", e.pos, 1.3, 0.0)
			"pickup_buff":
				play("flag_capture", Vector2.ZERO, 1.25, 0.0)
			"halftime":
				play("flag_capture", Vector2.ZERO, 1.12, 1.0)
			"fissure_slam":
				play("hit_heavy", e.pos, 0.72, 2.0)
			"echo_burst":
				play("hit_heavy", e.a.lerp(e.b, 0.5), 1.35, 1.0)
			"anchor_bind":
				play("hook_throw", e.pos, 0.82, 2.0)
			"slingshot":
				play("dash", e.pos, 1.25, 2.0)
			"death":
				var f: Fighter = world.fighters.get(e.target)
				var at := f.center() if f != null else Vector2.ZERO
				if e.source != -1:
					play("hit_kill", at)
				play("death", at)
			"attack":
				var a: Fighter = world.fighters.get(e.source)
				var sound: String = ATTACK_SOUNDS.get(e.kind, "")
				if a != null and sound != "":
					play(sound, a.center(), pow(COMBO_PITCH_STEP, a.attack_step))
			"dash":
				var d: Fighter = world.fighters.get(e.target)
				if d != null:
					play("dash", d.center(), 1.18 if d.has_ferman(&"flame_dash") else 1.0, 2.0 if d.has_ferman(&"flame_dash") else 0.0)
			"ferman_offer":
				play("flag_return", Vector2.ZERO, 1.38, 1.0)
			"zone_move":
				play("flag_pickup", Vector2.ZERO, 1.22, -1.0)
			"pickup":
				play("flag_pickup", Vector2.ZERO)
			"drop":
				play("flag_drop", Vector2.ZERO)
			"return":
				play("flag_return", Vector2.ZERO)
			"capture":
				play("flag_capture", Vector2.ZERO)
			"match_end":
				play("match_end", Vector2.ZERO)


func play_ferman_pick() -> void:
	play("flag_capture", Vector2.ZERO, 1.32, -1.0)
