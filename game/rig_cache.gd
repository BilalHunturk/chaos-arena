class_name RigCache
extends RefCounted
## Görünüm önbelleği için saf yardımcı: önbellekteki kayıt {char_id, team, kind, rig_view}.
## kind: KIND_SPRITE (SpriteView, çizimli karakter) ya da KIND_RIG (RigView, silüet iskelet).

const KIND_SPRITE := &"sprite"
const KIND_RIG := &"rig"


## Karakterin görünüm türü: çizim kümesi varsa sprite, yoksa iskelet.
static func view_kind(char_id: StringName) -> StringName:
	return KIND_SPRITE if SpriteSet.exists(char_id) else KIND_RIG


## Karakter, takım ya da görünüm türü değiştiyse (ya da kayıt boşsa) görünüm yeniden kurulmalıdır.
static func needs_rebuild(cached: Dictionary, f: Fighter) -> bool:
	if cached.is_empty():
		return true
	if cached.get("char_id") != f.char_id or cached.get("team") != f.team:
		return true
	return cached.has("kind") and cached.kind != view_kind(f.char_id)
