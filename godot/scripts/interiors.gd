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
	# Bella Farnia: casale O.N.C. arredato (calce sporca, zoccolo, camino); le altre zone restano come prima
	var bf: bool = w.zone_id == "bella_farnia"
	var facade := Gen.shader_mat(Shaders.FACADE)
	facade.set_shader_parameter("noise_tex", w.noise_t)
	facade.set_shader_parameter("nrm_tex", w.nrm_t)
	var wall_in := _mat([Color(0.36, 0.38, 0.3), Color(0.5, 0.48, 0.38), Color(0.28, 0.22, 0.16)], 0.06, 0.9, 51)
	if bf:
		# calce: bianco sporco caldo, macchie piccole e poco contrastate (niente verde: è solo del lago)
		wall_in = _mat([Color(0.62, 0.55, 0.45), Color(0.69, 0.62, 0.52), Color(0.64, 0.57, 0.47), Color(0.5, 0.43, 0.34)], 0.11, 0.92, 51)
		wall_in.uv1_scale = Vector3(0.9, 0.9, 0.9)
	# arredi di Bella Farnia: un'unica mesh con i colori nei vertici (1 draw call) e la brace a parte
	var st_arr := SurfaceTool.new()
	st_arr.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_brace := SurfaceTool.new()
	st_brace.begin(Mesh.PRIMITIVE_TRIANGLES)
	var floor_m := _mat([Color(0.32, 0.17, 0.11), Color(0.45, 0.26, 0.16), Color(0.22, 0.14, 0.1)], 0.12, 0.6, 52)
	var ceil_m := _mat([Color(0.45, 0.44, 0.4), Color(0.32, 0.3, 0.27)], 0.05, 0.95, 53)
	if bf:
		# dentro casa la luce del cielo non arriva: niente luce ambiente (era lei a tingere di verde i muri in ombra)
		for mm in [wall_in, floor_m, ceil_m]:
			mm.disable_ambient_light = true
	var roof_m := _mat([Color(0.3, 0.29, 0.27), Color(0.45, 0.43, 0.4)], 0.04, 0.95, 54)
	var wood := _mat([Color(0.22, 0.13, 0.07), Color(0.33, 0.2, 0.11)], 0.2, 0.7, 55)
	var cloth := _mat([Color(0.35, 0.3, 0.26), Color(0.2, 0.15, 0.12)], 0.1, 0.95, 56)
	var metal := Gen.mat(Color(0.55, 0.57, 0.58), 0.4, 0.6)
	var blood := Gen.mat(Color(0.14, 0.01, 0.01), 0.15)
	var paper := Gen.mat(Color(0.85, 0.82, 0.72), 0.9)
	if bf:
		paper = Gen.mat(Color(0.58, 0.51, 0.38), 0.95)   # carta vecchia, mai più chiara della calce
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
					if bf and y0 < 0.01:
						# zoccolo a tinta scura: la parte bassa del muro, quella che si sporca
						var off := -nout * 0.012
						var zc := Color(0.3, 0.2, 0.15)
						var z := [vi[0] + off, vi[1] + off, Vector3(q1.x, 1.05, q1.y) + off, Vector3(q0.x, 1.05, q0.y) + off]
						w._emit(st_arr, [z[0], z[1], z[2]], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], -nout, zc)
						w._emit(st_arr, [z[0], z[2], z[3]], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], -nout, zc)
						var lc := Color(0.22, 0.14, 0.1)   # filetto sopra lo zoccolo
						var f := [Vector3(q0.x, 1.05, q0.y) + off * 1.2, Vector3(q1.x, 1.05, q1.y) + off * 1.2, Vector3(q1.x, 1.1, q1.y) + off * 1.2, Vector3(q0.x, 1.1, q0.y) + off * 1.2]
						w._emit(st_arr, [f[0], f[1], f[2]], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], -nout, lc)
						w._emit(st_arr, [f[0], f[2], f[3]], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], -nout, lc)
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
				if bf and float(sg[2]) < 0.01:
					_cubo(st_arr, {"A": A, "ax": ax, "nin": nin}, (float(sg[0]) + float(sg[1])) * 0.5, tz - 0.01, 0.0, float(sg[1]) - float(sg[0]), 0.02, 1.05, Color(0.3, 0.2, 0.15))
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
				var bp: Vector3 = L.call(randf_range(1.0, La - 1.0), randf_range(tz + 0.8, D - 0.8), 0.04)
				if bf:
					_macchia(w, st_arr, bp, randf_range(0.3, 0.8))
				else:
					_decal(root, bp, randf_range(0.3, 0.8), blood)
			var lr := _lamp(root, L.call(La * 0.5, (tz + D) * 0.5, CEIL - 0.15), Color(1.0, 0.35, 0.25), 0.9, maxf(La, D))
			res["lights"].append(lr)
		# arredi della stanza principale
		var tbl: Vector3 = L.call(La * 0.45, depth_front * 0.55)
		var fr := {"A": A, "ax": ax, "nin": nin}
		# Bella Farnia: la tavola sta vicino al camino (muro di sinistra), come nelle cucine dei poderi
		var ts := minf(maxf(2.9, La * 0.2), La * 0.5)
		var tt := depth_front * 0.62
		if bf:
			tbl = L.call(ts, tt)
			_box(root, tbl, yaw, 1.4, 0.85, 0.78, wood, true, false)
			_tavola(st_arr, fr, ts, tt)
		else:
			_box(root, tbl, yaw, 1.4, 0.85, 0.78, wood, true)
			for sx in [-0.9, 0.9]:
				_box(root, L.call(La * 0.45 + sx, depth_front * 0.55 + 0.1), yaw + randf_range(-0.6, 0.6), 0.45, 0.45, 0.48, wood, true)
		var nt: Array = notes[note_i % (notes.size() - (1 if has_villa else 0))]
		note_i += 1
		var note_off := Vector3(ax.x, 0, ax.y) * (0.4 if bf else 0.0)
		res["inter"].append(_note(root, tbl + Vector3(0, 0.8, 0) + note_off, yaw, paper, "%s:nota%d" % [w.zone_id, bi], nt))
		var loot := ["cella", "finocchietto", "bottiglia"]
		if bi == 1 or (list.size() == 1):
			loot = [key_id, "cella", "benzina"]
		res["inter"].append(_container(root, L.call(0.6, depth_front - 0.5), yaw, 1.2, 0.5, 1.0, wood, "%s:credenza%d" % [w.zone_id, bi], "Credenza", loot, not bf))
		res["inter"].append(_container(root, L.call(La - 0.55, 1.2), yaw, 0.6, 0.6, 1.7, metal, "%s:frigo%d" % [w.zone_id, bi], "Frigorifero", ["finocchietto", "benzina"] if bi % 2 == 0 else ["kit", "bottiglia"], not bf))
		if bf:
			_credenza(st_arr, fr, 0.6, depth_front - 0.5)
			_frigo(st_arr, fr, La - 0.55, 1.2)
			# camino sul muro di sinistra; acquaio di pietra davanti, verso la porta
			var tc := clampf(depth_front * 0.55, 2.6, maxf(2.6, depth_front - 1.1))
			_box(root, L.call(0.35, tc), yaw, 0.7, 1.6, 1.2, wood, true, false)
			res["lights"].append(_camino(st_arr, st_brace, root, fr, 0.0, 1.0, tc))
			if depth_front >= 4.5:
				_box(root, L.call(0.32, 1.4), yaw, 0.6, 1.0, 0.85, wood, true, false)
				_acquaio(st_arr, fr, 0.32, 1.4)
			if La >= 7.0:   # branda contro il fondo, solo se la stanza è larga
				var bs := clampf(La * 0.3, 3.2, La - 2.0)
				_box(root, L.call(bs, depth_front - 0.55), yaw, 1.95, 0.9, 0.55, cloth, true, false)
				_branda(st_arr, fr, bs, depth_front - 0.55)
				_quadro(st_arr, fr, bs + 0.1, depth_front)
			for k in 3:
				_macchia(w, st_arr, L.call(randf_range(0.8, La - 0.8), randf_range(0.8, depth_front - 0.8), 0.035), randf_range(0.25, 0.6))
			# lampada a soffitto fioca: la sorgente calda della stanza è il camino
			res["lights"].append(_lamp(root, L.call(ts, tt, CEIL - 0.6), Color(1.0, 0.8, 0.55), 0.4, maxf(La, depth_front)))
			_paralume(st_arr, L.call(ts, tt, CEIL - 0.6))
		else:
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
	if bf:
		var arr_m := StandardMaterial3D.new()
		arr_m.vertex_color_use_as_albedo = true
		arr_m.albedo_texture = Gen.noise_tex(0.18, 128, false, Gen.ramp([Color(0.78, 0.78, 0.78), Color(1, 1, 1), Color(0.86, 0.86, 0.86)], [0.0, 0.5, 1.0]), 3, 57)
		arr_m.uv1_triplanar = true
		arr_m.uv1_scale = Vector3(1.6, 1.6, 1.6)
		arr_m.roughness = 0.82
		arr_m.disable_ambient_light = true
		var ma := MeshInstance3D.new()
		ma.mesh = st_arr.commit()
		ma.material_override = arr_m
		ma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(ma)
		var mb := MeshInstance3D.new()
		mb.mesh = st_brace.commit()
		mb.material_override = Gen.glow(Color(1.0, 0.38, 0.1), 2.2)
		mb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(mb)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	w.statics.add_child(cs)
	return res


