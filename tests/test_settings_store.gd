extends TestCase


func test_settings_store_defaults_roundtrip_and_clamps_malformed_values():
	var s := SettingsStore.new()
	assert_near(s.master_volume, 0.85, 0.001)
	assert_true(not s.dev_mode and s.show_minimap)

	s.apply_to_dict({
		"master_volume": -5.0, "screen_shake": 9.0, "touch_scale": 99.0,
		"touch_mode": 42, "aim_assist": 0.5, "dev_mode": true, "muted": true,
	})
	assert_near(s.master_volume, 0.0, 0.001, "alt sınır kırpıldı")
	assert_near(s.screen_shake, 1.0, 0.001, "üst sınır kırpıldı")
	assert_near(s.touch_scale, 1.15, 0.001, "buton ölçeği 0.85..1.15 aralığında")
	assert_eq(s.touch_mode, 0, "geçersiz mod varsayılana döndü")
	assert_true(s.dev_mode and s.muted)

	var tmp := "user://test_settings_tmp.json"
	s.save_to(tmp)
	var s2 := SettingsStore.new()
	s2.load_from(tmp)
	assert_true(s2.dev_mode and s2.muted)
	assert_near(s2.aim_assist, 0.5, 0.001)

	# Bozuk JSON dosyası çökmeden varsayılana döner
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	f.store_string("{bozuk_json!!!")
	f.close()
	var s3 := SettingsStore.new()
	s3.load_from(tmp)
	assert_near(s3.master_volume, 0.85, 0.001)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func test_settings_store_guards_null_wrong_types_nan_inf_and_reset():
	var s := SettingsStore.new()
	# Önce tüm alanları varsayılandan farklı değerlere çek ki bozuk veride sıfırlandığı doğrudan kanıtlansın
	s.apply_to_dict({
		"master_volume": 0.25,
		"muted": true,
		"fullscreen": true,
		"screen_shake": 0.3,
		"show_minimap": false,
		"touch_mode": 2,
		"aim_assist": 0.2,
		"touch_scale": 0.9,
		"dev_mode": true,
	})
	s.apply_to_dict({
		"master_volume": null,
		"muted": "evet",
		"fullscreen": 123,
		"screen_shake": NAN,
		"show_minimap": [],
		"touch_mode": "acik",
		"aim_assist": INF,
		"touch_scale": -INF,
		"dev_mode": {},
	})
	assert_near(s.master_volume, 0.85, 0.001, "null ses varsayılana döner")
	assert_true(not s.muted, "yanlış tip muted varsayılana döner")
	assert_true(not s.fullscreen, "yanlış tip fullscreen varsayılana döner")
	assert_near(s.screen_shake, 1.0, 0.001, "NaN sarsıntı varsayılana döner")
	assert_true(s.show_minimap, "yanlış tip minimap varsayılana döner")
	assert_eq(s.touch_mode, 0, "yanlış tip touch_mode varsayılana döner")
	assert_near(s.aim_assist, 1.0, 0.001, "INF aim_assist varsayılana döner")
	assert_near(s.touch_scale, 1.0, 0.001, "-INF touch_scale varsayılana döner")
	assert_true(not s.dev_mode, "yanlış tip dev_mode varsayılana döner")

	# JSON tam sayıları float olarak döner; touch_mode 1.0 ve 2.0 geçerli, devasa float (1e30) taşmadan varsayılana döner
	s.apply_to_dict({"touch_mode": 2.0, "touch_scale": 0.2, "dev_mode": true, "show_minimap": false})
	assert_eq(s.touch_mode, 2, "JSON float tam sayı touch_mode kabul edilir")
	assert_near(s.touch_scale, 0.85, 0.001, "touch_scale alt sınır 0.85")
	assert_true(s.dev_mode and not s.show_minimap)
	s.apply_to_dict({"touch_mode": 1e30})
	assert_eq(s.touch_mode, 0, "çok büyük float touch_mode taşmadan varsayılana döner")

	s.apply_audio_and_display()
	s.reset_defaults()
	assert_near(s.master_volume, 0.85, 0.001)
	assert_eq(s.touch_mode, 0)
	assert_near(s.touch_scale, 1.0, 0.001)
	assert_true(not s.dev_mode and s.show_minimap)
	var d := s.to_dict()
	assert_eq(d.size(), 9, "to_dict 9 ayar alanı içerir")


