class_name CharacterRigs
extends RefCounted
## Karakter kimliğinden iskelet. Önbellekli. Task 6-8 karakter başına özgün iskeletle değiştirir.

const ATTACK_ANIMS := {
	&"blade": ["combo1", "combo2", "combo3", "lunge"],
	&"chain": ["swing", "hook"],
	&"earth": ["rock", "wall"],
}

static var _cache := {}


static func get_rig(char_id: StringName) -> RigDef:
	if not _cache.has(char_id):
		var anims: Array[String] = []
		anims.assign(ATTACK_ANIMS[char_id])
		_cache[char_id] = PlaceholderRig.build(CharacterDefs.get_def(char_id).body_size, anims)
	return _cache[char_id]
