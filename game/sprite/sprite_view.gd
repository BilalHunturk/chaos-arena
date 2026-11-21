class_name SpriteView
extends Node2D
## Çizimli karakter görüntüsü: Sprite2D (şal renk shader'lı) + ayak halkası. Köken = ayak ortası.
## RigView ile aynı arayüz: setup / apply / set_flash / bone_global_position.

const SHADER := preload("res://game/sprite/team_scarf.gdshader")
const FALL_LOOP_FPS := 10.0  ## düşüş döngüsünün kare hızı (kare/sn)
const HAND_FORWARD := 14.0  ## gövde ön kenarından kılıç eline yatay uzaklık
const HAND_HEIGHT := 0.62  ## kılıç eli yüksekliği (gövde yüksekliği oranı, ayaktan)
const RING_Z := -5

var sprite_set: SpriteSet
var facing := 1
var _team := 0
var _body: Node2D  ## yatay ayna burada (köken = ayak); Sprite2D çocuğu
var _sprite: Sprite2D
var _ring: FootRing
var _material: ShaderMaterial
var _body_size := Vector2(38, 77)
var _frame := {}


func setup(p_set: SpriteSet, team: int) -> void:
	for c in get_children():
		c.queue_free()
		remove_child(c)
	sprite_set = p_set
	_team = clampi(team, 0, Palette.TEAM_SCARF.size() - 1)
	_body_size = CharacterDefs.get_def(p_set.char_id).body_size
	_ring = FootRing.new()
	_ring.z_index = RING_Z
	_ring.setup(_team, _body_size.x)
	add_child(_ring)
	_body = Node2D.new()
	add_child(_body)
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("team_color", Palette.TEAM_SCARF[_team])
	_material.set_shader_parameter("flash_color", Palette.FLASH)
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sprite.material = _material
	_body.add_child(_sprite)
	apply("idle", 0.0, 1)


func apply(clip_name: String, u: float, p_facing: int) -> void:
	facing = -1 if p_facing < 0 else 1
	if clip_name == "fall":  # düşüşte u hıza bağlı; kare döngüsü zamanla
		u = fposmod(Time.get_ticks_msec() * 0.001 * FALL_LOOP_FPS / 4.0, 1.0)
	_frame = sprite_set.frame_for(clip_name, u)
	_sprite.texture = _frame.texture
	_sprite.offset = -(_frame.anchor as Vector2)
	_body.scale.x = float(facing)


## k: 0..1; şal dahil tüm çizimi Palette.FLASH'a doğru karıştırır.
func set_flash(k: float) -> void:
	_material.set_shader_parameter("flash", clampf(k, 0.0, 1.0))


## Yaklaşık kılıç eli: gövdenin önü, göğüs hizası (bakış yönüne göre ayna).
func bone_global_position(bone: StringName) -> Vector2:
	if bone != &"hand":
		return global_position
	return to_global(Vector2(facing * (_body_size.x * 0.5 + HAND_FORWARD), -_body_size.y * HAND_HEIGHT))


## Elin şu anki karedeki genel konumu (karede "hand" verisi varsa çizimden, yoksa yaklaşık bone_global_position).
func hand_point() -> Vector2:
	if not _frame.is_empty() and (_frame.hand as Vector2).is_finite():
		return _body.to_global((_frame.hand as Vector2) - (_frame.anchor as Vector2))
	return bone_global_position(&"hand")


## Şu anki karenin genel dönüşümü (ayna dahil) ve dokusu; ölüm/iz kopyaları için.
func current_copy() -> Dictionary:
	if _frame.is_empty():
		return {}
	return {"texture": _frame.texture, "offset": -(_frame.anchor as Vector2),
		"xf": _body.get_global_transform(), "scarf": Palette.TEAM_SCARF[_team]}


## Ayaktan başın üstüne şu anki karenin yüksekliği (piksel).
func visual_height() -> float:
	if _frame.is_empty():
		return _body_size.y
	return (_frame.anchor as Vector2).y


func body_size() -> Vector2:
	return _body_size
