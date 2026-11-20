extends TestCase
## RigCache: aynı id'ye karakter/takım değişince iskelet yeniden kurulur.


func test_rig_cache_rebuilds_on_char_change():
	var f := Fighter.new(1, 0, &"blade")
	var cached := {"char_id": &"blade", "team": 0, "rig_view": null}
	assert_true(not RigCache.needs_rebuild(cached, f), "aynı karakter ve takım")
	assert_true(RigCache.needs_rebuild(cached, Fighter.new(1, 0, &"chain")), "karakter değişti")
	assert_true(RigCache.needs_rebuild(cached, Fighter.new(1, 1, &"blade")), "takım değişti")
	assert_true(RigCache.needs_rebuild({}, f), "kayıt yok")


func test_rig_cache_rebuilds_on_view_kind_change():
	var f := Fighter.new(1, 0, &"blade")
	var cached := {"char_id": &"blade", "team": 0, "kind": RigCache.KIND_RIG}
	assert_true(RigCache.needs_rebuild(cached, f), "tür uyuşmuyor")
	cached.kind = RigCache.KIND_SPRITE
	assert_true(not RigCache.needs_rebuild(cached, f))
