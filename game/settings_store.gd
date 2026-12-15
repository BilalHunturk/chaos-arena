class_name SettingsStore
extends RefCounted
## Merkezi kalıcı ayar deposu (user://settings.json).
## Bozuk/eksik JSON ve geçersiz türleri çökmeden varsayılan değerlere çeker.

signal changed()

const DEFAULT_PATH := "user://settings.json"
const TOUCH_AUTO := 0
const TOUCH_ON := 1
const TOUCH_OFF := 2

const DEFAULT_MASTER_VOLUME := 0.85
const DEFAULT_MUTED := false
const DEFAULT_FULLSCREEN := false
const DEFAULT_SCREEN_SHAKE := 1.0
const DEFAULT_SHOW_MINIMAP := true
const DEFAULT_TOUCH_MODE := TOUCH_AUTO
const DEFAULT_AIM_ASSIST := 1.0
const DEFAULT_TOUCH_SCALE := 1.0
const DEFAULT_DEV_MODE := false
const MIN_TOUCH_SCALE := 0.85
const MAX_TOUCH_SCALE := 1.15

var master_volume: float = DEFAULT_MASTER_VOLUME
var muted: bool = DEFAULT_MUTED
var fullscreen: bool = DEFAULT_FULLSCREEN
var screen_shake: float = DEFAULT_SCREEN_SHAKE
var show_minimap: bool = DEFAULT_SHOW_MINIMAP
var touch_mode: int = DEFAULT_TOUCH_MODE
var aim_assist: float = DEFAULT_AIM_ASSIST
var touch_scale: float = DEFAULT_TOUCH_SCALE
var dev_mode: bool = DEFAULT_DEV_MODE


func reset_defaults() -> void:
	master_volume = DEFAULT_MASTER_VOLUME
	muted = DEFAULT_MUTED
	fullscreen = DEFAULT_FULLSCREEN
	screen_shake = DEFAULT_SCREEN_SHAKE
	show_minimap = DEFAULT_SHOW_MINIMAP
	touch_mode = DEFAULT_TOUCH_MODE
	aim_assist = DEFAULT_AIM_ASSIST
	touch_scale = DEFAULT_TOUCH_SCALE
	dev_mode = DEFAULT_DEV_MODE


func to_dict() -> Dictionary:
	return {
		"master_volume": master_volume,
		"muted": muted,
		"fullscreen": fullscreen,
		"screen_shake": screen_shake,
		"show_minimap": show_minimap,
		"touch_mode": touch_mode,
		"aim_assist": aim_assist,
		"touch_scale": touch_scale,
		"dev_mode": dev_mode,
	}


func apply_to_dict(d: Dictionary) -> void:
	if d.has("master_volume"):
		master_volume = _read_float(d["master_volume"], DEFAULT_MASTER_VOLUME, 0.0, 1.0)
	if d.has("muted"):
		muted = _read_bool(d["muted"], DEFAULT_MUTED)
	if d.has("fullscreen"):
		fullscreen = _read_bool(d["fullscreen"], DEFAULT_FULLSCREEN)
	if d.has("screen_shake"):
		screen_shake = _read_float(d["screen_shake"], DEFAULT_SCREEN_SHAKE, 0.0, 1.0)
	if d.has("show_minimap"):
		show_minimap = _read_bool(d["show_minimap"], DEFAULT_SHOW_MINIMAP)
	if d.has("touch_mode"):
		touch_mode = _read_touch_mode(d["touch_mode"])
	if d.has("aim_assist"):
		aim_assist = _read_float(d["aim_assist"], DEFAULT_AIM_ASSIST, 0.0, 1.0)
	if d.has("touch_scale"):
		touch_scale = _read_float(d["touch_scale"], DEFAULT_TOUCH_SCALE, MIN_TOUCH_SCALE, MAX_TOUCH_SCALE)
	if d.has("dev_mode"):
		dev_mode = _read_bool(d["dev_mode"], DEFAULT_DEV_MODE)


func load_from(path := DEFAULT_PATH) -> void:
	reset_defaults()
	if not FileAccess.file_exists(path):
		return
	var raw := FileAccess.get_file_as_string(path)
	if raw.strip_edges() == "":
		return
	var json := JSON.new()
	if json.parse(raw) != OK:
		return
	if json.data is Dictionary:
		apply_to_dict(json.data)


func save_to(path := DEFAULT_PATH) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(to_dict(), "\t"))
	f.close()


func apply_audio_and_display() -> void:
	if AudioServer.bus_count > 0:
		var vol := clampf(master_volume, 0.0, 1.0)
		var db := linear_to_db(vol) if vol > 0.0001 else -80.0
		AudioServer.set_bus_volume_db(0, db)
		AudioServer.set_bus_mute(0, muted)
	if DisplayServer.get_name() == "headless" or OS.has_feature("web") or OS.has_feature("mobile"):
		return
	var cur_mode := DisplayServer.window_get_mode()
	var is_fs := cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen and not is_fs:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fullscreen and is_fs:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


static func _read_float(v: Variant, fallback: float, lo: float, hi: float) -> float:
	if v is int or v is float:
		var fv := float(v)
		if not is_nan(fv) and not is_inf(fv):
			return clampf(fv, lo, hi)
	return fallback


static func _read_bool(v: Variant, fallback: bool) -> bool:
	return v if v is bool else fallback


static func _read_touch_mode(v: Variant) -> int:
	if v is int:
		return v if (v >= TOUCH_AUTO and v <= TOUCH_OFF) else DEFAULT_TOUCH_MODE
	if v is float and not is_nan(v) and not is_inf(v):
		if v >= float(TOUCH_AUTO) and v <= float(TOUCH_OFF):
			var iv := int(v)
			if float(iv) == v:
				return iv
	return DEFAULT_TOUCH_MODE
