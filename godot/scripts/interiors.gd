extends RefCounted
## Case e ville visitabili: muri con porta, stanze, mobili da perquisire, appunti, chiavi.
## Ogni edificio scelto è un rettangolo reale di OpenStreetMap.

const Gen = preload("res://scripts/gen.gd")
const Shaders = preload("res://scripts/shaders.gd")
const L_WORLD := 1
const L_INTERACT := 8
const CEIL := 3.1

const NOTES := {
	"bella_farnia": [
		["Diario di un bracciante", "3 ottobre. L'acqua del laghetto nuovo è verde anche di notte. Il caporale dice che è il concime. Le bufale non vogliono bere."],
		["Bolla di consegna", "40 fusti, contenuto non dichiarato. Destinazione: bonifica, vasca 7. Firma illeggibile. Qualcuno ha scritto sopra a matita: «NON SCARICARE NEL LAGHETTO»."],
		["Lettera mai spedita", "Caro Aniele, se leggi questa lettera vuol dire che sei tornato dal lago. Non fidarti di chi ti dirà che è stato un incidente. Lui lavora ancora lì sotto, nella stalla grande."],
	],
	"colle_piuccio": [
		["Volantino del comitato", "Riunione straordinaria in Via dello Scorpione. Tema: i rumori notturni nei canali. Portate le torce."],
		["Biglietto sul frigo", "Non aprire la cantina. Mamma non è più la mamma."],
		["Trascrizione radio, ore 4:12", "«...ripeto, chiunque sia a Colle Piuccio, non andate verso il lago... Aniele, se mi senti, la chiave è nella villa, dietro...» (solo statica)"],
		["Fotografia strappata", "Una donna in abito da sposa davanti a questa villa. Sul retro, a penna: «Il giorno in cui il lago è stato riempito, lei è rimasta ad aspettare»."],
	],
	"sabaudia": [
		["Telegramma mai consegnato", "EVACUARE AGRO PONTINO STOP LAGO NON SICURO STOP NON SUONARE LA CAMPANA STOP"],
		["Registro del Comune", "Un elenco di nomi, ognuno con una croce accanto. L'ultimo nome è stato cancellato con forza. Si leggono solo una A e una E."],
		["Pagina strappata", "Da un libro sulla bonifica: «Dove c'era la palude, l'acqua ricorda». Qualcuno ha sottolineato «ricorda» tre volte."],
	],
}


static func _mat(cols: Array, freq: float, rough: float, seed_: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var offs := []
	for i in cols.size():
		offs.append(float(i) / maxf(1.0, cols.size() - 1))
	m.albedo_texture = Gen.noise_tex(freq, 128, false, Gen.ramp(cols, offs), 4, seed_)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.5, 0.5, 0.5)
	m.roughness = rough
	return m


## Sceglie gli edifici rettangolari vicini al percorso: 1 villa + fino a 3 case.
static func choose(w) -> Array:
	var target: Vector3 = w.exit_pos if w.has_exit else w.landmark_pos
	var a := Vector2(w.start_pos.x, w.start_pos.z)
	var b := Vector2(target.x, target.z)
	var cands := []
	for i in w.data["buildings"].size():
		var bd: Dictionary = w.data["buildings"][i]
		var p: Array = bd["p"]
		if p.size() != 4 or String(bd["name"]) == "Torre Civica" or String(bd["type"]) in ["greenhouse", "church"]:
			continue
		var pts := []
		for q in p:
			pts.append(Vector2(q[0], q[1]))
		var e1: Vector2 = pts[1] - pts[0]
		var e2: Vector2 = pts[3] - pts[0]
		if absf(e1.normalized().dot(e2.normalized())) > 0.12:
			continue
		var area := e1.length() * e2.length()
		if area < 60.0 or minf(e1.length(), e2.length()) < 5.5 or area > 700.0:
			continue
		if w.zone_id != "sabaudia" and area > 380.0 and float(bd["h"]) <= 8.5:
			continue
		var c: Vector2 = (pts[0] + pts[2]) * 0.5
		var d := c.distance_to(Geometry2D.get_closest_point_to_segment(c, a, b))
		if c.distance_to(a) < 25.0:
			continue
		cands.append({"i": i, "pts": pts, "area": area, "score": d, "c": c})
	cands.sort_custom(func(x, y): return x["score"] < y["score"])
	var out := []
	var villa := {}
	for c in cands:
		if c["area"] >= 130.0 and c["score"] < 140.0:
			villa = c
			break
	if not villa.is_empty():
		villa["villa"] = true
		out.append(villa)
	for c in cands:
		if out.size() >= 4:
			break
		if c == villa or c["area"] > 300.0:
			continue
		var far := true
		for o in out:
			if c["c"].distance_to(o["c"]) < 30.0:
				far = false
		if far:
			c["villa"] = false
			out.append(c)
	return out


