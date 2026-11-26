class_name ArcherRig
extends RefCounted
## Kemankeş iskeleti: çevik okçu silüeti, sırtta sadak (okluk), başta tüylü kalpak ve elde kavisli Türk yayı.


static func build() -> RigDef:
	var def := CharacterDefs.get_def(&"archer")
	var anims: Array[String] = []
	anims.assign(CharacterRigs.ATTACK_ANIMS[&"archer"])
	var rig := PlaceholderRig.build(def.body_size, anims)
	var w: float = def.body_size.x
	var h: float = def.body_size.y
	var torso_len := h * 0.34
	var head_r := h * 0.11

	# Sırtta sadak (okluk) + ok uçları
	rig.parts.append({
		"bone": &"torso", "color": "accent", "z": -1,
		"points": PackedVector2Array([
			Vector2(-w * 0.45, -torso_len - 4.0),
			Vector2(-w * 0.18, -torso_len - 2.0),
			Vector2(-w * 0.32, -4.0),
			Vector2(-w * 0.56, -6.0),
		]),
	})
	# Tüylü kalpak sorgucu (baş üstü)
	rig.parts.append({
		"bone": &"head", "color": "accent", "z": 2,
		"points": PackedVector2Array([
			Vector2(-head_r * 0.9, -head_r * 1.9),
			Vector2(head_r * 0.7, -head_r * 2.2),
			Vector2(-head_r * 0.4, -head_r * 3.6),
			Vector2(-head_r * 1.6, -head_r * 2.8),
		]),
	})
	# Kavisli Osmanlı kompozit yayı (ön elde)
	rig.parts.append({
		"bone": &"hand", "color": "accent", "z": 2,
		"points": PackedVector2Array([
			Vector2(2.0, -22.0), Vector2(10.0, -10.0), Vector2(12.0, 0.0),
			Vector2(10.0, 10.0), Vector2(2.0, 22.0), Vector2(-1.0, 20.0),
			Vector2(6.0, 9.0), Vector2(8.0, 0.0), Vector2(6.0, -9.0), Vector2(-1.0, -20.0),
		]),
	})
	return rig
