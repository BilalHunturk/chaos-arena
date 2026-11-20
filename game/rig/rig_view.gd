class_name RigView
extends Node2D
## RigDef'i Node2D (kemik) + Polygon2D (parça) ağacı olarak gösterir.
## Konum = bone "pos" + poz "off", dönüş = poz "rot". facing = -1 → yatay ayna (scale.x = -1). Ölçek: unit_scale.

var rig: RigDef
var _bone_nodes := {}  ## StringName -> Node2D
var _bone_rest := {}  ## StringName -> Vector2
var _polys: Array = []  ## {"node": Polygon2D, "kind": String, "base": Color}
var _team := 0
var unit_scale := Tuning.CHAR_SCALE  ## iskelet ölçeksiz yerel uzayda; görüntüde bununla büyür (önizleme 1.0 verebilir)


func setup(p_rig: RigDef, team: int) -> void:
	for c in get_children():
		c.queue_free()
		remove_child(c)
	_bone_nodes.clear()
	_bone_rest.clear()
	_polys.clear()
	rig = p_rig
	_team = clampi(team, 0, Palette.TEAM_BODY.size() - 1)
	for b in rig.bones:
		var n := Node2D.new()
		n.name = str(b.name)
		n.position = b.pos
		n.z_index = b.z
		var parent: Node2D = self if b.parent == &"" else _bone_nodes[b.parent]
		parent.add_child(n)
		_bone_nodes[b.name] = n
		_bone_rest[b.name] = b.pos
	for p in rig.parts:
		var poly := Polygon2D.new()
		poly.polygon = p.points
		poly.z_index = p.z
		var base := _color_for(str(p.color))
		poly.color = base
		_bone_nodes[p.bone].add_child(poly)
		_polys.append({"node": poly, "kind": str(p.color), "base": base})


func _color_for(kind: String) -> Color:
	match kind:
		"body": return Palette.TEAM_BODY[_team]
		"accent": return Palette.TEAM_ACCENT[_team]
		_: return Palette.LIGHT


## pose: AnimClip.sample çıktısı. Poz'da olmayan kemik dinlenme konumuna döner.
func apply(pose: Dictionary, facing: int) -> void:
	scale = Vector2(-1.0 if facing < 0 else 1.0, 1.0) * unit_scale
	for n in _bone_nodes:
		var node: Node2D = _bone_nodes[n]
		if pose.has(n):
			node.position = _bone_rest[n] + pose[n].off
			node.rotation = pose[n].rot
		else:
			node.position = _bone_rest[n]
			node.rotation = 0.0


## k: 0..1; gövde ve vurgu renklerini Palette.FLASH'a doğru karıştırır.
func set_flash(k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	for e in _polys:
		var c: Color = e.base
		if e.kind != "light":
			c = c.lerp(Palette.FLASH, k)
		(e.node as Polygon2D).color = c


func bone_global_position(bone: StringName) -> Vector2:
	if not _bone_nodes.has(bone):
		return global_position
	return (_bone_nodes[bone] as Node2D).global_position
