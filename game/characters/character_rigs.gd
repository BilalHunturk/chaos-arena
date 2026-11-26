class_name CharacterRigs
extends RefCounted
## Karakter kimliğinden iskelet. Önbellekli. Özgün iskeleti olmayan karakter yer tutucu iskelet alır.

const ATTACK_ANIMS := {
	&"blade": ["combo1", "combo2", "combo3", "lunge"],
	&"chain": ["swing", "hook"],
	&"earth": ["rock", "wall"],
	&"archer": ["arrow", "volley", "vault", "caltrop"],
}

static var _cache := {}


static func get_rig(char_id: StringName) -> RigDef:
	if not _cache.has(char_id):
		match char_id:
			&"blade":
				_cache[char_id] = BladeRig.build()
			&"chain":
				_cache[char_id] = ChainRig.build()
			&"earth":
				_cache[char_id] = EarthRig.build()
			&"archer":
				_cache[char_id] = ArcherRig.build()
			_:
				var anims: Array[String] = []
				anims.assign(ATTACK_ANIMS[char_id])
				_cache[char_id] = PlaceholderRig.build(CharacterDefs.get_def(char_id).body_size, anims)
	return _cache[char_id]
