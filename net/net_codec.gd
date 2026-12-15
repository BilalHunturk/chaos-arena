class_name NetCodec
extends RefCounted
## Sunucu-istemci paket serileştirme: kompakt InputFrame ve World durum paketi (snapshot).
## Tüm paketler Godot'un var_to_bytes / bytes_to_var (nesnesiz) biçimiyle WebSocket üzerinden gider.

const FLAG_JUMP := 1
const FLAG_DASH := 2
const FLAG_ATTACK := 4
const FLAG_SPECIAL := 8
const FLAG_SPECIAL2 := 16


## Tam durum paketine girmeyen Fighter alanları: kimlik (satırda ayrıca var), sabit tanım ve hesaplanan özellikler.
const FULL_EXCLUDE := ["id", "team", "char_id", "def", "dash_ready", "buffer_special"]
static var _full_fields: PackedStringArray = []


## Dövüşçünün tüm betik alanlarının adları (sabit sıra; sunucu ve istemci aynı sürüm olduğundan eşleşir).
static func full_fields() -> PackedStringArray:
	if _full_fields.is_empty():
		var probe := Fighter.new(0, 0, CharacterDefs.IDS[0])
		for p in probe.get_property_list():
			if (int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0 or FULL_EXCLUDE.has(p.name):
				continue
			if typeof(probe.get(p.name)) == TYPE_OBJECT:
				continue
			_full_fields.append(p.name)
	return _full_fields


## Yerel tahminin sunucuyla aynı yerden devam edebilmesi için dövüşçünün eksiksiz durumu (yalnızca sahibine gider).
static func full_state(f: Fighter) -> Array:
	var out: Array = []
	for name in full_fields():
		var v: Variant = f.get(name)
		out.append(v.duplicate() if (v is Array or v is Dictionary) else v)
	return out


static func apply_full_state(f: Fighter, values: Array) -> void:
	var names := full_fields()
	if values.size() != names.size():
		return  # farklı sürüm: sıkıştırılmış satırla yetin
	for i in names.size():
		var v: Variant = values[i]
		if v is Array:
			var cur: Array = f.get(names[i])
			cur.clear()
			cur.append_array(v)
		else:
			f.set(names[i], v)


static func encode(msg: Dictionary) -> PackedByteArray:
	return var_to_bytes(msg)


static func decode(bytes: PackedByteArray) -> Dictionary:
	var v: Variant = bytes_to_var(bytes)
	return v if v is Dictionary else {}


static func pack_input(seq: int, f: InputFrame) -> Array:
	var bits := 0
	if f.jump: bits |= FLAG_JUMP
	if f.dash: bits |= FLAG_DASH
	if f.attack: bits |= FLAG_ATTACK
	if f.special: bits |= FLAG_SPECIAL
	if f.special2: bits |= FLAG_SPECIAL2
	return [seq, snappedf(f.move.x, 0.01), snappedf(f.move.y, 0.01), snappedf(f.aim.x, 0.01), snappedf(f.aim.y, 0.01), bits]


static func unpack_input(arr: Array) -> InputFrame:
	var f := InputFrame.new()
	if arr.size() < 6:
		return f
	f.move = Vector2(float(arr[1]), float(arr[2]))
	f.aim = Vector2(float(arr[3]), float(arr[4]))
	var bits := int(arr[5])
	f.jump = (bits & FLAG_JUMP) != 0
	f.dash = (bits & FLAG_DASH) != 0
	f.attack = (bits & FLAG_ATTACK) != 0
	f.special = (bits & FLAG_SPECIAL) != 0
	f.special2 = (bits & FLAG_SPECIAL2) != 0
	return f


## Sunucudaki World durumunu istemcilere gönderilecek kompakt sözlüğe paketler.
static func pack_world(w: World, events: Array, acks: Dictionary) -> Dictionary:
	var fighters_arr: Array = []
	var ids := w.fighters.keys()
	ids.sort()
	for id in ids:
		var f: Fighter = w.fighters[id]
		fighters_arr.append([
			f.id, f.team, String(f.char_id), String(f.special1_id), String(f.special2_id),
			f.pos, f.vel, f.facing, f.hp, f.alive, f.respawn_timer,
			f.on_floor, f.jumps_left, f.dash_charges, f.dash_cd, f.dash_timer, f.dash_dir,
			f.invuln, f.carrying, f.stealthed, f.buff_timer, f.portal_cd,
			String(f.attack_kind), f.attack_phase, f.attack_t, f.attack_step, f.attack_aim,
			f.attack_cd, f.special_cd, f.special2_cd, f.hitstop, f.slow_timer, f.bleed_time,
			f.lunging, f.lunge_timer, f.whirl_timer, f.tether_timer, f.tether_pos, f.tether_radius,
			f.orbit_timer, f.orbit_angle, f.slamming, f.echo_timer, f.pull_timer, String(f.pull_kind),
			f.fermans.map(func(x): return String(x)), f.swap_window,
		])

	var projs: Array = []
	for p in w.projectiles:
		projs.append([p.id, p.kind, p.owner_id, p.team, p.pos, p.vel, p.radius])

	var walls_arr: Array = []
	for wall in w.walls:
		walls_arr.append([wall.id, wall.team, wall.rect, wall.life, wall.get("hp", 65), wall.get("max_hp", 65)])

	var barrs: Array = []
	for b in w.barricades:
		barrs.append([b.hp, b.respawn_timer])

	var pks: Array = []
	for pk in w.pickups:
		pks.append(pk.respawn_timer)

	var haz: Array = []
	for h in w.hazards:
		if h.kind == "fissure":
			haz.append(["fissure", h.team, h.pos, h.dir, h.height])
		elif h.kind == "echo_line":
			haz.append(["echo_line", h.team, h.a, h.b, h.timer, h.max_timer])
		elif h.kind == "flame_trail":
			haz.append(["flame_trail", h.team, h.a, h.b, h.timer, h.max_timer])
		elif h.kind == "caltrop":
			haz.append(["caltrop", h.team, h.pos, h.radius, h.timer, h.max_timer])

	var flags_arr: Array = []
	for fl in w.ctf.flags:
		flags_arr.append([fl.team, fl.state, fl.pos, fl.carrier_id, fl.drop_timer])

	return {
		"t": "snap",
		"tick": w.tick,
		"cd": w.countdown_timer,
		"acks": acks.duplicate(),
		"f": fighters_arr,
		"p": projs,
		"w": walls_arr,
		"b": barrs,
		"k": pks,
		"h": haz,
		"ctf": [
			w.ctf.score.duplicate(), w.ctf.time_left, w.ctf.half, w.ctf.sides_swapped,
			w.ctf.overtime, w.ctf.winner, flags_arr,
			w.ctf.mode, w.ctf.zone_pos, w.ctf.zone_owner, w.ctf.zone_timer, w.ctf.koth_progress.duplicate(),
		],
		"st": w.stats.duplicate(true),
		"ev": events.duplicate(true),
	}


## Paketteki çizim konumları (RenderInterp anahtarlarıyla): "f<id>", "p<id>", "flag<takım>".
static func snapshot_positions(snap: Dictionary) -> Dictionary:
	var out := {}
	for row in snap.get("f", []):
		out["f%d" % int(row[0])] = row[5]
	for pr in snap.get("p", []):
		out["p%d" % int(pr[0])] = pr[4]
	var c: Array = snap.get("ctf", [])
	if c.size() >= 7:
		for fl in c[6]:
			out["flag%d" % int(fl[0])] = fl[2]
	return out


## Sunucu durum paketini istemcinin yerel World örneğine uygular; olayları döndürür.
static func apply_snapshot(w: World, snap: Dictionary) -> Array[Dictionary]:
	w.tick = int(snap.get("tick", w.tick))
	w.countdown_timer = float(snap.get("cd", 0.0))
	var seen := {}
	for row in snap.get("f", []):
		var id: int = int(row[0])
		seen[id] = true
		var team: int = int(row[1])
		var cid := StringName(row[2])
		var s1 := StringName(row[3])
		var s2 := StringName(row[4])
		var f: Fighter = w.fighters.get(id)
		if f == null or f.char_id != cid or f.team != team:
			f = Fighter.new(id, team, cid, [s1, s2])
			w.fighters[id] = f
		else:
			f.special1_id = s1
			f.special2_id = s2
		f.pos = row[5]
		f.vel = row[6]
		f.facing = int(row[7])
		f.hp = int(row[8])
		f.alive = bool(row[9])
		f.respawn_timer = float(row[10])
		f.on_floor = bool(row[11])
		f.jumps_left = int(row[12])
		f.dash_charges = int(row[13])
		f.dash_cd = float(row[14])
		f.dash_timer = float(row[15])
		f.dash_dir = row[16]
		f.invuln = float(row[17])
		f.carrying = int(row[18])
		f.stealthed = bool(row[19])
		f.buff_timer = float(row[20])
		f.portal_cd = float(row[21])
		f.attack_kind = StringName(row[22])
		f.attack_phase = int(row[23])
		f.attack_t = float(row[24])
		f.attack_step = int(row[25])
		f.attack_aim = row[26]
		f.attack_cd = float(row[27])
		f.special_cd = float(row[28])
		f.special2_cd = float(row[29])
		f.hitstop = float(row[30])
		f.slow_timer = float(row[31])
		f.bleed_time = float(row[32])
		f.lunging = bool(row[33])
		f.lunge_timer = float(row[34])
		f.whirl_timer = float(row[35])
		f.tether_timer = float(row[36])
		f.tether_pos = row[37]
		f.tether_radius = float(row[38])
		f.orbit_timer = float(row[39])
		f.orbit_angle = float(row[40])
		f.slamming = bool(row[41])
		f.echo_timer = float(row[42])
		f.pull_timer = float(row[43])
		f.pull_kind = StringName(row[44])
		if row.size() > 45:
			f.fermans.clear()
			for fm in row[45]:
				f.fermans.append(StringName(fm))
		if row.size() > 46:
			f.swap_window = float(row[46])
	for id in w.fighters.keys():
		if not seen.has(id):
			w.fighters.erase(id)

	w.projectiles.clear()
	for pr in snap.get("p", []):
		w.projectiles.append({
			"id": int(pr[0]), "kind": String(pr[1]), "owner_id": int(pr[2]),
			"team": int(pr[3]), "pos": pr[4], "vel": pr[5], "radius": float(pr[6]),
		})

	w.walls.clear()
	for wr in snap.get("w", []):
		w.walls.append({
			"id": int(wr[0]), "team": int(wr[1]), "rect": wr[2],
			"life": float(wr[3]), "hp": int(wr[4]), "max_hp": int(wr[5]), "ignore_ids": [],
		})

	var barrs: Array = snap.get("b", [])
	for i in mini(barrs.size(), w.barricades.size()):
		w.barricades[i].hp = int(barrs[i][0])
		w.barricades[i].respawn_timer = float(barrs[i][1])

	var pks: Array = snap.get("k", [])
	for i in mini(pks.size(), w.pickups.size()):
		w.pickups[i].respawn_timer = float(pks[i])

	w.hazards.clear()
	for hr in snap.get("h", []):
		if hr[0] == "fissure":
			w.hazards.append({"kind": "fissure", "team": int(hr[1]), "pos": hr[2], "dir": float(hr[3]), "height": float(hr[4])})
		elif hr[0] == "echo_line":
			w.hazards.append({"kind": "echo_line", "team": int(hr[1]), "a": hr[2], "b": hr[3], "timer": float(hr[4]), "max_timer": float(hr[5])})
		elif hr[0] == "flame_trail":
			w.hazards.append({"kind": "flame_trail", "team": int(hr[1]), "a": hr[2], "b": hr[3], "timer": float(hr[4]), "max_timer": float(hr[5])})
		elif hr[0] == "caltrop":
			w.hazards.append({"kind": "caltrop", "team": int(hr[1]), "pos": hr[2], "radius": float(hr[3]), "timer": float(hr[4]), "max_timer": float(hr[5])})

	var c: Array = snap.get("ctf", [])
	if c.size() >= 7:
		w.ctf.score = [int(c[0][0]), int(c[0][1])]
		w.ctf.time_left = float(c[1])
		w.ctf.half = int(c[2])
		w.ctf.sides_swapped = bool(c[3])
		w.ctf.overtime = bool(c[4])
		w.ctf.winner = int(c[5])
		var fls: Array = c[6]
		for i in mini(fls.size(), w.ctf.flags.size()):
			w.ctf.flags[i].team = int(fls[i][0])
			w.ctf.flags[i].state = int(fls[i][1])
			w.ctf.flags[i].pos = fls[i][2]
			w.ctf.flags[i].carrier_id = int(fls[i][3])
			w.ctf.flags[i].drop_timer = float(fls[i][4])
		if c.size() >= 12:
			w.ctf.mode = int(c[7])
			w.ctf.zone_pos = c[8]
			w.ctf.zone_owner = int(c[9])
			w.ctf.zone_timer = float(c[10])
			w.ctf.koth_progress = [float(c[11][0]), float(c[11][1])]

	var me: Array = snap.get("me", [])
	if me.size() == 2 and w.fighters.has(int(me[0])):
		apply_full_state(w.fighters[int(me[0])], me[1])

	var st = snap.get("st", {})
	if st is Dictionary:
		w.stats = st.duplicate(true)

	var out: Array[Dictionary] = []
	for ev in snap.get("ev", []):
		if ev is Dictionary:
			out.append(ev)
	w.events = out
	return out
