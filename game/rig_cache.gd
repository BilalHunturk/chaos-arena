class_name RigCache
extends RefCounted
## RigView önbelleği için saf yardımcı: önbellekteki kayıt {char_id, team, rig_view}.


## Karakter veya takım değiştiyse (ya da kayıt boşsa) iskelet yeniden kurulmalıdır.
static func needs_rebuild(cached: Dictionary, f: Fighter) -> bool:
	if cached.is_empty():
		return true
	return cached.get("char_id") != f.char_id or cached.get("team") != f.team