static func _box(root: Node3D, pos: Vector3, yaw: float, wd: float, dp: float, ht: float, mat: Material, solid: bool, show: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = L_WORLD if solid else 0
	body.position = pos + Vector3(0, ht * 0.5, 0)
	body.rotation.y = yaw
	if show:   # senza mesh: la forma la disegna la mesh unica degli arredi
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(wd, ht, dp)
		mi.mesh = bm
		mi.material_override = mat
		body.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(wd, ht, dp)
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


static func _container(root: Node3D, pos: Vector3, yaw: float, wd: float, dp: float, ht: float, mat: Material, id: String, name: String, loot: Array, show: bool = true) -> Dictionary:
	var body := _box(root, pos, yaw, wd, dp, ht, mat, true, show)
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


# ------------------------------------------------------------------ arredi di Bella Farnia
# Tutto in una mesh con i colori nei vertici. Riferimento della stanza (fr): s lungo il muro della
# porta da A, t verso l'interno, y dal pavimento. La parte bassa di ogni pezzo è più scura (sporco da terra).

const C_LEGNO := Color(0.3, 0.19, 0.11)
const C_LEGNO_SCURO := Color(0.19, 0.12, 0.07)
const C_PIETRA := Color(0.38, 0.35, 0.31)
const C_FERRO := Color(0.13, 0.12, 0.11)
const C_PIATTO := Color(0.66, 0.63, 0.55)


static func _pt(fr: Dictionary, s: float, t: float, y: float) -> Vector3:
	var p: Vector2 = fr["A"] + fr["ax"] * s + fr["nin"] * t
	return Vector3(p.x, y, p.y)


## Scarto (du, dv) ruotato di ang nel riferimento della stanza.
static func _off(s: float, t: float, ang: float, du: float, dv: float) -> Vector2:
	return Vector2(s + du * cos(ang) - dv * sin(ang), t + du * sin(ang) + dv * cos(ang))


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	var tri := [a, b, c]
	var o := [0, 1, 2]
	if (b - a).cross(c - a).dot(n) > 0.0:
		o = [0, 2, 1]
	for k in o:
		var p: Vector3 = tri[k]
		st.set_normal(n)
		st.set_color(col.darkened(clampf((0.3 - p.y) * 1.2, 0.0, 0.35)))
		st.set_uv(Vector2.ZERO)
		st.add_vertex(p)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	_tri(st, a, b, c, n, col)
	_tri(st, a, c, d, n, col)


## Parallelepipedo: centro di base (s, t, y), sx lungo s e sz lungo t prima della rotazione ang.
static func _cubo(st: SurfaceTool, fr: Dictionary, s: float, t: float, y: float, sx: float, sz: float, h: float, col: Color, ang: float = 0.0) -> void:
	var ax: Vector2 = fr["ax"]
	var nin: Vector2 = fr["nin"]
	var u2: Vector2 = ax * cos(ang) + nin * sin(ang)
	var v2: Vector2 = nin * cos(ang) - ax * sin(ang)
	var un := Vector3(u2.x, 0, u2.y)
	var vn := Vector3(v2.x, 0, v2.y)
	var U := un * (sx * 0.5)
	var V := vn * (sz * 0.5)
	var C := _pt(fr, s, t, y)
	var H := Vector3(0, h, 0)
	_quad(st, C - U - V + H, C + U - V + H, C + U + V + H, C - U + V + H, Vector3.UP, col)
	_quad(st, C + U - V, C + U + V, C + U + V + H, C + U - V + H, un, col.darkened(0.06))
	_quad(st, C - U - V, C - U + V, C - U + V + H, C - U - V + H, -un, col.darkened(0.06))
	_quad(st, C - U + V, C + U + V, C + U + V + H, C - U + V + H, vn, col.darkened(0.12))
	_quad(st, C - U - V, C + U - V, C + U - V + H, C - U - V + H, -vn, col.darkened(0.12))
	if y > 0.2:
		_quad(st, C - U - V, C + U - V, C + U + V, C - U + V, Vector3.DOWN, col.darkened(0.3))


## Tronco di cono verticale (r0 in basso, r1 in alto) con il coperchio; in coordinate del mondo.
static func _tronco(st: SurfaceTool, C: Vector3, r0: float, r1: float, h: float, seg: int, col: Color, top: bool = true) -> void:
	var H := Vector3(0, h, 0)
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var am := (a0 + a1) * 0.5
		var n := Vector3(cos(am) * h, r0 - r1, sin(am) * h).normalized()
		_quad(st, C + d0 * r0, C + d1 * r0, C + d1 * r1 + H, C + d0 * r1 + H, n, col)
		if top and r1 > 0.0:
			_tri(st, C + H, C + d0 * r1 + H, C + d1 * r1 + H, Vector3.UP, col)


## Disco piatto (piatti in piedi, orologi): a1 e a2 sono gli assi del piano, n la faccia visibile.
static func _disco(st: SurfaceTool, C: Vector3, a1: Vector3, a2: Vector3, r: float, seg: int, n: Vector3, col: Color) -> void:
	for i in seg:
		var a0 := TAU * i / seg
		var b0 := TAU * (i + 1) / seg
		_tri(st, C, C + (a1 * cos(a0) + a2 * sin(a0)) * r, C + (a1 * cos(b0) + a2 * sin(b0)) * r, n, col)


## Macchia di sangue secco sul pavimento, dal bordo irregolare (era una mesh con un draw call per macchia).
static func _macchia(w, st: SurfaceTool, pos: Vector3, r: float) -> void:
	var seg := 9
	var rs := []
	for i in seg:
		rs.append(r * randf_range(0.55, 1.0))
	var stretch := randf_range(0.5, 1.0)
	var col := Color(0.11, 0.02, 0.015)
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var r0: float = rs[i]
		var r1: float = rs[(i + 1) % seg]
		var p0 := pos + Vector3(cos(a0) * r0, 0, sin(a0) * r0 * stretch)
		var p1 := pos + Vector3(cos(a1) * r1, 0, sin(a1) * r1 * stretch)
		w._emit(st, [pos, p0, p1], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector3.UP, col)


static func _sedia(st: SurfaceTool, fr: Dictionary, s: float, t: float, ang: float) -> void:
	var col := C_LEGNO.lightened(randf_range(-0.05, 0.08))
	_cubo(st, fr, s, t, 0.42, 0.42, 0.42, 0.04, col, ang)
	for du in [-0.18, 0.18]:
		for dv in [-0.18, 0.18]:
			var p := _off(s, t, ang, du, dv)
			_cubo(st, fr, p.x, p.y, 0.0, 0.035, 0.035, 0.42, C_LEGNO_SCURO, ang)
		var q := _off(s, t, ang, du, -0.19)   # montanti dello schienale
		_cubo(st, fr, q.x, q.y, 0.46, 0.035, 0.035, 0.5, C_LEGNO_SCURO, ang)
	for yy in [0.66, 0.84]:
		var q := _off(s, t, ang, 0.0, -0.19)
		_cubo(st, fr, q.x, q.y, yy, 0.36, 0.025, 0.07, col, ang)


static func _tavola(st: SurfaceTool, fr: Dictionary, s: float, t: float) -> void:
	_cubo(st, fr, s, t, 0.74, 1.4, 0.85, 0.045, C_LEGNO)
	_cubo(st, fr, s, t, 0.62, 1.26, 0.71, 0.12, C_LEGNO_SCURO)
	for dx in [-0.62, 0.62]:
		for dz in [-0.35, 0.35]:
			_cubo(st, fr, s + dx, t + dz, 0.0, 0.065, 0.065, 0.62, C_LEGNO_SCURO)
	# pranzo interrotto: due piatti, un fiasco, un bicchiere
	for pp in [[-0.4, -0.18], [0.05, 0.2]]:
		var c := _pt(fr, s + float(pp[0]), t + float(pp[1]), 0.785)
		_tronco(st, c, 0.09, 0.12, 0.022, 10, C_PIATTO)
	_tronco(st, _pt(fr, s - 0.05, t - 0.22, 0.785), 0.07, 0.065, 0.2, 7, Color(0.24, 0.13, 0.06))
	_tronco(st, _pt(fr, s - 0.05, t - 0.22, 0.985), 0.03, 0.018, 0.1, 5, Color(0.24, 0.13, 0.06))
	_tronco(st, _pt(fr, s - 0.22, t + 0.05, 0.785), 0.028, 0.034, 0.09, 6, Color(0.5, 0.48, 0.42))
	# quattro sedie, una scostata come se qualcuno si fosse alzato di colpo
	_sedia(st, fr, s - 0.98, t, -PI * 0.5)
	_sedia(st, fr, s + 0.98, t + 0.05, PI * 0.5)
	_sedia(st, fr, s - 0.3, t - 0.78, 0.0)
	_sedia(st, fr, s + 0.45, t + 1.05, PI + 0.55)


## Credenza contro il fondo (fronte verso la porta) e piattaia sul muro sopra.
static func _credenza(st: SurfaceTool, fr: Dictionary, s: float, t: float) -> void:
	_cubo(st, fr, s, t, 0.0, 1.14, 0.46, 0.08, C_LEGNO_SCURO)
	_cubo(st, fr, s, t, 0.08, 1.2, 0.5, 0.84, C_LEGNO)
	_cubo(st, fr, s, t - 0.02, 0.92, 1.28, 0.56, 0.045, C_LEGNO_SCURO)
	for dx in [-0.29, 0.29]:
		_cubo(st, fr, s + dx, t - 0.255, 0.2, 0.5, 0.02, 0.6, C_LEGNO.lightened(0.08))
		_cubo(st, fr, s + dx * 0.25, t - 0.27, 0.55, 0.035, 0.02, 0.035, Color(0.42, 0.34, 0.18))
	_tronco(st, _pt(fr, s + 0.35, t, 0.965), 0.08, 0.07, 0.2, 7, Color(0.45, 0.33, 0.22))   # barattolo di coccio
	var tw := t + 0.38
	var axv := Vector3(fr["ax"].x, 0, fr["ax"].y)
	var nv := -Vector3(fr["nin"].x, 0, fr["nin"].y)
	for yy in [1.45, 1.85]:
		_cubo(st, fr, s, tw, yy, 1.1, 0.22, 0.03, C_LEGNO_SCURO)
		for k in 3:
			var c := _pt(fr, s - 0.34 + 0.34 * k, tw + 0.03, yy + 0.155)
			_disco(st, c, axv, Vector3.UP, 0.12, 12, nv, C_PIATTO)
			_disco(st, c + nv * 0.006, axv, Vector3.UP, 0.075, 10, nv, C_PIATTO.darkened(0.12))
	for dx in [-0.56, 0.56]:
		_cubo(st, fr, s + dx, tw, 1.4, 0.03, 0.22, 0.62, C_LEGNO_SCURO)


static func _frigo(st: SurfaceTool, fr: Dictionary, s: float, t: float) -> void:
	var smalto := Color(0.6, 0.58, 0.5)
	_cubo(st, fr, s, t, 0.06, 0.6, 0.6, 1.58, smalto)
	_cubo(st, fr, s, t, 1.64, 0.56, 0.56, 0.05, smalto.darkened(0.05))
	_cubo(st, fr, s, t, 0.0, 0.5, 0.5, 0.06, C_FERRO)
	_cubo(st, fr, s - 0.305, t, 1.22, 0.012, 0.58, 0.015, C_FERRO)
	_cubo(st, fr, s - 0.315, t + 0.2, 0.85, 0.025, 0.04, 0.3, Color(0.42, 0.41, 0.38))
	_cubo(st, fr, s - 0.305, t - 0.1, 0.25, 0.012, 0.3, 0.45, Color(0.4, 0.27, 0.16))   # ruggine colata


## Camino sul muro s = sw, sporgente verso l'interno lungo dir (+1 dal muro di sinistra, -1 da quello di destra).
## Restituisce la luce del fuoco, che sfarfalla con le lampade (main.gd).
static func _camino(st: SurfaceTool, stb: SurfaceTool, root: Node3D, fr: Dictionary, sw: float, dir: float, tc: float) -> OmniLight3D:
	var S := func(x: float) -> float: return sw + dir * x
	_cubo(st, fr, S.call(0.4), tc, 0.0, 0.8, 1.75, 0.14, C_PIETRA)
	for dz in [-0.68, 0.68]:
		_cubo(st, fr, S.call(0.31), tc + dz, 0.14, 0.62, 0.28, 1.0, C_PIETRA.lightened(0.05))
	_cubo(st, fr, S.call(0.36), tc, 1.14, 0.74, 1.8, 0.1, C_LEGNO_SCURO)
	_cubo(st, fr, S.call(0.28), tc, 1.24, 0.54, 1.55, 0.55, Color(0.44, 0.4, 0.34))
	_cubo(st, fr, S.call(0.2), tc, 1.79, 0.38, 1.05, CEIL - 1.79, Color(0.4, 0.36, 0.31))
	_cubo(st, fr, S.call(0.555), tc, 1.24, 0.01, 1.3, 0.45, Color(0.11, 0.09, 0.08))   # fuliggine sulla cappa
	_cubo(st, fr, S.call(0.05), tc, 0.14, 0.08, 1.1, 1.0, Color(0.05, 0.045, 0.04))
	_cubo(st, fr, S.call(0.33), tc - 0.08, 0.14, 0.12, 0.6, 0.1, Color(0.14, 0.08, 0.05), 0.25)
	_cubo(st, fr, S.call(0.27), tc + 0.12, 0.17, 0.1, 0.5, 0.1, Color(0.16, 0.09, 0.05), -0.35)
	_cubo(stb, fr, S.call(0.33), tc, 0.141, 0.42, 0.75, 0.035, Color.WHITE)
	_cubo(stb, fr, S.call(0.3), tc + 0.05, 0.17, 0.05, 0.45, 0.22, Color.WHITE, 0.15)   # fiamma bassa tra i ciocchi
	_tronco(st, _pt(fr, S.call(0.33), tc, 0.5), 0.13, 0.17, 0.22, 8, C_FERRO)   # paiolo
	_cubo(st, fr, S.call(0.33), tc, 0.72, 0.015, 0.015, 0.52, C_FERRO)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.45, 0.16)
	l.light_energy = 1.6
	l.omni_range = 6.0
	l.omni_attenuation = 1.4
	l.position = _pt(fr, S.call(0.75), tc, 0.5)
	l.set_meta("base", 1.6)
	root.add_child(l)
	return l


