class_name CombatTestCase
extends TestCase
## Saldırı testleri için ortak kurulum: 40x14 açık alan, zemin y=416.
## wall=true ise x=20 sütununda (640..672 px) 9-12. satırlarda duvar.

const FLOOR_Y := 13 * 32
const WALL_LEFT := 20 * 32
const WALL_RIGHT := 21 * 32

var S: float:  ## saldırı süre çarpanı: testlerde literal süreler bununla çarpılır
	get: return Tuning.ATTACK_TIME_SCALE

var w: World


func make_world(wall := false) -> World:
	var rows: Array[String] = []
	for y in 14:
		var row := ""
		for x in 40:
			var c := "."
			if y == 0 or y == 13 or x == 0 or x == 39:
				c = "#"
			elif wall and x == 20 and y >= 9:
				c = "#"
			elif y == 12 and x == 2:
				c = "b"
			elif y == 12 and x == 37:
				c = "r"
			row += c
		rows.append(row)
	w = World.new(MapData.from_text("\n".join(rows)))
	return w


func put(id: int, team: int, char_id: StringName, x: float, y := float(FLOOR_Y)) -> Fighter:
	var f := w.add_fighter(id, team, char_id)
	f.pos = Vector2(x, y)
	f.invuln = 0.0
	f.on_floor = true
	return f


## Doğrudan bir toprak duvarı ekler (team: duvarın sahibi takım).
func add_wall(team: int, rect: Rect2) -> void:
	w.walls.append({"id": w.new_entity_id(), "team": team, "rect": rect, "life": 4.0, "ignore_ids": []})


## Zemin + isteğe bağlı tek karo kalınlığında platform (satır, sütun aralığı).
func make_world_with_platform(row: int, col_from: int, col_to: int) -> World:
	var rows: Array[String] = []
	for y in 14:
		var line := ""
		for x in 40:
			var c := "."
			if y == 0 or y == 13 or x == 0 or x == 39:
				c = "#"
			elif y == row and x >= col_from and x <= col_to:
				c = "#"
			line += c
		rows.append(line)
	w = World.new(MapData.from_text("
".join(rows)))
	return w


func press(attack := false, special := false, aim := Vector2.ZERO, move := Vector2.ZERO, dash := false, special2 := false) -> InputFrame:
	var i := InputFrame.new()
	i.attack = attack
	i.special = special
	i.special2 = special2
	i.aim = aim
	i.move = move
	i.dash = dash
	return i


func run(seconds: float, inputs := {}) -> void:
	for i in ticks(seconds):
		w.step(inputs)