## Costruisce gli interni. Restituisce {inter, rooms, spawns, boss_spot, lights}.
static func build(w, list: Array) -> Dictionary:
	var res := {"inter": [], "rooms": [], "spawns": [], "boss_spot": Vector3.INF, "lights": []}
	if list.is_empty():
		return res
	var town: bool = w.zone_id == "sabaudia"
	var facade := Gen.shader_mat(Shaders.FACADE)
	facade.set_shader_parameter("noise_tex", w.noise_t)
	facade.set_shader_parameter("nrm_tex", w.nrm_t)
	var wall_in := _mat([Color(0.36, 0.38, 0.3), Color(0.5, 0.48, 0.38), Color(0.28, 0.22, 0.16)], 0.06, 0.9, 51)
	var floor_m := _mat([Color(0.32, 0.17, 0.11), Color(0.45, 0.26, 0.16), Color(0.22, 0.14, 0.1)], 0.12, 0.6, 52)
	var ceil_m := _mat([Color(0.45, 0.44, 0.4), Color(0.32, 0.3, 0.27)], 0.05, 0.95, 53)
	var roof_m := _mat([Color(0.3, 0.29, 0.27), Color(0.45, 0.43, 0.4)], 0.04, 0.95, 54)
	var wood := _mat([Color(0.22, 0.13, 0.07), Color(0.33, 0.2, 0.11)], 0.2, 0.7, 55)
	var cloth := _mat([Color(0.35, 0.3, 0.26), Color(0.2, 0.15, 0.12)], 0.1, 0.95, 56)
	var metal := Gen.mat(Color(0.55, 0.57, 0.58), 0.4, 0.6)
	var blood := Gen.mat(Color(0.14, 0.01, 0.01), 0.15)
	var paper := Gen.mat(Color(0.85, 0.82, 0.72), 0.9)
	var notes: Array = NOTES[w.zone_id]
	var note_i := 0
	var key_id: String = w.zone_id + ":chiave_villa"
	var has_villa: bool = list[0].get("villa", false)
	var st_out := SurfaceTool.new()
	st_out.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_in := SurfaceTool.new()
	st_in.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_floor := SurfaceTool.new()
	st_floor.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_ceil := SurfaceTool.new()
	st_ceil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_roof := SurfaceTool.new()
	st_roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var pal := [Color(0.6, 0.35, 0.26), Color(0.75, 0.6, 0.42), Color(0.79, 0.75, 0.67)] if not town else [Color(0.8, 0.76, 0.68), Color(0.84, 0.81, 0.74)]
	for bi in list.size():
		var b: Dictionary = list[bi]
		var bd: Dictionary = w.data["buildings"][b["i"]]
		var pts: Array = b["pts"]
		var h := maxf(float(bd["h"]), CEIL + 0.6)
		var villa: bool = b.get("villa", false)
		# porta sul lato più vicino a una strada
		var d := 0
		var best := 1e9
		for k in 4:
			var mid: Vector2 = (pts[k] + pts[(k + 1) % 4]) * 0.5
			var rd: float = w.road_dist(mid)
			if rd < best:
				best = rd
				d = k
		var A: Vector2 = pts[d]
		var B: Vector2 = pts[(d + 1) % 4]
		var La := A.distance_to(B)
		var ax := (B - A) / La
		var nin := Vector2(-ax.y, ax.x)
		var D: float = pts[(d + 1) % 4].distance_to(pts[(d + 2) % 4])
		var L := func(s: float, t: float, y: float = 0.0) -> Vector3:
			var p: Vector2 = A + ax * s + nin * t
			return Vector3(p.x, y, p.y)
		var yaw := -atan2(ax.y, ax.x)
		var col: Color = pal[bi % pal.size()]
		var seed := float(bi) * 3.7
		var door_c := La * 0.5
		var dw := 1.3
		var dh := 2.25
		# muri esterni e interni
		var per := 0.0
		for k in 4:
			var P0: Vector2 = pts[k]
			var P1: Vector2 = pts[(k + 1) % 4]
			var Lk := P0.distance_to(P1)
			var e := (P1 - P0) / Lk
			var nout := Vector3(e.y, 0, -e.x)
			var segs := [[0.0, Lk, 0.0, h]]
			if k == d:
				segs = [[0.0, door_c - dw * 0.5, 0.0, h], [door_c + dw * 0.5, Lk, 0.0, h], [door_c - dw * 0.5, door_c + dw * 0.5, dh, h]]
			for sg in segs:
				var q0 := P0 + e * float(sg[0])
				var q1 := P0 + e * float(sg[1])
				var y0: float = sg[2]
				var y1: float = sg[3]
				var v := [Vector3(q0.x, y0, q0.y), Vector3(q1.x, y0, q1.y), Vector3(q1.x, y1, q1.y), Vector3(q0.x, y1, q0.y)]
				var uv := [Vector2(per + sg[0], y0), Vector2(per + sg[1], y0), Vector2(per + sg[1], y1), Vector2(per + sg[0], y1)]
				w._emit(st_out, [v[0], v[1], v[2]], [uv[0], uv[1], uv[2]], nout, col, Vector2(0.0 if not town else 1.0, seed))
				w._emit(st_out, [v[0], v[2], v[3]], [uv[0], uv[2], uv[3]], nout, col, Vector2(0.0 if not town else 1.0, seed))
				var yi1 := minf(y1, CEIL)
				if y0 < CEIL:
					var vi := [Vector3(q0.x, y0, q0.y), Vector3(q1.x, y0, q1.y), Vector3(q1.x, yi1, q1.y), Vector3(q0.x, yi1, q0.y)]
					w._emit(st_in, [vi[0], vi[1], vi[2]], [uv[0], uv[1], uv[2]], -nout)
					w._emit(st_in, [vi[0], vi[2], vi[3]], [uv[0], uv[2], uv[3]], -nout)
				for idx in [0, 1, 2, 0, 2, 3]:
					faces.append(v[idx])
			per += Lk
		# pavimento, soffitto, tetto
		var c0: Vector3 = L.call(0.0, 0.0)
		var c1: Vector3 = L.call(La, 0.0)
		var c2: Vector3 = L.call(La, D)
		var c3: Vector3 = L.call(0.0, D)
		for pair in [[st_floor, 0.03, Vector3.UP], [st_ceil, CEIL, Vector3.DOWN], [st_roof, h, Vector3.UP]]:
			var y: float = pair[1]
			var q := [Vector3(c0.x, y, c0.z), Vector3(c1.x, y, c1.z), Vector3(c2.x, y, c2.z), Vector3(c3.x, y, c3.z)]
			var u := [Vector2(0, 0), Vector2(La, 0), Vector2(La, D), Vector2(0, D)]
			w._emit(pair[0], [q[0], q[1], q[2]], [u[0], u[1], u[2]], pair[2])
			w._emit(pair[0], [q[0], q[2], q[3]], [u[0], u[2], u[3]], pair[2])
		for q in [[c0, c1, c2], [c0, c2, c3]]:
			for v3 in q:
				faces.append(Vector3(v3.x, h, v3.z))
		res["rooms"].append(pts)
		var root := Node3D.new()
		w.add_child(root)
		# porta d'ingresso
		res["inter"].append(_door(root, L.call(door_c - dw * 0.5, 0.0), yaw, dw, dh, wood, "%s:porta%d" % [w.zone_id, bi], "", ""))
		# tramezzo con porta chiusa a chiave (solo nella villa)
		var depth_front := D
		if villa and D > 7.0:
			var tz := D * 0.55
			depth_front = tz
			var gap_c := La * 0.7
			for sg in [[0.0, gap_c - dw * 0.5, 0.0, CEIL], [gap_c + dw * 0.5, La, 0.0, CEIL], [gap_c - dw * 0.5, gap_c + dw * 0.5, dh, CEIL]]:
				var p0: Vector3 = L.call(sg[0], tz, sg[2])
				var p1: Vector3 = L.call(sg[1], tz, sg[2])
				var p2: Vector3 = L.call(sg[1], tz, sg[3])
				var p3: Vector3 = L.call(sg[0], tz, sg[3])
				var nv := Vector3(nin.x, 0, nin.y)
				for nn in [nv, -nv]:
					w._emit(st_in, [p0, p1, p2], [Vector2(sg[0], sg[2]), Vector2(sg[1], sg[2]), Vector2(sg[1], sg[3])], nn)
					w._emit(st_in, [p0, p2, p3], [Vector2(sg[0], sg[2]), Vector2(sg[1], sg[3]), Vector2(sg[0], sg[3])], nn)
				for v3 in [p0, p1, p2, p0, p2, p3]:
					faces.append(v3)
			res["inter"].append(_door(root, L.call(gap_c - dw * 0.5, tz), yaw, dw, dh, wood, "%s:porta_retro" % w.zone_id, key_id, "Chiusa a chiave. Serve la chiave della villa."))
			# stanza del mistero
			var bc: Vector3 = L.call(La * 0.5, (tz + D) * 0.5)
			res["boss_spot"] = bc
			_box(root, L.call(La * 0.3, D - 0.6), yaw, 1.6, 0.5, 0.8, wood, true)
			res["inter"].append(_note(root, L.call(La * 0.3, D - 0.6, 0.82), yaw, paper, "%s:nota_retro" % w.zone_id, notes[notes.size() - 1]))
			res["inter"].append(_container(root, L.call(La - 0.6, D - 0.5), yaw, 1.0, 0.55, 1.9, wood, "%s:armadio_retro" % w.zone_id, "Armadio", ["kit", "cella", "cella"]))
			for k in 4:
				_decal(root, L.call(randf_range(1.0, La - 1.0), randf_range(tz + 0.8, D - 0.8), 0.04), randf_range(0.3, 0.8), blood)
			var lr := _lamp(root, L.call(La * 0.5, (tz + D) * 0.5, CEIL - 0.15), Color(1.0, 0.35, 0.25), 0.9, maxf(La, D))
			res["lights"].append(lr)
		# arredi della stanza principale
		var tbl: Vector3 = L.call(La * 0.45, depth_front * 0.55)
		_box(root, tbl, yaw, 1.4, 0.85, 0.78, wood, true)
		for sx in [-0.9, 0.9]:
			_box(root, L.call(La * 0.45 + sx, depth_front * 0.55 + 0.1), yaw + randf_range(-0.6, 0.6), 0.45, 0.45, 0.48, wood, true)
		var nt: Array = notes[note_i % (notes.size() - (1 if has_villa else 0))]
		note_i += 1
		res["inter"].append(_note(root, tbl + Vector3(0, 0.8, 0), yaw, paper, "%s:nota%d" % [w.zone_id, bi], nt))
		var loot := ["cella", "finocchietto", "bottiglia"]
		if bi == 1 or (list.size() == 1):
			loot = [key_id, "cella", "benzina"]
		res["inter"].append(_container(root, L.call(0.6, depth_front - 0.5), yaw, 1.2, 0.5, 1.0, wood, "%s:credenza%d" % [w.zone_id, bi], "Credenza", loot))
		res["inter"].append(_container(root, L.call(La - 0.55, 1.2), yaw, 0.6, 0.6, 1.7, metal, "%s:frigo%d" % [w.zone_id, bi], "Frigorifero", ["finocchietto", "benzina"] if bi % 2 == 0 else ["kit", "bottiglia"]))
		_box(root, L.call(La * 0.75, depth_front - 0.6), yaw, 1.9, 0.9, 0.5, cloth, true)
		for k in 3:
			_decal(root, L.call(randf_range(0.8, La - 0.8), randf_range(0.8, depth_front - 0.8), 0.04), randf_range(0.25, 0.6), blood)
		res["lights"].append(_lamp(root, L.call(La * 0.5, depth_front * 0.5, CEIL - 0.15), Color(1.0, 0.82, 0.55), 0.8, maxf(La, depth_front)))
		res["spawns"].append(L.call(La * 0.25, depth_front * 0.35))
		if villa:
			res["spawns"].append(L.call(La * 0.8, depth_front * 0.3))
	var m_out := MeshInstance3D.new()
	st_out.generate_tangents()
	m_out.mesh = st_out.commit()
	m_out.material_override = facade
	w.add_child(m_out)
	for pr in [[st_in, wall_in], [st_floor, floor_m], [st_ceil, ceil_m], [st_roof, roof_m]]:
		var mi := MeshInstance3D.new()
		mi.mesh = pr[0].commit()
		mi.material_override = pr[1]
		w.add_child(mi)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	w.statics.add_child(cs)
	return res


