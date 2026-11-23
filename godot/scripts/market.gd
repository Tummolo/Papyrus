extends RefCounted
## Il Conad Superstore di Sabaudia (storia.md INT-01/INT-02): l'edificio più grande della mappa OSM diventa
## un supermercato visitabile. Corsie di scaffali, gastronomia (tiella), casse, banco del pesce,
## magazzino con bancali e frigo bevande (birre). Di notte metà dei neon è spenta e il resto sfarfalla.
## Restituisce i punti che servono a main.gd per Ricordi, sfide e zombie.

const Gen = preload("res://scripts/gen.gd")
const L_WORLD := 1
const H := 6.0   # altezza del capannone


## Indice dell'edificio più grande (il supermercato).
static func pick(w) -> int:
	var best := -1
	var ba := 0.0
	for i in w.data["buildings"].size():
		var p := PackedVector2Array()
		for q in w.data["buildings"][i]["p"]:
			p.append(Vector2(q[0], q[1]))
		var a := absf(w._area(p))
		if a > ba:
			ba = a
			best = i
	return best


static func build(w, bi: int, night: bool) -> Dictionary:
	var pts := []
	for q in w.data["buildings"][bi]["p"]:
		pts.append(Vector2(q[0], q[1]))
	# rettangolo orientato sul lato più lungo
	var li := 0
	var ll := 0.0
	for i in pts.size():
		var L: float = (pts[(i + 1) % pts.size()] - pts[i]).length()
		if L > ll:
			ll = L
			li = i
	var ax: Vector2 = (pts[(li + 1) % pts.size()] - pts[li]).normalized()
	var ay := Vector2(-ax.y, ax.x)
	var mn := Vector2(1e9, 1e9)
	var mx := Vector2(-1e9, -1e9)
	for p in pts:
		var l := Vector2(p.dot(ax), p.dot(ay))
		mn = mn.min(l)
		mx = mx.max(l)
	var size := (mx - mn).clamp(Vector2(24, 18), Vector2(70, 46))
	var c2 := ax * (mn.x + mx.x) * 0.5 + ay * (mn.y + mx.y) * 0.5
	var yaw := -atan2(ax.y, ax.x)
	var root := Node3D.new()
	w.add_child(root)
	root.position = Vector3(c2.x, 0, c2.y)
	root.rotation.y = yaw
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	# lato d'ingresso: quello rivolto verso la partenza del giocatore
	var to_start := Vector2(w.start_pos.x, w.start_pos.z) - c2
	var front := 1.0 if to_start.dot(ay) > 0.0 else -1.0
	var floor_m := Gen.mat(Color(0.62, 0.6, 0.55), 0.35)
	var wall_m := Gen.mat(Color(0.78, 0.77, 0.72), 0.85)
	var red := Gen.mat(Color(0.75, 0.08, 0.06), 0.6)
	var shelf_m := Gen.mat(Color(0.82, 0.82, 0.8), 0.4, 0.4)
	var steel := Gen.mat(Color(0.5, 0.52, 0.55), 0.35, 0.7)
	var wood := Gen.mat(Color(0.42, 0.3, 0.18), 0.85)
	var res := {"root": root, "lights": [], "spawns": [], "room": []}
	var L := func(x: float, z: float, y: float = 0.0) -> Vector3:
		return root.to_global(Vector3(x, y, z))
	# pavimento, soffitto, pareti (porta d'ingresso davanti, ingresso merci dietro)
	_box(root, Vector3(0, -0.05, 0), Vector3(size.x, 0.1, size.y), floor_m, true)
	_box(root, Vector3(0, H, 0), Vector3(size.x, 0.2, size.y), Gen.mat(Color(0.35, 0.35, 0.36), 0.9), true)
	for sx in [-1, 1]:
		_box(root, Vector3(sx * hx, H * 0.5, 0), Vector3(0.3, H, size.y), wall_m, true)
	for sz in [-1, 1]:
		var door_w := 4.0
		var seg := (size.x - door_w) * 0.5
		_box(root, Vector3(-hx + seg * 0.5, H * 0.5, sz * hz), Vector3(seg, H, 0.3), wall_m, true)
		_box(root, Vector3(hx - seg * 0.5, H * 0.5, sz * hz), Vector3(seg, H, 0.3), wall_m, true)
		_box(root, Vector3(0, H - 0.8, sz * hz), Vector3(door_w, 1.6, 0.3), wall_m, true)
	# insegna rossa sopra l'ingresso
	_box(root, Vector3(0, H - 0.6, front * (hz + 0.2)), Vector3(10.0, 1.2, 0.15), red, false)
	var sign_l := Label3D.new()
	sign_l.text = "CONAD"
	sign_l.font_size = 260
	sign_l.modulate = Color(1, 0.95, 0.9)
	sign_l.position = Vector3(0, H - 0.6, front * (hz + 0.3))
	sign_l.rotation.y = 0.0 if front > 0 else PI
	root.add_child(sign_l)
	# magazzino in fondo: parete con varco, bancali, frigo bevande
	var back := -front
	var store_d := minf(9.0, size.y * 0.25)
	var wall_z := back * (hz - store_d)
	_box(root, Vector3(-hx * 0.5 - 1.5, H * 0.5, wall_z), Vector3(hx - 3.0, H, 0.25), wall_m, true)
	_box(root, Vector3(hx * 0.5 + 1.5, H * 0.5, wall_z), Vector3(hx - 3.0, H, 0.25), wall_m, true)
	for k in 6:
		var px := -hx + 3.0 + k * (size.x - 6.0) / 5.0
		_box(root, Vector3(px, 0.6, back * (hz - store_d * 0.45)), Vector3(1.2, 1.2, 1.0), wood, true)
	var fridge := Vector3(hx - 2.0, 0, back * (hz - 1.2))
	_box(root, fridge + Vector3(0, 1.1, 0), Vector3(2.6, 2.2, 1.0), Gen.mat(Color(0.85, 0.87, 0.9), 0.3, 0.5), true)
	_box(root, fridge + Vector3(0, 1.1, front * 0.52), Vector3(2.4, 2.0, 0.05), Gen.glow(Color(0.55, 0.8, 1.0), 0.6), false)
	# gastronomia (tiella), casse, banco del pesce
	var deli := Vector3(-hx + 2.5, 0, back * (hz - store_d - 2.5))
	_box(root, deli + Vector3(0, 0.55, 0), Vector3(4.0, 1.1, 1.2), steel, true)
	_box(root, deli + Vector3(0, 1.25, 0), Vector3(4.0, 0.3, 1.0), Gen.mat(Color(0.8, 0.9, 0.95, 0.4), 0.05), false)
	var fish := Vector3(hx - 2.5, 0, back * (hz - store_d - 2.5))
	_box(root, fish + Vector3(0, 0.55, 0), Vector3(4.0, 1.1, 1.2), steel, true)
	for k in 4:
		var tx := -hx + 3.0 + k * 3.2
		_box(root, Vector3(tx, 0.5, front * (hz - 3.0)), Vector3(1.0, 1.0, 2.0), red, true)
	# corsie di scaffali con prodotti colorati
	var rows := int((size.x - 10.0) / 3.2)
	var aisle_z0 := front * (hz - 6.0)
	var aisle_z1 := back * (hz - store_d - 5.0)
	var alen := absf(aisle_z1 - aisle_z0)
	var amid := (aisle_z0 + aisle_z1) * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var prod := [Gen.mat(Color(0.8, 0.2, 0.15), 0.6), Gen.mat(Color(0.95, 0.8, 0.2), 0.6), Gen.mat(Color(0.2, 0.45, 0.8), 0.6), Gen.mat(Color(0.25, 0.6, 0.3), 0.6), Gen.mat(Color(0.9, 0.9, 0.85), 0.6)]
	for r in rows:
		var x := -hx + 5.0 + r * 3.2
		_box(root, Vector3(x, 1.0, amid), Vector3(0.9, 2.0, alen), shelf_m, true)
		for k in int(alen / 1.4):
			var z := amid - alen * 0.5 + 0.7 + k * 1.4
			for lvl in 3:
				if rng.randf() < 0.25:
					continue   # scaffali in parte svuotati
				_box(root, Vector3(x + (rng.randf() - 0.5) * 0.1, 0.45 + lvl * 0.6, z), Vector3(1.0, 0.28, 1.1), prod[rng.randi() % prod.size()], false)
		if r % 2 == 0:
			res["spawns"].append(L.call(x + 1.6, amid + rng.randf_range(-alen * 0.3, alen * 0.3)))
	# carrelli rovesciati tra le corsie
	for k in 5:
		var cp := Vector3(rng.randf_range(-hx + 3.0, hx - 3.0), 0.0, rng.randf_range(-hz + 4.0, hz - 4.0))
		var cart := _box(root, cp + Vector3(0, 0.45, 0), Vector3(0.6, 0.6, 0.9), steel, true)
		cart.rotation = Vector3(0, rng.randf() * TAU, PI / 2 if k % 2 == 0 else 0.0)
	# neon: di notte metà spenti
	for k in 8:
		var lx := -hx + size.x * (k % 4 + 0.5) / 4.0
		var lz := (-0.3 if k < 4 else 0.3) * size.y
		if night and k % 2 == 1:
			continue
		var l := OmniLight3D.new()
		l.light_color = Color(0.85, 0.95, 1.0)
		l.light_energy = 0.8 if night else 1.6
		l.omni_range = 14.0
		l.position = Vector3(lx, H - 0.5, lz)
		root.add_child(l)
		var tube := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.4, 0.08, 0.2)
		tube.mesh = bm
		tube.material_override = Gen.glow(Color(0.9, 0.97, 1.0), 2.5)
		l.add_child(tube)
		l.set_meta("base", l.light_energy)
		res["lights"].append(l)
	# stanza (per la musica di suspense) e punti utili, in coordinate mondo
	for cx in [[-hx, -hz], [hx, -hz], [hx, hz], [-hx, hz]]:
		var g: Vector3 = L.call(cx[0], cx[1])
		res["room"].append(Vector2(g.x, g.z))
	res["entrance"] = L.call(0, front * (hz + 3.0))
	res["inside"] = L.call(0, front * (hz - 4.5))
	res["deli"] = L.call(deli.x, deli.z - back * 1.2)
	res["fridge"] = L.call(fridge.x, fridge.z + front * 1.0)
	res["fish"] = L.call(fish.x, fish.z - back * 1.2)
	res["tills"] = L.call(0, front * (hz - 3.0))
	res["center"] = Vector3(c2.x, 0, c2.y)
	res["half"] = size * 0.5
	return res


static func _box(root: Node3D, pos: Vector3, size: Vector3, mat: Material, solid: bool) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = L_WORLD if solid else 0
	body.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
	root.add_child(body)
	return body
