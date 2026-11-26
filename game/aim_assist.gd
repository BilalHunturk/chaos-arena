class_name AimAssist
extends RefCounted
## Dokunmatik (mobil) nişan yardımı: koni içi en uygun rakibe yumuşak yön düzeltmesi.
## Dash için ASLA kullanılmaz. Gizli (çalıdaki) veya duvar arkasındaki hedeflere yönelmez.

const CONE_NEUTRAL_DEG := 40.0  ## çubuk boştayken koni yarı-açısı (±40°)
const CONE_AIMED_DEG := 24.0    ## çubukla nişan alırken koni yarı-açısı (±24°)
const CONE_MANUAL_DEG := 8.0    ## özel yetenek sürükleyerek nişanda (±8°)
const BLEND_STRENGTH := 0.62    ## nişanı hedefe çevirme oranı (%62 — doğal, sert kilit değil)


## strength_mult: 0.0 (kapalı), 0.5 (düşük), 1.0 (standart).
static func adjust(world: World, attacker: Fighter, raw_aim: Vector2, is_aimed: bool, max_range: float, manual_drag := false, strength_mult := 1.0) -> Vector2:
	var base_dir := raw_aim.normalized() if raw_aim.length() > 0.1 else Vector2(attacker.facing, 0)
	if world == null or attacker == null or strength_mult <= 0.0:
		return base_dir

	var half_rad := deg_to_rad(CONE_MANUAL_DEG if manual_drag else (CONE_AIMED_DEG if is_aimed else CONE_NEUTRAL_DEG))
	var reach := max_range * 1.15
	var origin := attacker.center()
	var walls := Combat._enemy_wall_rects(world, attacker.team)

	var best_dir := Vector2.ZERO
	var best_score := INF
	for id in world.fighters:
		var e: Fighter = world.fighters[id]
		if not e.alive or e.team == attacker.team:
			continue
		# Çalıda gizli rakip görünme mesafesi dışındaysa nişan yardımı onu ele vermez!
		var d := e.center() - origin
		var dist := d.length()
		if dist < 1.0 or dist > reach:
			continue
		if e.stealthed and dist > Tuning.BRUSH_REVEAL_DIST:
			continue
		var dir := d / dist
		var ang := absf(base_dir.angle_to(dir))
		if ang > half_rad:
			continue
		if Combat._line_blocked(world, origin, e.center(), walls):
			continue
		# Açı farkı + mesafe ağırlıklı skor: oyuncunun baktığı yöne en yakın rakip seçilir.
		var score := (ang / maxf(half_rad, 0.01)) * 0.72 + (dist / reach) * 0.28
		if score < best_score:
			best_score = score
			best_dir = dir

	if best_dir == Vector2.ZERO:
		return base_dir
	var k := clampf(BLEND_STRENGTH * strength_mult, 0.0, 1.0)
	return base_dir.slerp(best_dir, k).normalized()