static func _box(root: Node3D, pos: Vector3, yaw: float, wd: float, dp: float, ht: float, mat: Material, solid: bool) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = L_WORLD if solid else 0
	body.position = pos + Vector3(0, ht * 0.5, 0)
	body.rotation.y = yaw
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(wd, ht, dp)
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = bm.size
	cs.shape = sh
	body.add_child(cs)
	root.add_child(body)
	return body


static func _door(root: Node3D, hinge_pos: Vector3, yaw: float, wd: float, ht: float, mat: Material, id: String, key: String, locked_msg: String) -> Dictionary:
	var hinge := Node3D.new()
	hinge.position = hinge_pos
	hinge.rotation.y = yaw
	root.add_child(hinge)
	var body := StaticBody3D.new()
	body.collision_layer = L_WORLD | L_INTERACT
	body.position = Vector3(wd * 0.5, ht * 0.5, 0)
	hinge.add_child(body)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(wd - 0.04, ht, 0.06)
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var knob := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.04
	sm.height = 0.08
	knob.mesh = sm
	knob.material_override = Gen.mat(Color(0.6, 0.5, 0.25), 0.3, 0.8)
	knob.position = Vector3(wd * 0.38, -0.1, 0.05)
	body.add_child(knob)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(wd, ht, 0.08)
	cs.shape = sh
	body.add_child(cs)
	var it := {"id": id, "kind": "door", "body": body, "hinge": hinge, "key": key, "locked_msg": locked_msg, "open": false}
	body.set_meta("inter", it)
	return it


