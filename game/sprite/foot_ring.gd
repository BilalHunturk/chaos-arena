class_name FootRing
extends Node2D
## Ayak altında ince takım rengi elips halka (tüm dövüşçülerde: takım okunurluğu). Köken = ayak ortası.

const RING_SEGMENTS := 28
const RING_Y_RATIO := 0.2  ## dikey yarıçap / yatay yarıçap
const RING_WIDTH := 2.0
const RING_ALPHA := 0.9
const FILL_ALPHA := 0.16
const MIN_RADIUS := 26.0

var team := 0
var radius_x := MIN_RADIUS


func setup(p_team: int, body_width: float) -> void:
	team = clampi(p_team, 0, Palette.TEAM_BODY.size() - 1)
	radius_x = maxf(body_width * 0.85, MIN_RADIUS)
	queue_redraw()


func _draw() -> void:
	var pts := PackedVector2Array()
	for i in RING_SEGMENTS + 1:
		var a := TAU * float(i) / RING_SEGMENTS
		pts.append(Vector2(cos(a) * radius_x, sin(a) * radius_x * RING_Y_RATIO))
	var c := Palette.TEAM_BODY[team]
	var fill := c
	fill.a = FILL_ALPHA
	draw_colored_polygon(pts, fill)
	c.a = RING_ALPHA
	draw_polyline(pts, c, RING_WIDTH)
