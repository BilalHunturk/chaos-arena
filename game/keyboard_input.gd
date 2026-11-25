class_name KeyboardInput
extends RefCounted
## Klavye + fare girdisini InputFrame'e çevirir. Simülasyon _physics_process'te
## adımlandığı için örnekleme de orada yapılmalı (basma kenarları fizik karesine bağlı).
## Eylemler project.godot'ta değil, burada kodla kaydedilir (fiziksel tuşlar: Türkçe klavyede de çalışır).

const KEYS := {
	&"move_left": [KEY_A],
	&"move_right": [KEY_D],
	&"move_up": [KEY_W],
	&"move_down": [KEY_S],
	&"jump": [KEY_SPACE, KEY_W],
	&"dash": [KEY_SHIFT],
	&"special2": [KEY_Q, KEY_E],
}
const MOUSE := {
	&"attack": MOUSE_BUTTON_LEFT,
	&"special": MOUSE_BUTTON_RIGHT,
}


static func ensure_actions() -> void:
	for action in KEYS:
		_ensure(action)
		for key in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			_add_once(action, ev)
	for action in MOUSE:
		_ensure(action)
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE[action]
		_add_once(action, ev)


static func _ensure(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)


static func _add_once(action: StringName, ev: InputEvent) -> void:
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)


func sample(mouse_world: Vector2, fighter_center: Vector2) -> InputFrame:
	var f := InputFrame.new()
	f.move = Vector2(
		Input.get_axis(&"move_left", &"move_right"),
		Input.get_axis(&"move_up", &"move_down"))
	f.aim = (mouse_world - fighter_center).normalized()
	f.jump = Input.is_action_just_pressed(&"jump")
	f.dash = Input.is_action_just_pressed(&"dash")
	f.attack = Input.is_action_just_pressed(&"attack")
	f.special = Input.is_action_just_pressed(&"special")
	f.special2 = Input.is_action_just_pressed(&"special2")
	return f