## Fotografia incorniciata appesa al muro di fondo (t = tw).
static func _quadro(st: SurfaceTool, fr: Dictionary, s: float, tw: float) -> void:
	_cubo(st, fr, s, tw - 0.015, 1.35, 0.46, 0.03, 0.58, C_LEGNO_SCURO)
	_cubo(st, fr, s, tw - 0.025, 1.41, 0.34, 0.012, 0.46, Color(0.42, 0.37, 0.29))
	_cubo(st, fr, s, tw - 0.03, 1.5, 0.12, 0.012, 0.16, Color(0.22, 0.19, 0.15))   # una figura sbiadita


static func _branda(st: SurfaceTool, fr: Dictionary, s: float, t: float) -> void:
	for dx in [-0.95, 0.95]:
		var hh := 1.05 if dx < 0.0 else 0.8
		for dz in [-0.43, 0.43]:
			_cubo(st, fr, s + dx, t + dz, 0.0, 0.04, 0.04, hh, C_FERRO)
		_cubo(st, fr, s + dx, t, hh - 0.06, 0.03, 0.86, 0.035, C_FERRO)
		for k in 4:
			_cubo(st, fr, s + dx, t - 0.3 + 0.2 * k, 0.45, 0.015, 0.015, hh - 0.5, C_FERRO)
	for dz in [-0.43, 0.43]:
		_cubo(st, fr, s, t + dz, 0.3, 1.9, 0.03, 0.05, C_FERRO)
	_cubo(st, fr, s, t, 0.35, 1.86, 0.84, 0.14, Color(0.38, 0.35, 0.3))
	_cubo(st, fr, s + 0.25, t, 0.49, 1.3, 0.9, 0.03, Color(0.27, 0.21, 0.16))
	_cubo(st, fr, s + 0.25, t - 0.455, 0.2, 1.3, 0.01, 0.3, Color(0.25, 0.19, 0.14))
	_cubo(st, fr, s - 0.72, t, 0.49, 0.34, 0.6, 0.1, Color(0.46, 0.43, 0.37))