func test_world_view_shake_scale_multiplies_offset():
	var map := MapData.load_file("res://maps/arena_04.txt")
	var w := World.new(map)
	var interp := RenderInterp.new()
	interp.capture(w)
	var wv := WorldView.new()
	wv._ready()
	wv.setup(w, interp, 1)

	wv._kick = Vector2(10.0, 0.0)
	wv._trauma = 0.0
	wv.shake_scale = 0.0
	wv.advance(0.0)
	assert_vec_near(wv.shake_offset, Vector2.ZERO, 0.001, "shake_scale=0 iken sarsıntı sıfır")

	wv._kick = Vector2(10.0, 0.0)
	wv.shake_scale = 0.5
	wv.advance(0.0)
	assert_vec_near(wv.shake_offset, Vector2(5.0, 0.0), 0.001, "shake_scale=0.5 iken sarsıntı yarılanır")
	wv.free()


func test_touch_controls_scale_and_mode():
	var tc := TouchControls.new()
	tc._ready()
	tc.apply_mode(1)
	assert_true(tc.enabled, "mode=1 her zaman açık")
	tc.apply_mode(2)
	assert_true(not tc.enabled, "mode=2 her zaman kapalı")

	var vp := Vector2(1280.0, 720.0)
	tc.button_scale = 1.0
	tc._layout_buttons(vp)
	var base_attack_r: float = tc._buttons["attack"].radius
	var base_jump_off: Vector2 = tc._buttons["jump"].center - tc._buttons["attack"].center

	tc.button_scale = 1.15
	tc._layout_buttons(vp)
	var big_attack_r: float = tc._buttons["attack"].radius
	var big_jump_off: Vector2 = tc._buttons["jump"].center - tc._buttons["attack"].center
	assert_near(big_attack_r, base_attack_r * 1.15, 0.01, "buton yarıçapı button_scale ile ölçeklenir")
	assert_vec_near(big_jump_off, base_jump_off * 1.15, 0.1, "buton mesafesi button_scale ile ölçeklenir")
	tc.free()


func test_settings_ui_open_close_bind_and_reset():
	var tmp := "user://test_settings_ui_tmp.json"
	var store := SettingsStore.new()
	var changed_count := [0]
	store.changed.connect(func(): changed_count[0] += 1)

	var ui := SettingsUi.new()
	ui.save_path = tmp
	assert_eq(ui.layer, 24, "SettingsUi katmanı 24")
	assert_true(not ui.is_open(), "başlangıçta kapalı")
	ui.bind_store(store)
	ui.open()
	assert_true(ui.is_open(), "open sonrası açık")
	assert_eq(ui._tab_pages.size(), 3, "3 sekme mevcut")

	# Kontrol değişikliği depoyu günceller, kaydeder ve changed yayar
	ui._vol_slider.value = 0.4
	ui._vol_slider.value_changed.emit(0.4)
	assert_near(store.master_volume, 0.4, 0.01, "slider değişimi store'u günceller")
	assert_true(changed_count[0] >= 1, "değişim sonrası changed yayıldı")

	ui._touch_mode_opt.select(1)
	ui._touch_mode_opt.item_selected.emit(1)
	assert_eq(store.touch_mode, 1, "dokunmatik mod seçimi store'a işlenir")

	ui._dev_check.button_pressed = true
	assert_true(store.dev_mode, "geliştirici modu işareti store'a işlenir")

	var reloaded := SettingsStore.new()
	reloaded.load_from(tmp)
	assert_near(reloaded.master_volume, 0.4, 0.01, "değişiklik diske kaydedildi")
	assert_eq(reloaded.touch_mode, 1, "touch_mode diske kaydedildi")
	assert_true(reloaded.dev_mode, "dev_mode diske kaydedildi")

	# Varsayılana sıfırla
	ui._on_reset_pressed()
	assert_near(store.master_volume, 0.85, 0.001, "sıfırlama varsayılan sese döner")
	assert_eq(store.touch_mode, 0, "sıfırlama dokunmatik modu otomatiğe döner")
	assert_true(not store.dev_mode, "sıfırlama dev_mode'u kapatır")

	var closed_count := [0]
	ui.closed.connect(func(): closed_count[0] += 1)
	ui.close()
	assert_true(not ui.is_open(), "close sonrası kapalı")
	assert_eq(closed_count[0], 1, "closed sinyali bir kez yayılır")
	ui.close()
	assert_eq(closed_count[0], 1, "zaten kapalıyken tekrar sinyal yaymaz")
	ui.free()
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
