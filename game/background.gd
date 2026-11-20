class_name Background
extends CanvasLayer
## Paralaks arka plan: düz katmanlı açık sıcak şekiller (gökyüzü, uzak sur/kubbe/minare
## silüeti, yakın bina katmanı). Özgün, kurgusal bir siluet; belirli bir şehri kopyalamaz.
## Katmanlar kameraya göre FAR_FACTOR / NEAR_FACTOR oranında kayar; hash ile sonsuz tekrarlanır.

const FAR_FACTOR := 0.2
const NEAR_FACTOR := 0.5
const FAR_PERIOD := 1400.0  ## uzak katman motifinin tekrar aralığı (piksel)
const NEAR_PERIOD := 1100.0
const FAR_BASE := 0.70  ## ufuk çizgisi (ekran yüksekliği oranı)
const NEAR_BASE := 0.88
const VERTICAL_SHIFT := 0.5  ## dikey kamera kaymasının paralaks oranına çarpanı

var camera: Camera2D
var _canvas := Control.new()


func _ready() -> void:
	layer = -10
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_bg)
	add_child(_canvas)


func _process(_delta: float) -> void:
	_canvas.queue_redraw()


func _draw_bg() -> void:
	var vp := _canvas.size
	# gökyüzü: iki bantlı yumuşak geçiş (düz katman)
	var bands := 8
	for i in bands:
		var c := Palette.SKY_TOP.lerp(Palette.SKY_BOTTOM, float(i) / (bands - 1))
		_canvas.draw_rect(Rect2(0, vp.y * i / bands, vp.x, vp.y / bands + 1.0), c)
	_canvas.draw_circle(Vector2(vp.x * 0.72, vp.y * 0.22), vp.y * 0.13, Palette.BG_SUN)
	var cam := camera.get_screen_center_position() if camera != null else Vector2.ZERO
	_draw_layer(vp, cam, FAR_FACTOR, FAR_PERIOD, FAR_BASE, Palette.BG_FAR, true)
	_draw_layer(vp, cam, NEAR_FACTOR, NEAR_PERIOD, NEAR_BASE, Palette.BG_NEAR, false)


## Bir katmanın görünen aralığındaki motifleri çizer; motif i'nin şekli i'den türer.
func _draw_layer(vp: Vector2, cam: Vector2, factor: float, period: float, base: float, color: Color, far: bool) -> void:
	var shift_x := cam.x * factor
	var base_y := vp.y * base - cam.y * factor * VERTICAL_SHIFT
	var first := floori((shift_x - period) / period)
	var last := ceili((shift_x + vp.x + period) / period)
	for i in range(first, last + 1):
		var ox := i * period - shift_x
		if far:
			_far_motif(ox, base_y, period, i, color, vp.y)
		else:
			_near_motif(ox, base_y, period, i, color, vp.y)


func _rnd(i: int, salt: int) -> float:  ## deterministik 0..1
	var h := (i * 73856093) ^ (salt * 19349663)
	return float(absi(h) % 1000) / 1000.0


## Uzak katman: sur, kule, kubbe, minare (geniş ve açık).
func _far_motif(ox: float, by: float, w: float, i: int, c: Color, vp_h: float) -> void:
	var cv := _canvas
	cv.draw_rect(Rect2(ox, by - 46.0, w + 1.0, vp_h), c)  # sur gövdesi
	for k in 14:  # sur dişleri
		cv.draw_rect(Rect2(ox + k * w / 14.0 + 6.0, by - 60.0, w / 14.0 - 12.0, 14.0), c)
	var tx := ox + w * (0.12 + 0.1 * _rnd(i, 1))
	cv.draw_rect(Rect2(tx, by - 150.0, 54.0, 110.0), c)  # kule
	cv.draw_colored_polygon(PackedVector2Array([Vector2(tx - 6, by - 150), Vector2(tx + 60, by - 150), Vector2(tx + 27, by - 196)]), c)
	var dx := ox + w * (0.42 + 0.08 * _rnd(i, 2))
	cv.draw_rect(Rect2(dx - 60.0, by - 110.0, 120.0, 70.0), c)  # kubbeli yapı
	cv.draw_circle(Vector2(dx, by - 110.0), 60.0, c)
	cv.draw_rect(Rect2(dx - 3.0, by - 196.0, 6.0, 26.0), c)
	var mx := ox + w * (0.78 + 0.08 * _rnd(i, 3))
	cv.draw_rect(Rect2(mx, by - 210.0, 14.0, 170.0), c)  # minare
	cv.draw_colored_polygon(PackedVector2Array([Vector2(mx - 3, by - 210), Vector2(mx + 17, by - 210), Vector2(mx + 7, by - 246)]), c)
	cv.draw_rect(Rect2(mx - 5.0, by - 160.0, 24.0, 6.0), c)


## Yakın katman: alçak, kutu biçimli evler, düz çatılar, kemerli kapılar (biraz daha koyu).
func _near_motif(ox: float, by: float, w: float, i: int, c: Color, vp_h: float) -> void:
	var cv := _canvas
	var x := ox
	var n := 0
	var arch := c.darkened(0.05)
	while x < ox + w:
		var bw := 90.0 + 80.0 * _rnd(i, 10 + n)
		var bh := 70.0 + 90.0 * _rnd(i, 40 + n)
		cv.draw_rect(Rect2(x, by - bh, bw, vp_h), c)
		cv.draw_rect(Rect2(x, by - bh, 3.0, vp_h), arch)  # bina arası derz
		if _rnd(i, 70 + n) > 0.5:  # çatı kemeri / kubbecik
			cv.draw_circle(Vector2(x + bw * 0.5, by - bh), bw * 0.28, c)
		cv.draw_rect(Rect2(x + bw * 0.5 - 7.0, by - 34.0, 14.0, 34.0), arch)  # kapı
		cv.draw_circle(Vector2(x + bw * 0.5, by - 34.0), 7.0, arch)
		x += bw
		n += 1