static func _container(root: Node3D, pos: Vector3, yaw: float, wd: float, dp: float, ht: float, mat: Material, id: String, name: String, loot: Array) -> Dictionary:
	var body := _box(root, pos, yaw, wd, dp, ht, mat, true)
	body.collision_layer = L_WORLD | L_INTERACT
	var it := {"id": id, "kind": "container", "body": body, "name": name, "loot": loot, "done": false}
	body.set_meta("inter", it)
	return it


static func _note(root: Node3D, pos: Vector3, yaw: float, mat: Material, id: String, note: Array) -> Dictionary:
	var body := StaticBody3D.new()
	body.collision_layer = L_INTERACT
	body.position = pos + Vector3(0, 0.01, 0)
	body.rotation.y = yaw + randf_range(-0.4, 0.4)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.3, 0.01, 0.21)
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.4, 0.15, 0.3)
	cs.shape = sh
	body.add_child(cs)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.9, 0.85, 0.6)
	glow.light_energy = 0.25
	glow.omni_range = 0.8
	glow.position.y = 0.2
	body.add_child(glow)
	root.add_child(body)
	var it := {"id": id, "kind": "note", "body": body, "title": note[0], "text": note[1], "done": false}
	body.set_meta("inter", it)
	return it


static func _decal(root: Node3D, pos: Vector3, r: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.005
	cm.radial_segments = 12
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.scale = Vector3(1.0, 1.0, randf_range(0.5, 1.0))
	root.add_child(mi)


static func _lamp(root: Node3D, pos: Vector3, col: Color, energy: float, rng_: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_ * 0.9 + 2.0
	l.position = pos
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.07
	sm.height = 0.14
	bulb.mesh = sm
	bulb.material_override = Gen.glow(col, 2.0)
	l.add_child(bulb)
	root.add_child(l)
	l.set_meta("base", energy)
	return l
