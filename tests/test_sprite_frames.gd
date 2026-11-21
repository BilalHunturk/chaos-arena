extends TestCase
## Kılıççı çizim kareleri (tools/slice_sprites.py çıktısı) eksiksiz ve kullanılabilir mi.

const DIR := "res://assets/characters/blade/"
const COUNTS := {"idle": 4, "run": 8, "jump": 8, "fall": 4, "dash": 4,
	"combo1": 12, "combo2": 12, "combo3": 12, "lunge": 12}


func _load_json() -> Dictionary:
	var f := FileAccess.open(DIR + "frames.json", FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


func test_frames_json_complete():
	var d := _load_json()
	assert_true(not d.is_empty(), "frames.json okunamadı")
	if d.is_empty():
		return
	assert_true(float(d.get("scale", 0.0)) > 0.0, "scale")
	var anims: Dictionary = d.get("anims", {})
	for anim in COUNTS:
		assert_true(anims.has(anim), "animasyon yok: %s" % anim)
		if not anims.has(anim):
			continue
		var frames: Array = anims[anim]
		assert_eq(frames.size(), COUNTS[anim], "%s kare sayısı" % anim)
		var size := Vector2i.ZERO
		for i in frames.size():
			var e: Dictionary = frames[i]
			var tex := load(DIR + String(e.get("file", ""))) as Texture2D
			assert_true(tex != null, "yüklenemedi: %s_%d" % [anim, i])
			if tex == null:
				continue
			var img := tex.get_image()
			assert_true(img.detect_alpha() != Image.ALPHA_NONE, "alfa yok: %s_%d" % [anim, i])
			assert_true(img.get_pixel(0, 0).a == 0.0, "köşe saydam: %s_%d" % [anim, i])
			if i == 0:
				size = img.get_size()
			assert_eq(img.get_size(), size, "%s karelerinin tuvali ortak" % anim)
			var a: Array = e["anchor"]
			assert_true(a[0] >= 0 and a[0] <= size.x and a[1] >= 0 and a[1] <= size.y, "çapa tuval içinde: %s_%d" % [anim, i])
	var idle := load(DIR + "idle_0.png") as Texture2D
	if idle != null:
		var h := idle.get_height()
		assert_true(h >= 90 and h <= 110, "bekleme yüksekliği 90-110: %d" % h)