static func _acquaio(st: SurfaceTool, fr: Dictionary, s: float, t: float) -> void:
	_cubo(st, fr, s, t, 0.0, 0.6, 1.0, 0.8, C_PIETRA)
	_cubo(st, fr, s, t, 0.8, 0.64, 1.04, 0.06, C_PIETRA.lightened(0.08))
	_cubo(st, fr, s + 0.02, t, 0.861, 0.42, 0.7, 0.004, Color(0.16, 0.15, 0.13))
	_cubo(st, fr, s - 0.24, t, 0.86, 0.04, 0.04, 0.3, Color(0.38, 0.28, 0.14))
	_cubo(st, fr, s - 0.17, t, 1.12, 0.14, 0.03, 0.03, Color(0.38, 0.28, 0.14))
	_tronco(st, _pt(fr, s + 0.5, t - 0.65, 0.0), 0.12, 0.15, 0.3, 8, Color(0.36, 0.35, 0.32), false)


## Filo e piatto smaltato della lampada a soffitto (la lampadina la mette _lamp).
static func _paralume(st: SurfaceTool, pos: Vector3) -> void:
	_tronco(st, pos + Vector3(0, 0.06, 0), 0.006, 0.006, CEIL - pos.y - 0.06, 4, C_FERRO, false)
	_tronco(st, pos + Vector3(0, -0.03, 0), 0.26, 0.05, 0.13, 12, Color(0.5, 0.48, 0.43))
