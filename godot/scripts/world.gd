extends Node3D
## Costruisce una zona di gioco dai dati OpenStreetMap salvati in res://data.
## Coordinate: metri, x verso est, z verso sud, origine al centro della zona.

const Gen = preload("res://scripts/gen.gd")
const Shaders = preload("res://scripts/shaders.gd")
const Props = preload("res://scripts/props.gd")

const ZONES := {
	# ordine del viaggio (storia.md cap. 4): data = file in res://data se diverso dall'id
	"bella_farnia": {"name": "Bella Farnia", "next": "conad", "prev": "", "lat": 41.36879, "lon": 12.97607},
	"conad": {"name": "Conad Superstore", "next": "colle_piuccio", "prev": "bella_farnia", "lat": 41.30005, "lon": 13.04022},
	"colle_piuccio": {"name": "Colle Piuccio", "next": "conad_notte", "prev": "conad", "lat": 41.33126, "lon": 13.01618},
	"conad_notte": {"name": "Conad Superstore, di notte", "data": "conad", "next": "circeo", "prev": "colle_piuccio", "lat": 41.30005, "lon": 13.04022},
	"circeo": {"name": "Bosco del Circeo", "next": "sabaudia", "prev": "conad_notte", "lat": 41.2900, "lon": 13.1000},
	"sabaudia": {"name": "Sabaudia", "next": "", "prev": "circeo", "lat": 41.30010, "lon": 13.02520},
}
const LAYER_WORLD := 1

var zone_id := ""
var data := {}
var half := 400.0
var ground_img: Image
var map_tex: ImageTexture
var noise_t: NoiseTexture2D
var nrm_t: NoiseTexture2D
var bcent := []            # [Vector2 centro, raggio]
var start_pos := Vector3.ZERO
var start_yaw := 0.0
var exit_pos := Vector3.ZERO
var has_exit := false
var exit_label := ""
var landmark_pos := Vector3.ZERO
var landmark_name := ""
var spawns := []           # Vector3: punti per gli zombie
var items := []            # Vector3: punti per gli oggetti
var lake_c := Vector2(99999, 99999)
var lake_r := 0.0
var lake_body: StaticBody3D
var field_rect := Rect2()
var grass_mat: ShaderMaterial
var grass_mm: MultiMesh
var statics: StaticBody3D
var rng := RandomNumberGenerator.new()
var enter := []            # edifici visitabili scelti da Interiors.choose
var inter := {}            # risultato di Interiors.build: inter, rooms, spawns, boss_spot, lights
const Interiors = preload("res://scripts/interiors.gd")
const Market = preload("res://scripts/market.gd")
var market_i := -1
var market := {}           # il supermercato (zone conad): punti utili, vedi market.gd


func build(id: String) -> void:
	zone_id = id
	rng.seed = hash(id)
	var src := String(ZONES[id].get("data", id))
	var f := FileAccess.open("res://data/%s.json" % src, FileAccess.READ)
	data = JSON.parse_string(f.get_as_text())
	half = float(data["half"])
	var tex: Texture2D = load("res://data/%s_ground.png" % src)
	ground_img = tex.get_image()
	if ground_img.is_compressed():
		ground_img.decompress()
	ground_img.convert(Image.FORMAT_RGBA8)
	noise_t = Gen.noise_tex(0.02, 256, false, null, 5, 11)
	nrm_t = Gen.noise_tex(0.05, 256, true, null, 4, 12, 4.0)
	statics = StaticBody3D.new()
	statics.collision_layer = LAYER_WORLD
	add_child(statics)
	_index_buildings()
	_build_nav()
	_choose_points()
	if id == "bella_farnia":
		_make_field_and_lake()
	enter = Interiors.choose(self) if Interiors.NOTES.has(id) else []
	market_i = Market.pick(self) if src == "conad" else -1
	for e in enter:
		_paint_poly(PackedVector2Array(e["pts"]))
	if id == "sabaudia" and landmark_name != "":
		_paint(Rect2(), Vector2(landmark_pos.x, landmark_pos.z) + Vector2(-8, -12), 52.0, Color(0, 0, 0, 0))
	map_tex = ImageTexture.create_from_image(ground_img)
	_build_ground()
	_build_buildings()
	inter = Interiors.build(self, enter)
	if market_i >= 0:
		market = Market.build(self, market_i, id == "conad_notte")
		inter["lights"].append_array(market["lights"])
		inter["rooms"].append(market["room"])
		inter["spawns"].append_array(market["spawns"])
	_build_water()
	_build_trees()
	_build_grass()
	_build_lots()
	_build_props()
	_build_details()
	_build_bordi()
	_euc_centro = Vector2(INF, INF)   # al primo fotogramma si riempiono alberi vicini e moduli delle case


# ---------------------------------------------------------------- utilità

func _v2(a) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


# grafo delle strade per la freccia dell'obiettivo
var nav := AStar2D.new()


func _build_nav() -> void:
	var ids := {}
	for r in data["roads"]:
		var prev := -1
		var pts: Array = r["p"]
		for j in pts.size():
			var b := _v2(pts[j])
			# segmenti spezzati ogni ~8 m: il nodo più vicino è davvero sulla strada vicina
			var n := 1 if j == 0 else maxi(1, ceili(_v2(pts[j - 1]).distance_to(b) / 8.0))
			for s in n:
				var p := b if j == 0 else _v2(pts[j - 1]).lerp(b, float(s + 1) / n)
				var k := Vector2i(roundi(p.x * 2.0), roundi(p.y * 2.0))
				if not ids.has(k):
					ids[k] = ids.size()
					nav.add_point(ids[k], p)
				if prev >= 0 and prev != ids[k]:
					nav.connect_points(prev, ids[k])
				prev = ids[k]


# punti da seguire sulle strade da a verso b (vuoto se non c'è strada)
func route(a: Vector2, b: Vector2) -> PackedVector2Array:
	if nav.get_point_count() == 0:
		return PackedVector2Array()
	return nav.get_point_path(nav.get_closest_point(a), nav.get_closest_point(b))


func _index_buildings() -> void:
	for b in data["buildings"]:
		var c := Vector2.ZERO
		for p in b["p"]:
			c += _v2(p)
		c /= b["p"].size()
		var r := 0.0
		for p in b["p"]:
			r = maxf(r, c.distance_to(_v2(p)))
		bcent.append([c, r])


func near_building(p: Vector2, clearance: float) -> bool:
	for bc in bcent:
		if p.distance_to(bc[0]) < bc[1] + clearance:
			return true
	return false


## Vero se p è dentro un edificio o a meno di clearance dai suoi muri (near_building usa solo cerchi: troppo largo in piazza).
func in_building(p: Vector2, clearance: float) -> bool:
	for i in bcent.size():
		if p.distance_to(bcent[i][0]) > float(bcent[i][1]) + clearance:
			continue
		var poly := PackedVector2Array()
		for q in data["buildings"][i]["p"]:
			poly.append(_v2(q))
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
		for k in poly.size():
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()])) < clearance:
				return true
	return false


func road_dist(p: Vector2) -> float:
	return _road_dist_in(p, data["roads"])


func _roads_near(p: Vector2, r: float) -> Array:
	return data["roads"].filter(func(o): return _road_dist_in(p, [o]) < r)


func _road_dist_in(p: Vector2, roads: Array) -> float:
	var best := 1e9
	for r in roads:
		var pts: Array = r["p"]
		for i in pts.size() - 1:
			var a := _v2(pts[i])
			var b := _v2(pts[i + 1])
			var q := Geometry2D.get_closest_point_to_segment(p, a, b)
			best = minf(best, p.distance_to(q) - float(r["w"]) * 0.5)
	return best


func _dir_to(other: String) -> Vector2:
	var a: Dictionary = ZONES[zone_id]
	var b: Dictionary = ZONES[other]
	var c := cos(deg_to_rad(float(a["lat"])))
	return Vector2((float(b["lon"]) - float(a["lon"])) * c, -(float(b["lat"]) - float(a["lat"]))).normalized()


func _paint(rect: Rect2, circle_c: Vector2, circle_r: float, col: Color) -> void:
	var N := ground_img.get_width()
	var to_px := func(v: float) -> int: return int((v + half) / (2.0 * half) * N)
	if circle_r > 0.0:
		rect = Rect2(circle_c - Vector2(circle_r, circle_r), Vector2(circle_r, circle_r) * 2.0)
	for y in range(maxi(0, to_px.call(rect.position.y)), mini(N - 1, to_px.call(rect.end.y)) + 1):
		for x in range(maxi(0, to_px.call(rect.position.x)), mini(N - 1, to_px.call(rect.end.x)) + 1):
			if circle_r > 0.0:
				var wx := (x + 0.5) / N * 2.0 * half - half
				var wy := (y + 0.5) / N * 2.0 * half - half
				if Vector2(wx, wy).distance_to(circle_c) > circle_r:
					continue
			ground_img.set_pixel(x, y, col)


## Toglie l'erba sotto un riparo costruito dopo la mappa (suolo: fango nero).
func clear_grass(rect: Rect2) -> void:
	_paint(rect, Vector2.ZERO, 0.0, Color(0, 0, 0, 1))
	map_tex.update(ground_img)


## Pavimento degli interni: niente erba (classe "pietra" = nero).
func _paint_poly(poly: PackedVector2Array) -> void:
	var N := ground_img.get_width()
	var bb := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		bb = bb.expand(p)
	var k := N / (2.0 * half)
	for y in range(int((bb.position.y + half) * k), int((bb.end.y + half) * k) + 1):
		for x in range(int((bb.position.x + half) * k), int((bb.end.x + half) * k) + 1):
			var wpt := Vector2((x + 0.5) / k - half, (y + 0.5) / k - half)
			if x >= 0 and y >= 0 and x < N and y < N and Geometry2D.is_point_in_polygon(wpt, poly):
				ground_img.set_pixel(x, y, Color(0, 0, 0, 1))


# ---------------------------------------------------------------- punti chiave

func _choose_points() -> void:
	var z: Dictionary = ZONES[zone_id]
	var ends := []
	for r in data["roads"]:
		if not bool(r["paved"]) and String(r["kind"]) in ["footway", "path", "steps", "cycleway"]:
			continue
		var pts: Array = r["p"]
		for e in [pts[0], pts[pts.size() - 1]]:
			var p := _v2(e)
			if maxf(absf(p.x), absf(p.y)) > half - 20.0:
				ends.append(p)
	var pick := func(dir: Vector2) -> Vector2:
		var best := dir * (half - 20.0)
		var bd := -2.0
		for p in ends:
			var d: float = (p as Vector2).normalized().dot(dir)
			if d > bd:
				bd = d
				best = p
		return best
	if String(z["prev"]) != "":
		var e: Vector2 = pick.call(_dir_to(z["prev"]))
		var inward := -e.normalized()
		var s := e + inward * 12.0
		start_pos = Vector3(s.x, 0, s.y)
		start_yaw = atan2(inward.y, inward.x)
	else:
		start_pos = Vector3.ZERO
	if String(z["next"]) != "":
		var e2: Vector2 = pick.call(_dir_to(z["next"]))
		var x := e2 - e2.normalized() * 6.0
		exit_pos = Vector3(x.x, 0, x.y)
		has_exit = true
		exit_label = String(ZONES[z["next"]]["name"])
	landmark_name = ""
	for b in data["buildings"]:
		if String(b["name"]) == "Torre Civica":
			var c := Vector2.ZERO
			for p in b["p"]:
				c += _v2(p)
			c /= b["p"].size()
			landmark_pos = Vector3(c.x, 0, c.y)
			landmark_name = "Torre Civica"
	# punti lungo le strade per zombie e oggetti
	var along := []
	for r in data["roads"]:
		var pts: Array = r["p"]
		var acc := 0.0
		for i in pts.size() - 1:
			var a := _v2(pts[i])
			var b := _v2(pts[i + 1])
			var L := a.distance_to(b)
			var t := 0.0
			while t < L:
				acc += 1.0
				var p := a.lerp(b, t / L)
				if maxf(absf(p.x), absf(p.y)) < half - 25.0:
					along.append([p, (b - a).normalized(), float(r["w"])])
				t += 6.0
	for i in along.size():
		var j := rng.randi_range(0, along.size() - 1)
		var tmp = along[i]
		along[i] = along[j]
		along[j] = tmp
	for a in along:
		var p: Vector2 = a[0]
		if p.distance_to(Vector2(start_pos.x, start_pos.z)) < 45.0:
			continue
		if spawns.size() < 60:
			spawns.append(Vector3(p.x, 0, p.y))
		elif items.size() < 24:
			var side: Vector2 = Vector2(-a[1].y, a[1].x) * (float(a[2]) * 0.5 + 1.2)
			var q := p + side
			if not near_building(q, 1.0):
				items.append(Vector3(q.x, 0, q.y))


func _make_field_and_lake() -> void:
	var podere := Vector2.ZERO
	for b in data["buildings"]:
		if String(b["name"]).begins_with("Podere"):
			var c := Vector2.ZERO
			for p in b["p"]:
				c += _v2(p)
			podere = c / b["p"].size()
	var cands := []
	for gx in range(-300, 301, 15):
		for gy in range(-300, 301, 15):
			var p := Vector2(gx, gy)
			if not near_building(p, 30.0) and road_dist(p) > 12.0:
				cands.append(p)
	var field := podere + Vector2(40, 0)
	var bd := 1e9
	for p in cands:
		var d: float = p.distance_to(podere)
		if d > 30.0 and d < bd:
			bd = d
			field = p
	var lake := field + Vector2(90, 0)
	bd = 1e9
	for p in cands:
		var d: float = absf(p.distance_to(field) - 95.0) + p.length() * 0.05
		if d < bd and p.distance_to(field) > 60.0:
			bd = d
			lake = p
	field_rect = Rect2(field - Vector2(22, 15), Vector2(44, 30))
	lake_c = lake
	lake_r = 13.0
	_paint(field_rect.grow(2.0), Vector2.ZERO, 0.0, Color(0, 1, 0, 1))
	_paint(Rect2(), lake_c, lake_r + 4.0, Color(0.25, 0.5, 0, 1))
	start_pos = Vector3(field.x, 0, field.y)
	var to_lake := (lake - field).normalized()
	start_yaw = atan2(to_lake.y, to_lake.x) + 0.5


# ---------------------------------------------------------------- terreno

func _build_ground() -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(half * 2.0 + 900.0, half * 2.0 + 900.0)
	m.mesh = pm
	var mat := Gen.shader_mat(Shaders.GROUND)
	mat.set_shader_parameter("map_tex", map_tex)
	mat.set_shader_parameter("noise_tex", noise_t)
	mat.set_shader_parameter("nrm_tex", nrm_t)
	mat.set_shader_parameter("half_size", half)
	mat.set_shader_parameter("slice", 1.0 if zone_id == "bella_farnia" else 0.0)   # le altre zone aspettano l'approvazione
	if zone_id == "bella_farnia":
		for u in [["soil_tex", "farm_soil_col"], ["soil_nrm", "farm_soil_nor"], ["mud_tex", "brown_mud_dry_col"], ["dry_tex", "dry_mud_field_col"], ["gravel_tex", "bicolour_gravel_col"]]:
			mat.set_shader_parameter(String(u[0]), load("res://assets/textures/%s.jpg" % String(u[1])))
		mat.set_shader_parameter("field_box", Vector4(field_rect.position.x, field_rect.position.y, field_rect.end.x, field_rect.end.y))
		mat.set_shader_parameter("field_step", FILARI if Props.has("cocomero") else 1.25)
	m.material_override = mat
	add_child(m)
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	statics.add_child(cs)


# ---------------------------------------------------------------- edifici

func _build_buildings() -> void:
	var walls := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flat := SurfaceTool.new()
	flat.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiles := SurfaceTool.new()
	tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var town := zone_id == "sabaudia"
	var pal_town := [Color(0.8, 0.76, 0.68), Color(0.74, 0.7, 0.62), Color(0.84, 0.81, 0.74), Color(0.62, 0.4, 0.3), Color(0.77, 0.66, 0.5)]
	var pal_country := [Color(0.6, 0.35, 0.26), Color(0.75, 0.6, 0.42), Color(0.79, 0.75, 0.67), Color(0.55, 0.5, 0.44)]
	var n_walls := 0
	var n_glass := 0
	var n_tiles := 0
	var n_flat := 0
	var skip := {}
	for e in enter:
		skip[e["i"]] = true
	if market_i >= 0:
		skip[market_i] = true
	for bi in data["buildings"].size():
		if skip.has(bi):
			continue
		var b: Dictionary = data["buildings"][bi]
		var pts := []
		for p in b["p"]:
			pts.append(_v2(p))
		var poly := PackedVector2Array(pts)
		var fp := absf(_area(poly))
		var h := float(b["h"])
		var name := String(b["name"])
		var kind := String(b["type"])
		var greenhouse := kind == "greenhouse" or (not town and kind == "yes" and fp > 380.0 and h <= 8.5)
		var style := 1.0 if town else 0.0
		var col: Color = (pal_town if town else pal_country)[rng.randi_range(0, (pal_town if town else pal_country).size() - 1)]
		var near_sq := town and landmark_name != "" and _centroid(pts).distance_to(Vector2(landmark_pos.x, landmark_pos.z)) < 120.0
		if near_sq:
			col = Color(0.86, 0.82, 0.72).darkened(rng.randf() * 0.08)   # travertino della città di fondazione
		if name == "Torre Civica":
			style = 3.0
			col = Color(0.85, 0.82, 0.75)
			tower_pts = pts
			h -= 9.0   # il fusto; sopra c'è la loggia campanaria (_build_civic)
			tower_h = h
		elif kind == "church" or kind == "townhall" or kind == "civic":
			col = Color(0.83, 0.79, 0.71)
		if greenhouse:
			h = 3.4
		var seed := rng.randf() * 10.0
		var target := glass if greenhouse else walls
		var per := 0.0
		# tetto
		var pitched := not town and not greenhouse and pts.size() == 4 and fp < 320.0
		# Bella Farnia (M2.1): case coloniche con intonaco CC0, finestre e porta in 3D, gronda, colmo e cornicione
		var casa := pitched and zone_id == "bella_farnia" and CASE_M21
		var porta_i := _casa_porta(pts, poly) if casa else -1
		var tinta_i := int(seed * 7.0) % 4
		for i in pts.size():
			var a: Vector2 = pts[i]
			var c: Vector2 = pts[(i + 1) % pts.size()]
			var L := a.distance_to(c)
			var e := (c - a) / maxf(L, 0.001)
			var nrm := Vector3(e.y, 0, -e.x)
			var q := [Vector3(a.x, 0, a.y), Vector3(c.x, 0, c.y), Vector3(c.x, h, c.y), Vector3(a.x, h, a.y)]
			var uv := [Vector2(per, 0), Vector2(per + L, 0), Vector2(per + L, h), Vector2(per, h)]
			var uv2 := Vector2(style, seed)
			if casa:
				var Lq := roundf(L * 10.0)
				uv = [Vector2(0, 0), Vector2(L, 0), Vector2(L, h), Vector2(0, h)]
				uv2 = Vector2(4.0 + (0.5 if i == porta_i else 0.0) + tinta_i * 0.1, Lq)
				_moduli_muro(a, c, h, Lq, i == porta_i, tinta_i, poly)
			_emit(target, [q[0], q[1], q[2]], [uv[0], uv[1], uv[2]], nrm, col, uv2)
			_emit(target, [q[0], q[2], q[3]], [uv[0], uv[2], uv[3]], nrm, col, uv2)
			for k in [0, 1, 2, 0, 2, 3]:
				faces.append(q[k])
			per += L
		if greenhouse:
			n_glass += 1
		else:
			n_walls += 1
		if casa:
			_tetto_casa(pts, h, tiles, walls, col, seed, faces)
			n_tiles += 1
		elif pitched:
			_gable_roof(pts, h, tiles, walls, col, seed, faces)
			n_tiles += 1
		else:
			var idx := Geometry2D.triangulate_polygon(poly)
			var dst := glass if greenhouse else flat
			for t in range(0, idx.size() - 2, 3):
				var tv := []
				var tu := []
				for k in 3:
					var p: Vector2 = pts[idx[t + k]]
					tv.append(Vector3(p.x, h, p.y))
					tu.append(p * 0.25)
					faces.append(Vector3(p.x, h, p.y))
				_emit(dst, tv, tu, Vector3.UP)
			if not greenhouse:
				n_flat += 1
	var wm := Gen.shader_mat(Shaders.FACADE)
	wm.set_shader_parameter("slice", 1.0 if zone_id == "bella_farnia" else 0.0)
	wm.set_shader_parameter("noise_tex", noise_t)
	wm.set_shader_parameter("nrm_tex", nrm_t)
	if zone_id == "bella_farnia":
		wm.set_shader_parameter("plaster_tex", load("res://assets/textures/white_plaster_col.jpg"))
		wm.set_shader_parameter("plaster_nrm", load("res://assets/textures/white_plaster_nor.jpg"))
	if n_walls > 0:
		walls.generate_tangents()
		_add_mesh(walls.commit(), wm, true)
	if n_flat > 0:
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = Gen.noise_tex(0.03, 256, false, Gen.ramp([Color(0.32, 0.31, 0.29), Color(0.5, 0.48, 0.45)], [0.0, 1.0]))
		fm.roughness = 0.95
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_add_mesh(flat.commit(), fm, true)
	if n_tiles > 0 and zone_id == "bella_farnia" and CASE_M21:
		var tt := Gen.shader_mat(Shaders.TETTO)
		tt.set_shader_parameter("tile_tex", load("res://assets/textures/clay_roof_tiles_col.jpg"))
		tt.set_shader_parameter("tile_nrm", load("res://assets/textures/clay_roof_tiles_nor.jpg"))
		tt.set_shader_parameter("noise_tex", noise_t)
		_add_mesh(tiles.commit(), tt, true)
		_moduli_casa_mm()
	elif n_tiles > 0:
		var tm := StandardMaterial3D.new()
		tm.albedo_texture = Gen.noise_tex(0.08, 256, false, Gen.ramp([Color(0.3, 0.11, 0.07), Color(0.55, 0.24, 0.15), Color(0.42, 0.18, 0.11)], [0.0, 0.6, 1.0]))
		tm.uv1_scale = Vector3(0.6, 0.6, 1)
		tm.roughness = 0.85
		tm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_add_mesh(tiles.commit(), tm, true)
	if n_glass > 0:
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color(0.82, 0.88, 0.84, 0.42)
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.cull_mode = BaseMaterial3D.CULL_DISABLED
		gm.roughness = 0.25
		gm.albedo_texture = Gen.noise_tex(0.04, 128, false, Gen.ramp([Color(1, 1, 1, 1), Color(0.75, 0.72, 0.62, 1)], [0.0, 1.0]))
		var gmi := _add_mesh(glass.commit(), gm, false)
		gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if faces.size() > 0:
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		statics.add_child(cs)
	if town and landmark_name != "":
		_build_civic()


var tower_pts := []
var tower_h := 0.0


func _centroid(pts: Array) -> Vector2:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	return c / maxf(1, pts.size())


## Sabaudia: la Torre Civica vera (loggia campanaria aperta, campana, orologi, cornici) e i portici
## in travertino sui lati degli edifici che guardano la Piazza del Comune.
func _build_civic() -> void:
	var trav := Gen.mat(Color(0.86, 0.82, 0.72), 0.85)
	var trav_dark := Gen.mat(Color(0.7, 0.66, 0.57), 0.9)
	if tower_pts.size() >= 3:
		var li := 0
		var ll := 0.0
		for i in tower_pts.size():
			var L: float = (tower_pts[(i + 1) % tower_pts.size()] - tower_pts[i]).length()
			if L > ll:
				ll = L
				li = i
		var ax: Vector2 = (tower_pts[(li + 1) % tower_pts.size()] - tower_pts[li]).normalized()
		var ay := Vector2(-ax.y, ax.x)
		var mn := Vector2(1e9, 1e9)
		var mx := Vector2(-1e9, -1e9)
		for p in tower_pts:
			var l := Vector2((p as Vector2).dot(ax), (p as Vector2).dot(ay))
			mn = mn.min(l)
			mx = mx.max(l)
		var sz := mx - mn
		var c := ax * (mn.x + mx.x) * 0.5 + ay * (mn.y + mx.y) * 0.5
		var root := Node3D.new()
		add_child(root)
		root.position = Vector3(c.x, tower_h, c.y)
		root.rotation.y = -atan2(ax.y, ax.x)
		var hx := sz.x * 0.5
		var hz := sz.y * 0.5
		var box := func(pos: Vector3, size: Vector3, mat: Material) -> void:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = size
			mi.mesh = bm
			mi.material_override = mat
			mi.position = pos
			root.add_child(mi)
		box.call(Vector3(0, 0.3, 0), Vector3(sz.x + 1.0, 0.6, sz.y + 1.0), trav_dark)        # cornice
		for sx in [-1, 1]:                                                                         # pilastri della loggia
			for sz2 in [-1, 1]:
				box.call(Vector3(sx * (hx - 0.9), 3.9, sz2 * (hz - 0.9)), Vector3(1.8, 7.2, 1.8), trav)
		box.call(Vector3(0, 7.9, 0), Vector3(sz.x + 0.8, 0.9, sz.y + 0.8), trav_dark)        # architrave
		box.call(Vector3(0, 8.6, 0), Vector3(sz.x - 0.6, 0.5, sz.y - 0.6), trav)               # copertura
		for k in 4:                                                                                # parapetto con colonnine
			var side := Vector3([1, -1, 0, 0][k] * hx, 1.2, [0, 0, 1, -1][k] * hz)
			var along := Vector3(0, 0, 1) if k < 2 else Vector3(1, 0, 0)
			var span := sz.y if k < 2 else sz.x
			box.call(side, Vector3(0.4, 0.2, 0.4) + along * (span - 3.6), trav_dark)
		# la campana di bronzo appesa a una trave
		box.call(Vector3(0, 7.2, 0), Vector3(sz.x - 2.4, 0.4, 0.4), Gen.mat(Color(0.25, 0.2, 0.15), 0.7))
		var bell := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 0.9
		bc.bottom_radius = 1.9
		bc.height = 2.6
		bell.mesh = bc
		bell.material_override = Gen.mat(Color(0.5, 0.36, 0.16), 0.35, 0.85)
		bell.position = Vector3(0, 5.6, 0)
		root.add_child(bell)
		# orologi sui quattro lati, sotto la loggia
		var face := Gen.mat(Color(0.92, 0.9, 0.84), 0.6)
		var iron := Gen.mat(Color(0.08, 0.08, 0.08), 0.5)
		for k in 4:
			var n := Vector3([1, -1, 0, 0][k], 0, [0, 0, 1, -1][k])
			var d := (hx if k < 2 else hz) + 0.06
			var cl := Node3D.new()
			root.add_child(cl)
			cl.position = n * d + Vector3(0, -3.2, 0)
			cl.look_at_from_position(cl.position, cl.position + n, Vector3.UP)
			var disc := CylinderMesh.new()
			disc.top_radius = 1.6
			disc.bottom_radius = 1.6
			disc.height = 0.1
			var dm := MeshInstance3D.new()
			dm.mesh = disc
			dm.material_override = face
			dm.rotation.x = PI / 2
			cl.add_child(dm)
			var rim := TorusMesh.new()
			rim.inner_radius = 1.55
			rim.outer_radius = 1.75
			var rmi := MeshInstance3D.new()
			rmi.mesh = rim
			rmi.material_override = iron
			rmi.rotation.x = PI / 2
			cl.add_child(rmi)
			for hand in [[1.1, 0.15, -0.6], [0.75, 0.2, 1.9]]:   # lancette ferme all'ora del bagliore
				var hm := MeshInstance3D.new()
				var hb := BoxMesh.new()
				hb.size = Vector3(0.12, hand[0], 0.05)
				hm.mesh = hb
				hm.material_override = iron
				hm.rotation.z = hand[2]
				hm.position = Vector3(-sin(hand[2]), cos(hand[2]), -0.1) * hand[0] * 0.5
				cl.add_child(hm)
	# portici: colonne a 3 m dalla facciata sui lati rivolti verso la piazza
	var sq := Vector2(landmark_pos.x, landmark_pos.z)
	var cols := []
	# colonne su un livello a parte (16): fermano chi cammina, non le bolle né la mira
	var pillars := StaticBody3D.new()
	pillars.collision_layer = 16
	add_child(pillars)
	for bi in data["buildings"].size():
		var b: Dictionary = data["buildings"][bi]
		if String(b["name"]) == "Torre Civica" or market_i == bi:
			continue
		var pts := []
		for p in b["p"]:
			pts.append(_v2(p))
		var cc := _centroid(pts)
		if cc.distance_to(sq) > 130.0 or float(b["h"]) < 6.0:
			continue
		for i in pts.size():
			var a: Vector2 = pts[i]
			var e: Vector2 = pts[(i + 1) % pts.size()]
			var L := a.distance_to(e)
			if L < 9.0:
				continue
			var dir := (e - a) / L
			var nrm := Vector2(dir.y, -dir.x)
			if nrm.dot((a + e) * 0.5 - cc) < 0.0:
				nrm = -nrm
			if nrm.dot((sq - (a + e) * 0.5).normalized()) < 0.35:
				continue
			var n := int(L / 3.6)
			for k in n + 1:
				var p := a.lerp(e, (k + 0.5) / (n + 1)) + nrm * 3.0
				cols.append(Vector3(p.x, 0, p.y))
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = Vector3(0.6, 4.6, 0.6)
				cs.shape = bs
				cs.position = Vector3(p.x, 2.3, p.y)
				pillars.add_child(cs)
			# copertura del portico
			var slab := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(L, 0.5, 3.4)
			slab.mesh = sb
			slab.material_override = trav_dark
			var mid := (a + e) * 0.5 + nrm * 1.6
			slab.position = Vector3(mid.x, 4.85, mid.y)
			slab.rotation.y = -atan2(dir.y, dir.x)
			add_child(slab)
	if cols.size() > 0:
		var cm := BoxMesh.new()
		cm.size = Vector3(0.6, 4.6, 0.6)
		var xf := []
		for p in cols:
			xf.append(Transform3D(Basis(), p + Vector3(0, 2.3, 0)))
		_multimesh(cm, trav, xf, false)   # niente ombre: davanti alla Torre gli FPS crollavano


func _gable_roof(pts: Array, h: float, tiles: SurfaceTool, walls: SurfaceTool, col: Color, seed: float, faces: PackedVector3Array) -> void:
	var l01: float = pts[0].distance_to(pts[1])
	var l12: float = pts[1].distance_to(pts[2])
	var o := 0 if l01 < l12 else 1
	var a: Vector2 = pts[o]
	var b: Vector2 = pts[o + 1]
	var c: Vector2 = pts[(o + 2) % 4]
	var d: Vector2 = pts[(o + 3) % 4]
	var rh := h + clampf(minf(l01, l12) * 0.32, 1.2, 3.0)
	var m1 := (a + b) * 0.5
	var m2 := (c + d) * 0.5
	var A := Vector3(a.x, h, a.y)
	var B := Vector3(b.x, h, b.y)
	var C := Vector3(c.x, h, c.y)
	var D := Vector3(d.x, h, d.y)
	var M1 := Vector3(m1.x, rh, m1.y)
	var M2 := Vector3(m2.x, rh, m2.y)
	for tri in [[B, C, M2], [B, M2, M1], [D, A, M1], [D, M1, M2]]:
		var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
		if n.y < 0.0:
			n = -n
		var tu := []
		for v in tri:
			tu.append(Vector2(v.x + v.z, v.y * 1.6))
			faces.append(v)
		_emit(tiles, tri, tu, n)
	for tri in [[A, B, M1], [C, D, M2]]:
		var e: Vector3 = (tri[1] - tri[0]).normalized()
		var n2 := Vector3(e.z, 0, -e.x)
		var tu2 := []
		for v in tri:
			tu2.append(Vector2(v.x + v.z, v.y))
		_emit(walls, tri, tu2, n2, col, Vector2(9.0, seed))


# ---------------------------------------------------------------- case coloniche di Bella Farnia (M2.1)
## Moduli 3D della Asset Factory (finestra_casa: 0 aperta, 1 chiusa, 2 rotta, 3 porta; gronda_casa: 0 colmo, 1 cornicione)
## in MultiMesh, una per modulo, riempite con quelli entro il loro raggio dalla camera (_aggiorna_vicini).
## Regole inventate (OSM non ha finestre): una finestra ogni ~3,2 m, due piani, la porta sul muro di gronda verso la strada.
## Spento finché le case non sono state guardate nel gioco: il 3/12 la finestra delle prove non veniva disegnata.
const CASE_M21 := false
const CASA_TINTE := [Color(0.27, 0.34, 0.26, 0.8), Color(0.34, 0.23, 0.15, 0.75), Color(0.36, 0.38, 0.37, 0.75), Color(1, 1, 1, 0.0)]
var _mod_casa := [[], [], [], [], [], []]   # per modulo: [Transform3D, Color]


## Il muro di gronda (lato lungo) più vicino a una strada: lì c'è la porta. -1 se la casa non è un rettangolo.
func _casa_porta(pts: Array, poly: PackedVector2Array) -> int:
	var l01: float = (pts[0] as Vector2).distance_to(pts[1])
	var l12: float = (pts[1] as Vector2).distance_to(pts[2])
	var o := 0 if l01 < l12 else 1
	var best := -1
	var bd := INF
	for i in [(o + 1) % 4, (o + 3) % 4]:
		var a: Vector2 = pts[i]
		var c: Vector2 = pts[(i + 1) % 4]
		var e := (c - a).normalized()
		var fuori := Vector2(e.y, -e.x)
		var mid := (a + c) * 0.5
		if Geometry2D.is_point_in_polygon(mid + fuori * 0.3, poly):
			fuori = -fuori
		var d := road_dist(mid + fuori * 4.0)
		if d < bd:
			bd = d
			best = i
	return best


func _variante_finestra(i: int, k: int, Lq: float) -> int:
	var hv := int(fmod(i * 7.0 + k * 13.0 + Lq, 10.0))   # la stessa regola in Shaders.FACADE (casa_colonica)
	if hv < 5:
		return 0
	return 2 if hv == 8 else 1


func _moduli_muro(a: Vector2, c: Vector2, h: float, Lq: float, porta: bool, tinta_i: int, poly: PackedVector2Array) -> void:
	var L := Lq * 0.1
	var e := (c - a).normalized()
	var fuori := Vector2(e.y, -e.x)
	if Geometry2D.is_point_in_polygon((a + c) * 0.5 + fuori * 0.3, poly):
		fuori = -fuori
	var o3 := Vector3(fuori.x, 0, fuori.y)
	var b := Basis(Vector3.UP.cross(o3), Vector3.UP, o3)
	var n := int(maxf(1.0, floorf((L - 0.8) / 3.2)))
	var sp := L / n
	var tinta: Color = CASA_TINTE[tinta_i]
	for k in 2:
		if 1.0 + k * 3.2 + 1.4 > h - 0.4:
			break
		for i in n:
			var p := a + e * ((i + 0.5) * sp)
			var m := _variante_finestra(i, k, Lq)
			var y := 1.0 + k * 3.2
			if porta and k == 0 and i == floori(n * 0.5):
				m = 3
				y = 0.0
			(_mod_casa[m] as Array).append([Transform3D(b, Vector3(p.x, y, p.y) + o3 * 0.004), tinta])


## Tetto a due falde con la gronda che sporge 0,5 m e 0,35 m sui timpani, spessore di 14 cm (intradosso e testate scuri
## nella facciata, stile 5), coppi a scala reale; colmo e cornicione come moduli.
func _tetto_casa(pts: Array, h: float, tiles: SurfaceTool, walls: SurfaceTool, col: Color, seed: float, faces: PackedVector3Array) -> void:
	const SPORTO := 0.5
	const TESTA := 0.35
	const SPESS := 0.14
	var l01: float = (pts[0] as Vector2).distance_to(pts[1])
	var l12: float = (pts[1] as Vector2).distance_to(pts[2])
	var o := 0 if l01 < l12 else 1
	var a: Vector2 = pts[o]
	var b: Vector2 = pts[o + 1]
	var c: Vector2 = pts[(o + 2) % 4]
	var d: Vector2 = pts[(o + 3) % 4]
	var half_w := minf(l01, l12) * 0.5
	var rh := h + clampf(minf(l01, l12) * 0.32, 1.2, 3.0)
	var m1 := (a + b) * 0.5
	var m2 := (c + d) * 0.5
	var ax := (m2 - m1).normalized()
	var ax3 := Vector3(ax.x, 0, ax.y)
	var tanp := (rh - h) / maxf(half_w, 0.5)
	var R0 := Vector3(m1.x, rh, m1.y) - ax3 * TESTA
	var R1 := Vector3(m2.x, rh, m2.y) + ax3 * TESTA
	var tinta := Color(1, 1, 1).darkened(fmod(seed * 3.3, 1.0) * 0.25)
	var dn := Vector3(0, -SPESS, 0)
	var sty := Vector2(5.0, seed)
	for side in [[b, c], [a, d]]:
		var p0: Vector2 = side[0]
		var p1: Vector2 = side[1]
		var fuori := (p0 - m1).normalized()
		var f3 := Vector3(fuori.x, 0, fuori.y)
		var drop := Vector3(0, -SPORTO * tanp, 0)
		var E0 := Vector3(p0.x, h, p0.y) + f3 * SPORTO + drop - ax3 * TESTA
		var E1 := Vector3(p1.x, h, p1.y) + f3 * SPORTO + drop + ax3 * TESTA
		var nrm := (E1 - E0).cross(R0 - E0).normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		var giu := (E0 - R0) - ax3 * (E0 - R0).dot(ax3)
		giu = giu.normalized()
		var tu := func(v: Vector3) -> Vector2:
			return Vector2(v.dot(ax3), (v - R0).dot(giu)) / 3.5
		for tri in [[R0, R1, E1], [R0, E1, E0]]:
			_emit(tiles, tri, [tu.call(tri[0]), tu.call(tri[1]), tu.call(tri[2])], nrm, tinta)
			for v in tri:
				faces.append(v)
		var z2 := [Vector2.ZERO, Vector2(1, 0), Vector2(1, 1)]
		_emit(walls, [R0 + dn, R1 + dn, E1 + dn], z2, -nrm, col, sty)
		_emit(walls, [R0 + dn, E1 + dn, E0 + dn], z2, -nrm, col, sty)
		for q in [[E0, E1, f3], [R0, E0, -ax3], [R1, E1, ax3]]:
			var A: Vector3 = q[0]
			var B: Vector3 = q[1]
			_emit(walls, [A, B, B + dn], z2, q[2] as Vector3, col, sty)
			_emit(walls, [A, B + dn, A + dn], z2, q[2] as Vector3, col, sty)
		# cornicione sotto la gronda, a moduli di circa 1 m
		var Lw := p0.distance_to(p1)
		var ns := maxi(1, roundi(Lw))
		var ew := (p1 - p0) / Lw
		var bc := Basis(Vector3.UP.cross(f3) * (Lw / ns), Vector3.UP, f3)
		for j in ns:
			var pp := p0 + ew * ((j + 0.5) * Lw / ns)
			(_mod_casa[5] as Array).append([Transform3D(bc, Vector3(pp.x, h, pp.y) + f3 * 0.004), Color(1, 1, 1, 0)])
	# colmo
	var Lr := R0.distance_to(R1)
	var nr := maxi(1, roundi(Lr))
	var br := Basis(ax3 * (Lr / nr), Vector3.UP, ax3.cross(Vector3.UP))
	for j in nr:
		(_mod_casa[4] as Array).append([Transform3D(br, R0 + ax3 * ((j + 0.5) * Lr / nr)), Color(1, 1, 1, 0)])
	for tri in [[Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), Vector3(m1.x, rh, m1.y)], [Vector3(c.x, h, c.y), Vector3(d.x, h, d.y), Vector3(m2.x, rh, m2.y)]]:
		var e3: Vector3 = (tri[1] - tri[0]).normalized()
		var n2 := Vector3(e3.z, 0, -e3.x)
		var tu2 := []
		for v in tri:
			tu2.append(Vector2(v.x + v.z, v.y))
		_emit(walls, tri, tu2, n2, col, Vector2(9.0, seed))


## Le varianti di un GLB della Asset Factory in una superficie sola per variante, con il materiale nel colore (COLOR.r)
## e le tangenti per le normal map. Per Shaders.MODULO_CASA.
func _moduli_mesh(id: String) -> Array:
	var out := []
	if not Props.has(id):
		return out
	var inst: Node = (load("res://assets/props/%s.glb" % id) as PackedScene).instantiate()
	var per_nome := {}
	for nd in inst.find_children("*", "MeshInstance3D", true, false):
		per_nome[String(nd.name)] = (nd as MeshInstance3D).mesh
	inst.free()
	var k := 0
	while per_nome.has("var%d" % k):
		var src: Mesh = per_nome["var%d" % k]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in src.get_surface_count():
			var nome := String(src.surface_get_material(s).resource_name) if src.surface_get_material(s) != null else ""
			var band := 0.0
			if nome.contains("intonaco"):
				band = 0.33
			elif nome.contains("coppi"):
				band = 0.66
			elif nome.contains("vetro"):
				band = 1.0
			var arr := src.surface_get_arrays(s)
			var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var uu: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for i in ii:
				st.set_color(Color(band, 1.0, 0.0, 1.0))
				st.set_normal(nn[i])
				st.set_uv(uu[i])
				st.add_vertex(vv[i])
		st.generate_tangents()
		out.append(st.commit())
		k += 1
	return out


func _moduli_casa_mm() -> void:
	var meshes := _moduli_mesh("finestra_casa") + _moduli_mesh("gronda_casa")
	if meshes.size() < 6:
		return
	var mat := Gen.shader_mat(Shaders.MODULO_CASA)
	for u in [["wood_tex", "wood_shutter_col"], ["wood_nrm", "wood_shutter_nor"], ["plaster_tex", "white_plaster_col"], ["plaster_nrm", "white_plaster_nor"], ["tile_tex", "clay_roof_tiles_col"]]:
		mat.set_shader_parameter(String(u[0]), load("res://assets/textures/%s.jpg" % String(u[1])))
	for m in 6:
		var items: Array = _mod_casa[m]
		if items.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = meshes[m]
		mm.instance_count = items.size()
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var celle := {}
		for it in items:
			var o: Vector3 = (it[0] as Transform3D).origin
			var ck := Vector2i(floori(o.x / CELLA_VICINI), floori(o.z / CELLA_VICINI))
			if not celle.has(ck):
				celle[ck] = []
			(celle[ck] as Array).append(it)
		_vicini.append([mm, celle, 70.0 if m < 4 else 120.0])


## Gruppi che si riempiono solo vicino alla camera: [MultiMesh, celle {Vector2i: [[Transform3D, Color]]}, raggio].
const CELLA_VICINI := 40.0
var _vicini := []


func _aggiorna_vicini(c: Vector2) -> void:
	for g in _vicini:
		var mm: MultiMesh = g[0]
		var celle: Dictionary = g[1]
		var r: float = g[2]
		var r2 := r * r
		var n := 0
		var k0 := Vector2i(floori((c.x - r) / CELLA_VICINI), floori((c.y - r) / CELLA_VICINI))
		var k1 := Vector2i(floori((c.x + r) / CELLA_VICINI), floori((c.y + r) / CELLA_VICINI))
		for cx in range(k0.x, k1.x + 1):
			for cz in range(k0.y, k1.y + 1):
				var lista: Array = celle.get(Vector2i(cx, cz), [])
				for it in lista:
					var xf: Transform3D = it[0]
					if Vector2(xf.origin.x, xf.origin.z).distance_squared_to(c) < r2:
						mm.set_instance_transform(n, xf)
						mm.set_instance_custom_data(n, it[1] as Color)
						n += 1
		mm.visible_instance_count = n


## Aggiunge un triangolo con la faccia anteriore rivolta verso n
## (Godot considera anteriori le facce in senso orario viste da davanti).
func _emit(st: SurfaceTool, v: Array, uv: Array, n: Vector3, col = null, uv2 = null) -> void:
	var o := [0, 1, 2]
	if (v[1] - v[0]).cross(v[2] - v[0]).dot(n) > 0.0:
		o = [0, 2, 1]
	for k in o:
		st.set_normal(n)
		if col != null:
			st.set_color(col)
		if uv2 != null:
			st.set_uv2(uv2)
		st.set_uv(uv[k])
		st.add_vertex(v[k])


func _add_mesh(mesh: Mesh, mat: Material, shadows: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		s += a.x * b.y - b.x * a.y
	return s * 0.5


# ---------------------------------------------------------------- acqua

func _water_mat() -> ShaderMaterial:
	var m := Gen.shader_mat(Shaders.WATER)
	m.set_shader_parameter("nrm1", Gen.noise_tex(0.04, 256, true, null, 3, 21, 3.0))
	m.set_shader_parameter("nrm2", Gen.noise_tex(0.07, 256, true, null, 3, 22, 2.0))
	m.set_shader_parameter("ripple", Gen.noise_tex(0.03, 256, false, null, 4, 23))
	return m


func _build_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var faces := PackedVector3Array()
	var polys := []
	for w in data["water"]:
		var pts := []
		for p in w:
			pts.append(_v2(p))
		polys.append(pts)
	for pts in polys:
		_poly_surface(pts, 0.05, st)
		_wall_ring(pts, faces)
		any = true
	for ww in data["waterways"]:
		var wd := float(ww["w"])
		var line: Array = ww["p"]
		for i in line.size() - 1:
			var a := _v2(line[i])
			var b := _v2(line[i + 1])
			var e := (b - a).normalized()
			var s := Vector2(-e.y, e.x) * wd * 0.5
			var q := [a - s, b - s, b + s, a + s]
			var q3 := []
			for v in q:
				q3.append(Vector3(v.x, 0.04, v.y))
			_emit(st, [q3[0], q3[1], q3[2]], [q[0], q[1], q[2]], Vector3.UP)
			_emit(st, [q3[0], q3[2], q3[3]], [q[0], q[2], q[3]], Vector3.UP)
			any = true
			if wd >= 4.0:
				for side in [a - s, a + s]:
					var o: Vector2 = side
					var o2: Vector2 = o + (b - a)
					for v in [Vector3(o.x, -1, o.y), Vector3(o2.x, -1, o2.y), Vector3(o2.x, 2, o2.y), Vector3(o.x, -1, o.y), Vector3(o2.x, 2, o2.y), Vector3(o.x, 2, o.y)]:
						faces.append(v)
	if any:
		var mi := _add_mesh(st.commit(), _water_mat(), false)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if faces.size() > 0:
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		statics.add_child(cs)
	if lake_r > 0.0:
		_build_lake()


func _poly_surface(pts: Array, y: float, st: SurfaceTool) -> void:
	var idx := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
	for t in range(0, idx.size() - 2, 3):
		var tv := []
		var tu := []
		for k in 3:
			var p: Vector2 = pts[idx[t + k]]
			tv.append(Vector3(p.x, y, p.y))
			tu.append(p)
		_emit(st, tv, tu, Vector3.UP)


func _wall_ring(pts: Array, faces: PackedVector3Array) -> void:
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		for v in [Vector3(a.x, -1, a.y), Vector3(b.x, -1, b.y), Vector3(b.x, 2, b.y), Vector3(a.x, -1, a.y), Vector3(b.x, 2, b.y), Vector3(a.x, 2, a.y)]:
			faces.append(v)


func _build_lake() -> void:
	var pts := []
	var nz := FastNoiseLite.new()
	nz.seed = 5
	var bf := zone_id == "bella_farnia"
	var away := Vector2(start_pos.x, start_pos.z) - lake_c
	var radii := []
	for i in 48:
		var a := TAU * i / 48.0
		var r := lake_r * (1.0 + nz.get_noise_1d(i * 9.0) * 0.25)
		var dir := Vector2(cos(a), sin(a))
		if bf and absf(dir.angle_to(away)) > deg_to_rad(110.0):
			# Bella Farnia: dal lato opposto al campo l'acqua allaga la riva fin quasi alla strada (si legge da chi passa);
			# mai verso il campo, dove il giocatore riprende dopo il prologo (main.gd: lake_r + 3)
			var rr := r
			while rr < lake_r * 1.6 and road_dist(lake_c + dir * (rr + 0.5)) > 1.5 and not near_building(lake_c + dir * (rr + 0.5), 2.0):
				rr += 0.5
			r = maxf(r, rr)
		radii.append(r)
		pts.append(lake_c + dir * r)
	if bf and ground_img != null:
		_paint_poly(PackedVector2Array(pts))   # niente erba sull'acqua
		map_tex.update(ground_img)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_poly_surface(pts, 0.06, st)
	_add_mesh(st.commit(), _lake_mat() if zone_id == "bella_farnia" else _water_mat(), false)
	var faces := PackedVector3Array()
	_wall_ring(pts, faces)
	lake_body = StaticBody3D.new()
	lake_body.collision_layer = 0
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	lake_body.add_child(cs)
	add_child(lake_body)
	var l := OmniLight3D.new()
	l.light_color = Color(0.35, 1.0, 0.45)
	l.light_energy = 2.2
	l.omni_range = 22.0
	l.position = Vector3(lake_c.x, 1.2, lake_c.y)
	add_child(l)
	# canne e papiri sulla riva
	var reeds := []
	var tufts := []
	for i in 260:
		var a := rng.randf() * TAU
		var r := lake_r * rng.randf_range(0.82, 1.18)
		if bf:   # sulla riva vera, anche dove l'acqua è allargata
			var ra: float = radii[int(round(a / TAU * 48.0)) % 48]
			r = ra * rng.randf_range(0.85, 1.12)
		var p := lake_c + Vector2(cos(a), sin(a)) * r
		var hgt := rng.randf_range(1.3, 2.6)
		var tilt := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
		reeds.append(Transform3D(Basis.from_euler(tilt).scaled(Vector3(1, hgt, 1)), Vector3(p.x, 0, p.y)))
		if rng.randf() < 0.55:
			var top := Vector3(p.x, 0, p.y) + Basis.from_euler(tilt) * Vector3(0, hgt, 0)
			tufts.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), top))
	var rm := CylinderMesh.new()
	rm.top_radius = 0.008
	rm.bottom_radius = 0.02
	rm.height = 1.0
	rm.radial_segments = 4
	rm.rings = 1
	var rmesh := _shift_mesh(rm, 0.5)
	_multimesh(rmesh, Gen.mat(Color(0.35, 0.42, 0.2), 0.8), reeds, false)
	var tmat := Gen.mat(Color(0.45, 0.5, 0.25), 0.8)
	tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if zone_id == "bella_farnia":
		# papiri: un ventaglio di raggi sottili che ricadono, non un calice
		tmat.albedo_color = Color(0.42, 0.44, 0.24)
		_multimesh(_papiro_mesh(), tmat, tufts, false)
		return
	var tm := CylinderMesh.new()
	tm.top_radius = 0.22
	tm.bottom_radius = 0.0
	tm.height = 0.22
	tm.radial_segments = 9
	tm.rings = 1
	_multimesh(tm, tmat, tufts, false)


## Ombrella del papiro: 14 raggi a nastro che partono dalla cima del fusto e piegano in giù in punta.
func _papiro_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var n := 14
	for i in n:
		var az := TAU * i / n + r.randf_range(-0.15, 0.15)
		var el := r.randf_range(0.35, 1.05)   # quanto sale il raggio
		var lg := r.randf_range(0.28, 0.42)
		var d := Vector3(cos(az), 0, sin(az))
		var side := Vector3(-d.z, 0, d.x) * 0.018
		var p0 := Vector3.ZERO
		var p1 := (d * cos(el) + Vector3.UP * sin(el)) * lg * 0.6
		var p2 := p1 + (d * 0.9 + Vector3.DOWN * 0.45).normalized() * lg * 0.45   # la punta ricade
		var quad := [p0 - side * 0.3, p0 + side * 0.3, p1 + side, p1 - side]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(quad[k])
		for v in [p1 - side, p1 + side, p2]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()


## Il lago di Bella Farnia: stessa acqua, ma il verde di Uekenbahr acceso anche di giorno, perché si legga dalla riva nella nebbia.
func _lake_mat() -> ShaderMaterial:
	var code: String = Shaders.WATER
	code = code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode fog_disabled;\nuniform vec3 nebbia = vec3(0.5, 0.5, 0.48);")
	code = code.replace("(0.06 + smoothstep(0.6, 0.78, r) * 0.45)", "(0.42 + smoothstep(0.55, 0.78, r) * 0.5)")
	code = code.replace("ALBEDO = vec3(0.02, 0.04, 0.03);", "ALBEDO = vec3(0.03, 0.1, 0.05);")
	# la nebbia del mondo spegne il verde già a 15 m: qui ne passa una più rada, così il lago resta il bagliore da seguire
	code = code.replace("SPECULAR = 0.7;", "SPECULAR = 0.7;\n\tfloat fz = 1.0 - exp(-length(VERTEX) * 0.022);\n\tALBEDO = mix(ALBEDO, nebbia * 0.5, fz);\n\tEMISSION = mix(EMISSION, nebbia * 0.35, fz * 0.8);")
	if not code.contains("fog_disabled") or not code.contains("0.42 +"):
		push_warning("lago di Bella Farnia: Shaders.WATER è cambiato, il verde del lago non è stato acceso")
	var m := Gen.shader_mat(code)
	m.set_shader_parameter("nrm1", Gen.noise_tex(0.04, 256, true, null, 3, 21, 3.0))
	m.set_shader_parameter("nrm2", Gen.noise_tex(0.07, 256, true, null, 3, 22, 2.0))
	m.set_shader_parameter("ripple", Gen.noise_tex(0.03, 256, false, null, 4, 23))
	return m


func set_lake_solid(on: bool) -> void:
	if lake_body:
		lake_body.collision_layer = LAYER_WORLD if on else 0


func _shift_mesh(m: PrimitiveMesh, dy: float) -> ArrayMesh:
	var arr := m.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i].y += dy
	arr[Mesh.ARRAY_VERTEX] = v
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


## Le ripetizioni sono divise in celle: la scheda video scarta quelle fuori vista o oltre cam.far
## (prima ogni albero della mappa veniva disegnato sempre, anche nelle ombre).
const CELLA := 72.0


func _multimesh(mesh: Mesh, mat: Material, xforms: Array, shadows: bool, colors: Array = [], vista := 0.0, cella := CELLA) -> void:
	# poche facce in tutto: un disegno solo costa meno di decine di celle (misurato: circa 2,5 ms in più su Iris)
	var facce := mesh.get_faces().size() / 3
	if vista <= 0.0 and facce * xforms.size() < 60000:
		if xforms.size() > 0:
			_multimesh_cella(mesh, mat, xforms, shadows, colors, 0.0)
		return
	var celle := {}
	for i in xforms.size():
		var o: Vector3 = (xforms[i] as Transform3D).origin
		var k := Vector2i(floori(o.x / cella), floori(o.z / cella))
		if not celle.has(k):
			celle[k] = []
		(celle[k] as Array).append(i)
	for k in celle:
		var xf := []
		var co := []
		for i in celle[k]:
			xf.append(xforms[i])
			if colors.size() > 0:
				co.append(colors[i])
		_multimesh_cella(mesh, mat, xf, shadows, co, vista)


func _multimesh_cella(mesh: Mesh, mat: Material, xforms: Array, shadows: bool, colors: Array, vista: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors.size() > 0
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		if colors.size() > 0:
			mm.set_instance_color(i, colors[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = vista   # 0 = senza limite
	add_child(mi)


# ---------------------------------------------------------------- alberi

func _build_trees() -> void:
	var town := zone_id == "sabaudia"
	var trunks := []
	var crowns := []
	var crown_cols := []
	var shapes := []
	var start2 := Vector2(start_pos.x, start_pos.z)
	var add_tree := func(p: Vector2, pine: bool) -> void:
		if near_building(p, 2.5) or p.distance_to(lake_c) < lake_r + 5.0 or field_rect.grow(3.0).has_point(p):
			return
		if maxf(absf(p.x), absf(p.y)) > half + 60.0:
			return
		if maxf(absf(p.x), absf(p.y)) < half and road_dist(p) < 1.0:   # agli incroci finivano in mezzo alla strada
			return
		var hgt := rng.randf_range(10.0, 14.0) if pine else rng.randf_range(13.0, 20.0)
		var rad := rng.randf_range(0.22, 0.32) if pine else rng.randf_range(0.2, 0.3)
		var lean := Vector3(rng.randf_range(-0.07, 0.07), 0, rng.randf_range(-0.07, 0.07))
		var basis := Basis.from_euler(lean)
		trunks.append([Transform3D(basis.scaled(Vector3(rad, hgt, rad)), Vector3(p.x, 0, p.y)), pine])
		var top := Vector3(p.x, 0, p.y) + basis * Vector3(0, hgt, 0)
		var n := 5 if pine else 6
		for k in n:
			var off: Vector3
			var sc: Vector3
			if pine:
				var a := TAU * k / n + rng.randf() * 0.6
				off = Vector3(cos(a) * 2.4, rng.randf_range(-0.4, 0.4), sin(a) * 2.4) if k > 0 else Vector3(0, 0.5, 0)
				sc = Vector3(3.6, 1.7, 3.6) * rng.randf_range(0.85, 1.15)
			else:
				off = Vector3(rng.randf_range(-1.6, 1.6), -hgt * rng.randf_range(0.0, 0.42), rng.randf_range(-1.6, 1.6))
				sc = Vector3.ONE * rng.randf_range(2.6, 4.0) * Vector3(1, 1.25, 1)
			crowns.append([Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(sc), top + off), pine])
			crown_cols.append(Color(1, 1, 1).darkened(rng.randf() * 0.25))
		shapes.append([Vector3(p.x, hgt * 0.5, p.y), rad, hgt])
	if town:
		for t in data["trees"]:
			add_tree.call(Vector2(float(t[0]), float(t[1])), true)
		for r in data["roads"]:
			var nm := String(r["name"])
			if not (nm.begins_with("Corso") or nm.begins_with("Viale") or nm.begins_with("Via Principessa")):
				continue
			_along(r["p"], 13.0, float(r["w"]) * 0.5 + 2.2, true, func(p): add_tree.call(p, true))
	else:
		var idx := 0
		for r in data["roads"]:
			var nm := String(r["name"])
			var big := String(r["kind"]) in ["primary", "secondary", "tertiary", "unclassified"] or nm.contains("Migliara") or nm.contains("Strada") or nm.contains("Litoranea") or nm.contains("Diversivo")
			if not big:
				continue
			idx += 1
			_along(r["p"], 6.5, float(r["w"]) * 0.5 + 3.0, idx % 2 == 0, func(p): add_tree.call(p, false))
		for ww in data["waterways"]:
			_along(ww["p"], 7.0, float(ww["w"]) * 0.5 + 2.5, true, func(p): add_tree.call(p, false))
		for row in data["treeRows"]:
			_along(row, 6.0, 0.0, true, func(p): add_tree.call(p, false))
	# Bosco del Circeo: lecci e pini ovunque tranne sui sentieri, e boscaglia bassa
	if zone_id == "circeo":
		for k in 1100:
			var p := Vector2(rng.randf_range(-half, half), rng.randf_range(-half, half))
			if road_dist(p) > 2.5 and p.distance_to(start2) > 6.0:
				add_tree.call(p, rng.randf() < 0.35)
		var bush := SphereMesh.new()
		bush.radius = 1.0
		bush.height = 1.4
		bush.radial_segments = 7
		bush.rings = 4
		var bxf := []
		var bcol := []
		for k in 1600:
			var p := Vector2(rng.randf_range(-half, half), rng.randf_range(-half, half))
			if road_dist(p) < 1.2:
				continue
			var sc := rng.randf_range(0.5, 1.3)
			bxf.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(sc * 1.3, sc * 0.8, sc)), Vector3(p.x, sc * 0.35, p.y)))
			bcol.append(Color(0.75, 0.85, 0.7).darkened(rng.randf() * 0.4))
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(0.16, 0.24, 0.12)
		bm.vertex_color_use_as_albedo = true
		bm.roughness = 0.95
		_multimesh(bush, bm, bxf, false, bcol)
	# file di eucalipti ai bordi, per chiudere l'orizzonte nella nebbia
	if not town:
		for k in 220:
			var a := rng.randf() * TAU
			var p := Vector2(cos(a), sin(a)) * (half + rng.randf_range(15.0, 55.0))
			add_tree.call(p, false)
	# Bella Farnia: eucalipti veri della Asset Factory (le altre zone restano come prima, stesso consumo di rng)
	var veri := zone_id == "bella_farnia" and _eucalipti(trunks)
	# tronchi
	var pine_t := []
	var euc_t := []
	for t in trunks:
		(pine_t if t[1] else euc_t).append(t[0])
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.55
	cyl.bottom_radius = 1.0
	cyl.height = 1.0
	cyl.radial_segments = 8
	cyl.rings = 2
	var trunk_mesh := _shift_mesh(cyl, 0.5)
	if euc_t.size() > 0 and not veri:
		var bm := StandardMaterial3D.new()
		bm.albedo_texture = Gen.noise_tex(0.06, 128, false, Gen.ramp([Color(0.55, 0.53, 0.47), Color(0.78, 0.75, 0.68), Color(0.62, 0.55, 0.45)], [0.0, 0.5, 1.0]))
		bm.uv1_scale = Vector3(1, 4, 1)
		bm.roughness = 0.9
		_multimesh(trunk_mesh, bm, euc_t, true)
	if pine_t.size() > 0:
		var pm := StandardMaterial3D.new()
		pm.albedo_texture = Gen.noise_tex(0.09, 128, false, Gen.ramp([Color(0.2, 0.13, 0.09), Color(0.38, 0.25, 0.17)], [0.0, 1.0]))
		pm.uv1_scale = Vector3(1, 4, 1)
		pm.roughness = 0.95
		_multimesh(trunk_mesh, pm, pine_t, true)
	# chiome
	var euc_c := []
	var euc_col := []
	var pine_c := []
	var pine_col := []
	for i in crowns.size():
		if crowns[i][1]:
			pine_c.append(crowns[i][0])
			pine_col.append(crown_cols[i])
		else:
			euc_c.append(crowns[i][0])
			euc_col.append(crown_cols[i])
	var cluster := Gen.crossed_quads(1.5, 1.4, 3, -0.7)
	if euc_c.size() > 0 and not veri:
		var lm := Gen.shader_mat(Shaders.LEAVES)
		lm.set_shader_parameter("leaf_tex", Gen.leaf_texture([Color(0.33, 0.42, 0.37), Color(0.4, 0.48, 0.42), Color(0.26, 0.34, 0.3), Color(0.47, 0.54, 0.47)], 80, 7))
		_multimesh(cluster, lm, euc_c, true, euc_col)
	if pine_c.size() > 0:
		var pmat := Gen.shader_mat(Shaders.LEAVES)
		pmat.set_shader_parameter("leaf_tex", Gen.leaf_texture([Color(0.12, 0.2, 0.1), Color(0.17, 0.26, 0.13), Color(0.1, 0.16, 0.08)], 140, 9))
		pmat.set_shader_parameter("amp", 0.02)
		_multimesh(cluster, pmat, pine_c, true, pine_col)
	for s in shapes:
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = s[1] * 1.2
		cy.height = s[2]
		cs.shape = cy
		cs.position = s[0]
		statics.add_child(cs)


## Eucalipti di Bella Farnia (asset eucalipto, M2.1): var0..var2 vicini, l'ultima variante è quella lontana.
## Una MultiMesh per variante, riempita con gli alberi entro EUC_VICINO dalla camera (si rifà quando la camera si sposta
## di 10 m); gli altri vanno nella MultiMesh lontana. Ombre solo dai vicini.
const EUC_VICINO := 120.0
var _euc_alberi := []    # [Transform3D, variante, Color]
var _euc_mm := []        # MultiMesh: vicine per variante, poi la lontana
var _euc_centro := Vector2(INF, INF)


func _eucalipti(trunks: Array) -> bool:
	var parti := _eucalipto_mesh()
	if parti.is_empty():
		return false
	var meshes: Array = parti[0]
	var nvar := meshes.size() - 1
	var mat := Gen.shader_mat(Shaders.EUCALIPTO)
	mat.set_shader_parameter("bark_tex", load("res://assets/textures/bark_bluegum_col.jpg"))
	mat.set_shader_parameter("bark_nrm", load("res://assets/textures/bark_bluegum_nor.jpg"))
	mat.set_shader_parameter("leaf_tex", parti[1])
	var conta := []
	conta.resize(nvar)
	conta.fill(0)
	for t in trunks:
		var xf: Transform3D = t[0]
		var hgt := xf.basis.y.length()
		var o := xf.origin
		var hs := absi(hash(Vector2i(roundi(o.x * 10.0), roundi(o.z * 10.0))))
		var k := hs % nvar
		var yaw := float(hs % 6283) / 1000.0
		var sc := hgt / 17.0 * 1.15   # modelli di 16-21 m: alberi di 14-28 m, come i frangivento veri
		var asse := xf.basis.y.normalized()   # l'inclinazione del tronco (la base è scalata in modo non uniforme: niente orthonormalized)
		var b := Basis(Quaternion(Vector3.UP, asse)) * Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc)
		var tinta := Color(1, 1, 1).darkened(float(hs % 97) / 97.0 * 0.18).lerp(Color(1.05, 1.0, 0.85), float(hs % 13) / 13.0 * 0.3)
		_euc_alberi.append([Transform3D(b, o + Vector3(0, -0.1, 0)), k, tinta])
		conta[k] += 1
	for k in nvar + 1:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[k]
		mm.instance_count = _euc_alberi.size() if k == nvar else int(conta[k])
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_euc_mm.append(mm)
	_aggiorna_eucalipti(Vector2(start_pos.x, start_pos.z))
	return true


## Le varianti del GLB in una superficie sola (un disegno per variante): normali delle foglie tirate fuori dal centro
## della chioma (i piani non si leggono come piani) e occlusione cotta nel colore (dentro e sotto la chioma più scuro).
func _eucalipto_mesh() -> Array:
	if not Props.has("eucalipto"):
		return []
	var inst: Node = (load("res://assets/props/eucalipto.glb") as PackedScene).instantiate()
	var per_nome := {}
	var leaf_tex: Texture2D = null
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (n as MeshInstance3D).mesh
		per_nome[String(n.name)] = mesh
		for s in mesh.get_surface_count():
			var sm := mesh.surface_get_material(s)
			if sm is BaseMaterial3D and String(sm.resource_name).begins_with("foglie"):
				leaf_tex = (sm as BaseMaterial3D).albedo_texture
	inst.free()
	if leaf_tex == null or not per_nome.has("var0"):
		return []
	var out := []
	var k := 0
	while per_nome.has("var%d" % k):
		var src: Mesh = per_nome["var%d" % k]
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		for s in src.get_surface_count():
			var a := src.surface_get_arrays(s)
			var base := verts.size()
			verts.append_array(a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			uvs.append_array(a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
			var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in ii:
				idx.append(base + i)
		var cc := Vector3.ZERO
		var nf := 0
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for i in verts.size():
			if uvs[i].x > 1.5:
				cc += verts[i]
				nf += 1
				lo = lo.min(verts[i])
				hi = hi.max(verts[i])
		cc /= maxf(nf, 1)
		var ext := ((hi - lo) * 0.5).max(Vector3.ONE)
		var norms := PackedVector3Array()
		var cols := PackedColorArray()
		norms.resize(verts.size())
		cols.resize(verts.size())
		var nsrc: PackedVector3Array = PackedVector3Array()
		for s in src.get_surface_count():
			nsrc.append_array(src.surface_get_arrays(s)[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		for i in verts.size():
			var v := verts[i]
			if uvs[i].x > 1.5:
				var d := (v - cc) / ext
				norms[i] = (Vector3(d.x, d.y * 0.7, d.z).normalized() + Vector3(0, 0.55, 0)).normalized()
				var ao := clampf(d.length(), 0.0, 1.0)
				var sotto := clampf((v.y - lo.y) / maxf(hi.y - lo.y, 0.1), 0.0, 1.0)
				var g := lerpf(0.5, 1.05, ao) * lerpf(0.75, 1.0, sotto)
				cols[i] = Color(g, g, g)
			else:
				norms[i] = nsrc[i]
				var g2 := 0.82 if v.y > lo.y else 1.0   # rami dentro la chioma un po' in ombra
				cols[i] = Color(g2, g2, g2)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var stt := SurfaceTool.new()   # tangenti per la normal map della corteccia
		stt.create_from(am, 0)
		stt.generate_tangents()
		out.append(stt.commit())
		k += 1
	return [out, leaf_tex]


func _aggiorna_eucalipti(c: Vector2) -> void:
	_euc_centro = c
	var nvar := _euc_mm.size() - 1
	var n := []
	n.resize(nvar + 1)
	n.fill(0)
	var r2 := EUC_VICINO * EUC_VICINO
	for t in _euc_alberi:
		var xf: Transform3D = t[0]
		var k: int = t[1]
		if Vector2(xf.origin.x, xf.origin.z).distance_squared_to(c) > r2:
			k = nvar
		var mm: MultiMesh = _euc_mm[k]
		var j: int = n[k]
		mm.set_instance_transform(j, xf)
		mm.set_instance_color(j, t[2] as Color)
		n[k] = j + 1
	for k in nvar + 1:
		(_euc_mm[k] as MultiMesh).visible_instance_count = int(n[k])


func _process(_d: float) -> void:
	if _euc_mm.is_empty() and _vicini.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := Vector2(cam.global_position.x, cam.global_position.z)
	if p.distance_to(_euc_centro) > 10.0:
		_euc_centro = p
		if not _euc_mm.is_empty():
			_aggiorna_eucalipti(p)
		_aggiorna_vicini(p)


func _along(line: Array, step: float, offset: float, left: bool, fn: Callable) -> void:
	var carry := 0.0
	for i in line.size() - 1:
		var a := _v2(line[i])
		var b := _v2(line[i + 1])
		var L := a.distance_to(b)
		if L < 0.01:
			continue
		var e := (b - a) / L
		var n := Vector2(-e.y, e.x) * (offset if left else -offset)
		var t := carry
		while t < L:
			fn.call(a + e * t + n + Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.8, 0.8)))
			t += step * rng.randf_range(0.8, 1.2)
		carry = t - L


# ---------------------------------------------------------------- erba

func _build_grass() -> void:
	grass_mat = Gen.shader_mat(Shaders.GRASS)
	grass_mat.set_shader_parameter("map_tex", map_tex)
	grass_mat.set_shader_parameter("half_size", half)
	grass_mat.set_shader_parameter("hole_c", lake_c)
	grass_mat.set_shader_parameter("hole_r", lake_r + 1.0)
	grass_mm = MultiMesh.new()
	grass_mm.transform_format = MultiMesh.TRANSFORM_3D
	grass_mm.mesh = Gen.crossed_quads(0.6, 0.45, 3, 0.0)
	grass_mm.instance_count = 140 * 140
	for i in grass_mm.instance_count:
		grass_mm.set_instance_transform(i, Transform3D.IDENTITY)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = grass_mm
	mi.material_override = grass_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 10, 10000))
	add_child(mi)
	set_grass_quality(110)


func set_grass_quality(side: int) -> void:
	if grass_mm == null:
		return
	grass_mm.visible_instance_count = side * side
	grass_mat.set_shader_parameter("side", side)
	grass_mat.set_shader_parameter("fade_dist", side * 0.55 * 0.48)


# ---------------------------------------------------------------- lotti delle villette (storia.md LVL-01, SYS-ATM-03)

var lots := []   # [Vector2 centro, raggio]: esplora.gd non ci mette luoghi e indizi


## Bella Farnia: le case lungo il tragitto, anche quelle visitabili, hanno il loro lotto. Davanti alla strada un muretto con ringhiera e un varco tra due pilastri,
## sugli altri lati una siepe (si attraversa spingendo). OSM non ha le recinzioni: posizione e forma sono inventate.
func _build_lots() -> void:
	if zone_id != "bella_farnia" or not Props.has("muretto"):
		return
	var skip := {}
	for e in enter:
		skip[e["i"]] = true
	var muri := []
	var siepi := []
	var pil := []
	var canc := []
	var occupati := []
	# prima le case più vicine al tragitto del giocatore (partenza, lago, uscita): le altre stanno dietro la nebbia
	var tragitto := PackedVector2Array([Vector2(start_pos.x, start_pos.z)])
	for pr in [[start_pos, Vector3(lake_c.x, 0, lake_c.y)], [Vector3(lake_c.x, 0, lake_c.y), exit_pos]]:
		tragitto.append_array(route(Vector2(pr[0].x, pr[0].z), Vector2(pr[1].x, pr[1].z)))
		tragitto.append(Vector2(pr[1].x, pr[1].z))
	var ordine := []
	for bi in bcent.size():
		var dd := 1e9
		for k in tragitto.size() - 1:
			dd = minf(dd, (bcent[bi][0] as Vector2).distance_to(Geometry2D.get_closest_point_to_segment(bcent[bi][0], tragitto[k], tragitto[k + 1])))
		if dd < 130.0:
			ordine.append([dd, bi])
	ordine.sort_custom(func(p, q): return p[0] < q[0])
	for od in ordine:
		if lots.size() >= 46:
			break
		var bi: int = od[1]
		var b: Dictionary = data["buildings"][bi]
		var pts := []
		for p in b["p"]:
			pts.append(_v2(p))
		var area := absf(_area(PackedVector2Array(pts)))
		if pts.size() < 4 or area < 45.0 or area > 620.0 or float(b["h"]) > 11.0 or (String(b["name"]) != "" and not skip.has(bi)) or String(b["type"]) == "greenhouse":
			continue
		var c := _centroid(pts)
		if c.distance_to(lake_c) < lake_r + 45.0 or field_rect.grow(22.0).has_point(c) or c.distance_to(Vector2(exit_pos.x, exit_pos.z)) < 34.0:
			continue
		var vie := _roads_near(c, 60.0)   # solo le strade vicine: rifarlo con tutte per ogni modulo costava quasi 2 s di caricamento
		if vie.is_empty() or _road_dist_in(c, vie) > 32.0:
			continue
		# assi del lotto: il lato più lungo della casa
		var u := Vector2.RIGHT
		var bl := 0.0
		for i in pts.size():
			var d: Vector2 = pts[(i + 1) % pts.size()] - pts[i]
			if d.length() > bl:
				bl = d.length()
				u = d.normalized()
		var v := Vector2(-u.y, u.x)
		var hu := 0.0
		var hv := 0.0
		for p in pts:
			hu = maxf(hu, absf((p - c).dot(u)))
			hv = maxf(hv, absf((p - c).dot(v)))
		hu = ceilf(hu + 4.0)
		hv = ceilf(hv + 4.0)
		var r := Vector2(hu, hv).length()
		var libero := true
		for o in occupati:
			if c.distance_to(o[0]) < r + float(o[1]) - 7.0:
				libero = false
				break
		if not libero:
			continue
		# il lato che guarda la strada più vicina
		var lati := [[v, u, hv, hu], [-v, u, hv, hu], [u, v, hu, hv], [-u, v, hu, hv]]
		var fronte := 0
		var bd := 1e9
		for k in 4:
			var rd := _road_dist_in(c + lati[k][0] * float(lati[k][2]), vie)
			if rd < bd:
				bd = rd
				fronte = k
		if bd < 1.2:   # la strada passa nel lotto: si rinuncia
			continue
		occupati.append([c, r])
		lots.append([c, r])
		for k in 4:
			var n: Vector2 = lati[k][0]
			var t: Vector2 = lati[k][1]
			var dist: float = lati[k][2]
			var semi: float = lati[k][3]
			var yaw := -atan2(t.y, t.x)
			if n.dot(Vector2(sin(yaw), cos(yaw))) < 0.0:
				yaw += PI   # il davanti del modulo (+Z) guarda fuori
			# moduli da 2 m; sul davanti si parte dal varco di 3 m, così i pilastri toccano sempre il muro
			var ss := []
			if k == fronte:
				var s := 2.5
				while s <= semi + 0.01:
					ss.append(s)
					ss.append(-s)
					s += 2.0
			else:
				var s := -semi + 1.0
				while s <= semi - 1.0 + 0.01:
					ss.append(s)
					s += 2.0
			for s in ss:
				var q: Vector2 = c + n * dist + t * float(s)
				var salta := false
				for e in bcent.size():
					if e != bi and q.distance_to(bcent[e][0]) < float(bcent[e][1]) + 1.0:
						salta = true
						break
				if salta or _road_dist_in(q, vie) < 0.9 or maxf(absf(q.x), absf(q.y)) > half - 8.0:
					continue
				if k == fronte:
					var tf := Transform3D(Basis(Vector3.UP, yaw), Vector3(q.x, 0, q.y))
					muri.append(tf)
					_muro_basso(Vector3(2.0, 1.3, 0.22), tf)
					for d in [-0.75, 0.0, 0.75]:
						muri_celle[Vector2i(((q + t * float(d)) / 1.0).floor())] = true
				elif rng.randf() < 0.93:
					siepi.append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(1.04, rng.randf_range(0.85, 1.2), 1.0)), Vector3(q.x, 0, q.y)))
			if k == fronte:
				for sx in [-1.0, 1.0]:
					var qp: Vector2 = c + n * dist + t * (sx * 1.35)
					if _road_dist_in(qp, vie) > 0.6:
						var tf := Transform3D(Basis(Vector3.UP, yaw), Vector3(qp.x, 0, qp.y))
						pil.append(tf)
						_muro_basso(Vector3(0.36, 1.7, 0.36), tf)
						# un'anta del cancello rimasta aperta verso la casa
						if sx > 0.0:
							var giro := Basis(Vector3.UP, yaw + PI * 0.5 + rng.randf_range(0.1, 0.5))
							var pq: Vector2 = qp - t * (0.2 * sx) - n * 0.1
							canc.append(Transform3D(giro, Vector3(pq.x, 0, pq.y)))
	# senza ombre e solo da vicino (SYS-ATM-03); celle piccole, perché la distanza si misura dal centro della cella
	for g in [["muretto", muri], ["pilastro", pil], ["cancello", canc], ["siepe", siepi]]:
		for x in Props.parti(g[0]):
			_multimesh(x[0], x[1], g[1], false, [], 92.0, 36.0)


var muri_celle := {}   # celle da 1 m con un muretto: chi insegue lo scavalca (main.gd)


## Muretti e pilastri fermano solo chi cammina (livello 16, come le colonne di Sabaudia):
## proiettili e mira passano, gli zombie li scavalcano.
func _muro_basso(misura: Vector3, tf: Transform3D) -> void:
	if muri_bassi == null:
		muri_bassi = StaticBody3D.new()
		muri_bassi.collision_layer = 16
		muri_bassi.collision_mask = 0
		add_child(muri_bassi)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = misura
	cs.shape = bx
	cs.transform = tf.translated_local(Vector3(0, misura.y * 0.5, 0))
	muri_bassi.add_child(cs)


var muri_bassi: StaticBody3D = null


# ---------------------------------------------------------------- oggetti di scena

func _build_props() -> void:
	# auto abbandonate sulle strade asfaltate
	var cars := 0
	var tries := 0
	var car_cols := [Color(0.35, 0.33, 0.3), Color(0.5, 0.12, 0.1), Color(0.15, 0.2, 0.3), Color(0.6, 0.58, 0.52), Color(0.2, 0.25, 0.18)]
	var paved := []
	for r in data["roads"]:
		if bool(r["paved"]) and float(r["w"]) >= 5.0:
			paved.append(r)
	while cars < (12 if zone_id == "sabaudia" else 7) and tries < 400 and paved.size() > 0:
		tries += 1
		var r: Dictionary = paved[rng.randi_range(0, paved.size() - 1)]
		var pts: Array = r["p"]
		if pts.size() < 2:
			continue
		var i := rng.randi_range(0, pts.size() - 2)
		var a := _v2(pts[i])
		var b := _v2(pts[i + 1])
		var p := a.lerp(b, rng.randf())
		if p.distance_to(Vector2(start_pos.x, start_pos.z)) < 25.0 or maxf(absf(p.x), absf(p.y)) > half - 20.0:
			continue
		var e := (b - a).normalized()
		p += Vector2(-e.y, e.x) * rng.randf_range(-1.5, 1.5)
		var yaw := -atan2(e.y, e.x) + rng.randf_range(-0.5, 0.5)
		_car(Vector3(p.x, 0, p.y), yaw, car_cols[cars % car_cols.size()])
		cars += 1
	# rotoballe nei prati di campagna
	if zone_id != "sabaudia":
		var straw := StandardMaterial3D.new()
		straw.albedo_texture = Gen.noise_tex(0.15, 128, false, Gen.ramp([Color(0.45, 0.36, 0.17), Color(0.7, 0.6, 0.33)], [0.0, 1.0]))
		straw.roughness = 1.0
		var bale := CylinderMesh.new()
		bale.top_radius = 0.75
		bale.bottom_radius = 0.75
		bale.height = 1.2
		var placed := 0
		for k in 300:
			if placed >= 14:
				break
			var p := Vector2(rng.randf_range(-half + 30, half - 30), rng.randf_range(-half + 30, half - 30))
			if near_building(p, 8.0) or road_dist(p) < 4.0 or p.distance_to(lake_c) < 25.0 or field_rect.grow(4).has_point(p):
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = bale
			mi.material_override = straw
			mi.position = Vector3(p.x, 0.75, p.y)
			mi.rotation = Vector3(0, rng.randf() * TAU, PI / 2)
			add_child(mi)
			var cs := CollisionShape3D.new()
			var cy := CylinderShape3D.new()
			cy.radius = 0.75
			cy.height = 1.2
			cs.shape = cy
			cs.transform = mi.transform
			statics.add_child(cs)
			placed += 1
	# cocomeri
	if field_rect.size.x > 0.0:
		if Props.has("cocomero") and Props.has("pianta_cocomero"):
			_build_melons()
		else:
			_melons_old()
	# cartelli
	if has_exit:
		_sign(exit_pos + Vector3(0, 2.2, 0), exit_label.to_upper() + "  →")
	for b in data["buildings"]:
		var nm := String(b["name"])
		if nm.begins_with("Podere"):
			var c := Vector2.ZERO
			for p in b["p"]:
				c += _v2(p)
			c /= b["p"].size()
			_sign(Vector3(c.x, float(b["h"]) + 0.8, c.y), nm.to_upper())


## Campo di cocomeri di Bella Farnia (M2.1): filari ogni FILARI metri su aiuole rialzate (il suolo li disegna in GROUND),
## piante sdraiate con i tralci e cocomeri di cinque varianti (Asset Factory: cocomero, pianta_cocomero), tutto in MultiMesh e senza ombre.
## OSM non ha le colture: sesto d'impianto e varietà sono inventati (in Agro Pontino il cocomero si pianta a file larghe, su telo nero).
const FILARI := 1.8


func _build_melons() -> void:
	var frng := RandomNumberGenerator.new()
	frng.seed = hash("cocomeri") + 3
	var start2 := Vector2(start_pos.x, start_pos.z)
	var piante := [[], [], []]
	var frutti := [[], [], [], [], []]
	var pesi_p := [0.45, 0.4, 0.15]                    # rigogliosa, media, sofferente
	var pesi_f := [0.3, 0.34, 0.24, 0.04, 0.08]       # tondo scuro, a strisce, lungo, spaccato, marcio
	var y := field_rect.position.y + 0.6
	while y < field_rect.end.y - 0.3:
		var x := field_rect.position.x + frng.randf_range(0.2, 1.0)
		while x < field_rect.end.x - 0.4:
			var c := Vector2(x, y + frng.randf_range(-0.12, 0.12))
			var k := _pesca(frng, pesi_p)
			# a fine campo e lungo i bordi le piante soffrono di più
			if frng.randf() < 0.25 and (c.x - field_rect.position.x < 3.0 or field_rect.end.x - c.x < 3.0):
				k = 2
			var sc := frng.randf_range(0.75, 1.0)
			(piante[k] as Array).append(Transform3D(Basis(Vector3.UP, frng.randf() * TAU).scaled(Vector3(sc, sc * frng.randf_range(0.85, 1.15), sc)), Vector3(c.x, 0.0, c.y)))
			for n in _pesca(frng, [0.25, 0.5, 0.25]):
				var p := c + Vector2(frng.randf_range(-0.75, 0.75), frng.randf_range(-0.55, 0.55))
				if p.distance_to(start2) < 1.2:
					continue
				var f := _pesca(frng, pesi_f)
				var fs := frng.randf_range(0.82, 1.22) * (0.8 if f == 0 else 1.0)
				var b := Basis(Vector3.UP, frng.randf() * TAU) * Basis(Vector3.RIGHT, frng.randf_range(-0.1, 0.1))
				(frutti[f] as Array).append(Transform3D(b.scaled(Vector3.ONE * fs), Vector3(p.x, -0.015, p.y)))
			x += frng.randf_range(1.5, 2.0)
		y += FILARI
	var pp := Props.parti("pianta_cocomero")
	var fm: Material = null
	for k in mini(pp.size(), 3):
		if fm == null:
			var src: Material = pp[k][1]
			fm = src
			if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture != null:
				var sm := Gen.shader_mat(Shaders.FOGLIE_CAMPO)
				sm.set_shader_parameter("tex", (src as BaseMaterial3D).albedo_texture)
				sm.set_shader_parameter("lum", 1.15)
				fm = sm
		_multimesh_cella(pp[k][0], fm, piante[k], false, [], 95.0)   # un disegno per variante; dal centro del campo: oltre la nebbia si spegne
	var pf := Props.parti("cocomero")
	for k in mini(pf.size(), 5):
		_multimesh_cella(pf[k][0], _mat_bordi(pf[k][1]), frutti[k], false, [], 75.0)


func _pesca(r: RandomNumberGenerator, pesi: Array) -> int:
	var t := r.randf()
	for i in pesi.size():
		t -= float(pesi[i])
		if t <= 0.0:
			return i
	return pesi.size() - 1


# ---------------------------------------------------------------- bordi di Bella Farnia (M2.1)
## Erbacce, ortiche, tarassaco e arbusti CC0 lungo i cigli delle strade, i fossi e attorno al campo.
## Solo Bella Farnia, mai sulla carreggiata (distanza dal bordo misurata sui segmenti vicini), nessuna collisione,
## celle con visibility_range: le erbe piccole spariscono a 28 m, gli arbusti a 60 m. Un tipo, una variante: ogni variante
## in più era un disegno in più per cella (budget delle draw call di M2.1). L'erba alta la fa già GRASS. Posizioni inventate (OSM non le ha).
func _build_bordi() -> void:
	if zone_id != "bella_farnia" or not Props.has("erba_ciuffo_a"):
		return
	var brng := RandomNumberGenerator.new()
	brng.seed = hash("bordi") + 11
	var griglia := _griglia_strade(16.0)
	var case := {}   # edifici per cella da 16 m (near_building li scorre tutti: troppo lento per migliaia di punti)
	for i in bcent.size():
		var c: Vector2 = bcent[i][0]
		var r: float = float(bcent[i][1]) + 0.4
		for cx in range(floori((c.x - r) / 16.0), floori((c.x + r) / 16.0) + 1):
			for cy in range(floori((c.y - r) / 16.0), floori((c.y + r) / 16.0) + 1):
				var k := Vector2i(cx, cy)
				if not case.has(k):
					case[k] = []
				(case[k] as Array).append(i)
	var t0 := Time.get_ticks_msec()
	# tipi: [id, varianti usate, scala min, scala max]; un MultiMesh per variante e per cella
	var tipi := {
		"erbaccia": ["erbaccia", [0], 2.4, 3.8],
		"ortica": ["ortica", [4], 3.2, 4.8],
		"tarassaco": ["tarassaco", [0], 1.3, 2.0],
		"arbusto": ["arbusto_b", [0], 0.7, 1.05],
	}
	var xf := {}
	for t in tipi:
		xf[t] = []
	var metti := func(t: String, p: Vector2, yaw: float, inclina: float) -> void:
		var d: Array = tipi[t]
		var sc := brng.randf_range(float(d[2]), float(d[3]))
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, inclina)
		(xf[t] as Array).append([Transform3D(b.scaled(Vector3(sc, sc * brng.randf_range(0.8, 1.25), sc)), Vector3(p.x, 0.0, p.y)), brng.randi_range(0, (d[1] as Array).size() - 1)])
	var centro := Vector2(start_pos.x, start_pos.z)
	var libero := func(p: Vector2, margine: float) -> bool:
		# solo attorno alla scena campione e al tragitto del prologo (M2.1): il resto aspetta l'approvazione
		if p.distance_to(centro) > 240.0 or maxf(absf(p.x), absf(p.y)) > half - 4.0 or p.distance_to(lake_c) < lake_r + 1.5 or field_rect.has_point(p):
			return false
		if _bordo_dist(griglia, p) <= margine:
			return false
		for i in case.get(Vector2i(floori(p.x / 16.0), floori(p.y / 16.0)), []):
			if p.distance_to(bcent[i][0]) < float(bcent[i][1]) + 0.4:
				return false
		return true
	# cigli delle strade: fascia calpestata (erbacce, tarassaco, sassi) e più in là erba alta, ortiche a gruppi, arbusti
	for r in data["roads"]:
		var pts: Array = r["p"]
		var hw := float(r["w"]) * 0.5
		for i in pts.size() - 1:
			var a := _v2(pts[i])
			var b := _v2(pts[i + 1])
			var L := a.distance_to(b)
			if L < 0.5:
				continue
			var e := (b - a) / L
			var n := Vector2(-e.y, e.x)
			var d := brng.randf_range(0.0, 1.5)
			while d < L:
				for lato in [-1.0, 1.0]:
					var off := hw + brng.randf_range(0.25, 0.9)
					var p: Vector2 = a + e * (d + brng.randf_range(-0.6, 0.6)) + n * lato * off
					if libero.call(p, 0.2):
						var q := brng.randf()
						metti.call("erbaccia" if q < 0.55 else "tarassaco", p, brng.randf() * TAU, brng.randf_range(-0.12, 0.12))
					if brng.randf() < 0.75:
						var p2: Vector2 = a + e * (d + brng.randf_range(-0.8, 0.8)) + n * lato * (hw + brng.randf_range(0.9, 2.6))
						if libero.call(p2, 0.6):
							var q2 := brng.randf()
							if q2 < 0.2:
								for g in brng.randi_range(2, 4):   # le ortiche crescono a macchie
									metti.call("ortica", p2 + Vector2(brng.randf_range(-0.5, 0.5), brng.randf_range(-0.5, 0.5)), brng.randf() * TAU, brng.randf_range(-0.15, 0.15))
							elif q2 < 0.55:
								metti.call("erbaccia", p2, brng.randf() * TAU, brng.randf_range(-0.1, 0.1))
					if brng.randf() < 0.05:
						var p3: Vector2 = a + e * d + n * lato * (hw + brng.randf_range(2.6, 4.5))
						if libero.call(p3, 2.0):
							metti.call("arbusto", p3, brng.randf() * TAU, 0.0)
				d += brng.randf_range(1.3, 2.0)
	# fossi: sponde con erba alta e ortiche fitte, qualche arbusto
	for ww in data["waterways"]:
		var wp: Array = ww["p"]
		var whw := float(ww["w"]) * 0.5
		for i in wp.size() - 1:
			var a := _v2(wp[i])
			var b := _v2(wp[i + 1])
			var L := a.distance_to(b)
			if L < 0.5:
				continue
			var e := (b - a) / L
			var n := Vector2(-e.y, e.x)
			var d := 0.0
			while d < L:
				for lato in [-1.0, 1.0]:
					var p: Vector2 = a + e * (d + brng.randf_range(-0.4, 0.4)) + n * lato * (whw + brng.randf_range(0.2, 1.4))
					if libero.call(p, 0.5):
						metti.call("ortica" if brng.randf() < 0.6 else "erbaccia", p, brng.randf() * TAU, brng.randf_range(-0.2, 0.2))
					if brng.randf() < 0.1:
						var p3: Vector2 = a + e * d + n * lato * (whw + brng.randf_range(2.0, 3.5))
						if libero.call(p3, 2.0):
							metti.call("arbusto", p3, brng.randf() * TAU, 0.0)
				d += brng.randf_range(0.8, 1.3)
	# attorno al campo: capezzagna con erbacce, ortiche agli angoli, tarassaco
	var fr := field_rect.grow(1.2)
	var per := [fr.position, Vector2(fr.end.x, fr.position.y), fr.end, Vector2(fr.position.x, fr.end.y)]
	for k in 4:
		var a2: Vector2 = per[k]
		var b2: Vector2 = per[(k + 1) % 4]
		var t := 0.0
		var lk := a2.distance_to(b2)
		while t < lk:
			var p := a2.lerp(b2, t / lk) + Vector2(brng.randf_range(-0.9, 0.9), brng.randf_range(-0.9, 0.9))
			if libero.call(p, 0.3) and p.distance_to(Vector2(start_pos.x, start_pos.z)) > 3.0:
				var q := brng.randf()
				metti.call("erbaccia" if q < 0.5 else ("ortica" if q < 0.7 else "tarassaco"), p, brng.randf() * TAU, brng.randf_range(-0.15, 0.15))
			t += brng.randf_range(0.6, 1.1)
	for t in tipi:
		var d: Array = tipi[t]
		var parti := Props.parti(String(d[0]))
		var usate: Array = d[1]
		var vista := 60.0 if t == "arbusto" else 28.0
		for j in usate.size():
			var v: int = usate[j]
			if v >= parti.size():
				continue
			var m: Mesh = parti[v][0]
			var cen := m.get_aabb().get_center()
			var spost := Transform3D(Basis.IDENTITY, Vector3(-cen.x, -m.get_aabb().position.y, -cen.z))   # varianti non centrate (arbusto_b)
			var lista := []
			for x in xf[t]:
				if int(x[1]) == j:
					lista.append((x[0] as Transform3D) * spost)
			_multimesh(m, _mat_bordi(parti[v][1]), lista, false, [], vista, 32.0 if t != "arbusto" else 60.0)   # la distanza si misura dal centro della cella
	var tot := 0
	for t in xf:
		tot += (xf[t] as Array).size()
	print("bordi di Bella Farnia: %d piante e sassi in %d ms" % [tot, Time.get_ticks_msec() - t0])


## Materiali dei piccoli (erbe CC0, cocomeri): le erbe arrivano con alpha a pre-passo di profondità (costoso e ordinato male),
## qui a ritaglio e a due facce; niente filtro anisotropo né mappa delle normali (sull'Iris costavano 2 ms lungo la strada).
var _mat_piccoli := {}


func _mat_bordi(src: Material) -> Material:
	if not (src is BaseMaterial3D):
		return src
	if _mat_piccoli.has(src):
		return _mat_piccoli[src]
	var b := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
	if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		b.alpha_scissor_threshold = 0.5
		b.cull_mode = BaseMaterial3D.CULL_DISABLED
	b.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.normal_enabled = false
	_mat_piccoli[src] = b
	return b


## Segmenti delle strade per cella: la distanza dal bordo si misura solo sui vicini.
func _griglia_strade(cella: float) -> Dictionary:
	var g := {"cella": cella}
	for r in data["roads"]:
		var pts: Array = r["p"]
		var hw := float(r["w"]) * 0.5
		for i in pts.size() - 1:
			var a := _v2(pts[i])
			var b := _v2(pts[i + 1])
			var lo := Vector2i(floori((minf(a.x, b.x) - hw) / cella), floori((minf(a.y, b.y) - hw) / cella))
			var hi := Vector2i(floori((maxf(a.x, b.x) + hw) / cella), floori((maxf(a.y, b.y) + hw) / cella))
			for cx in range(lo.x, hi.x + 1):
				for cy in range(lo.y, hi.y + 1):
					var k := Vector2i(cx, cy)
					if not g.has(k):
						g[k] = []
					(g[k] as Array).append([a, b, hw])
	return g


## Distanza dal bordo della strada più vicina (fino a una cella di distanza; oltre: una cella).
func _bordo_dist(g: Dictionary, p: Vector2) -> float:
	var cella: float = g["cella"]
	var c := Vector2i(floori(p.x / cella), floori(p.y / cella))
	var best := cella
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var k := Vector2i(c.x + dx, c.y + dy)
			if not g.has(k):
				continue
			for sgm in g[k]:
				var a: Vector2 = sgm[0]
				var b: Vector2 = sgm[1]
				var hw: float = sgm[2]
				best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) - hw)
	return best


## Ripiego se mancano i modelli della Asset Factory: sfere a strisce e foglie schiacciate (come prima di M2.1).
func _melons_old() -> void:
	var melons := []
	var leaves := []
	var y := field_rect.position.y + 0.6
	while y < field_rect.end.y:
		var x := field_rect.position.x + rng.randf() * 0.5
		while x < field_rect.end.x:
			if rng.randf() < 0.55 and Vector2(x, y).distance_to(Vector2(start_pos.x, start_pos.z)) > 1.2:
				var s := rng.randf_range(0.8, 1.2)
				melons.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(1.3, 0.95, 1.0) * s), Vector3(x, 0.17 * s, y + rng.randf_range(-0.2, 0.2))))
			for k in 2:
				leaves.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(rng.randf_range(0.18, 0.3), 0.04, rng.randf_range(0.14, 0.24))), Vector3(x + rng.randf_range(-0.4, 0.4), 0.03, y + rng.randf_range(-0.3, 0.3))))
			x += rng.randf_range(0.7, 1.1)
		y += 1.25
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	sm.radial_segments = 14
	sm.rings = 7
	_multimesh(sm, Gen.shader_mat(Shaders.MELON), melons, true)
	var lm := SphereMesh.new()
	lm.radius = 1.0
	lm.height = 2.0
	lm.radial_segments = 6
	lm.rings = 2
	_multimesh(lm, Gen.mat(Color(0.18, 0.3, 0.12), 0.7), leaves, false)


func _sign(pos: Vector3, text: String) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.012
	l.modulate = Color(0.92, 0.9, 0.85)
	l.outline_size = 10
	l.outline_modulate = Color(0.05, 0.05, 0.05)
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.position = pos
	add_child(l)


## Dettagli lungo le strade, tutti in MultiMesh (pochi draw call, niente ombre sui piccoli):
## pali della luce con i fili in campagna, siepi dei lotti a Colle Piuccio, lampioni a Sabaudia,
## recinzioni, macchie di sangue e rifiuti, e nel bosco tronchi caduti, rocce e felci.
func _build_details() -> void:
	var drng := RandomNumberGenerator.new()
	drng.seed = hash(zone_id) + 77
	var poles := []
	var wires := []
	var hedges := []
	var lamps := []
	var lamp_heads := []
	var posts := []
	var stains := []
	var junk := []
	var logs := []
	var rocks := []
	var ferns := []
	var wood_zone := zone_id == "circeo"
	var country := zone_id in ["bella_farnia", "colle_piuccio"]
	for r in data["roads"]:
		var pts: Array = r["p"]
		var paved := bool(r["paved"])
		var w := float(r["w"])
		for i in pts.size() - 1:
			var a := _v2(pts[i])
			var b := _v2(pts[i + 1])
			var L := a.distance_to(b)
			if L < 1.0:
				continue
			var e := (b - a) / L
			var n := Vector2(-e.y, e.x)
			var yaw := -atan2(e.y, e.x)
			var d := drng.randf_range(0.0, 10.0)
			while d < L:
				var p := a + e * d
				if maxf(absf(p.x), absf(p.y)) > half - 6.0:
					d += 10.0
					continue
				var side := 1.0 if drng.randf() < 0.5 else -1.0
				var q := p + n * side * (w * 0.5 + 1.6)
				var free := not near_building(q, 1.5)
				if country and paved and free and fmod(d, 36.0) < 10.0 and poles.size() < 260:
					poles.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(q.x, 3.6, q.y)))
					wires.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(36.0, 1, 1)), Vector3(q.x + e.x * 18.0, 6.6, q.y + e.y * 18.0)))
				if zone_id == "colle_piuccio" and free and hedges.size() < 700:   # siepi dei lotti, a tratti
					if drng.randf() < 0.7:
						hedges.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(drng.randf_range(2.5, 4.5), drng.randf_range(1.1, 1.6), 0.9)), Vector3(q.x, 0.65, q.y)))
				if zone_id == "sabaudia" and paved and free and fmod(d, 24.0) < 10.0 and lamps.size() < 220:
					lamps.append(Transform3D(Basis.IDENTITY, Vector3(q.x, 2.6, q.y)))
					lamp_heads.append(Transform3D(Basis.IDENTITY, Vector3(q.x - n.x * side * 0.5, 5.15, q.y - n.y * side * 0.5)))
				if zone_id == "bella_farnia" and not paved and free and posts.size() < 900:   # recinzione di pali storti
					for k in 3:
						var pp := q + e * k * 2.5
						posts.append(Transform3D(Basis(Vector3(1, 0, 0), drng.randf_range(-0.15, 0.15)), Vector3(pp.x, 0.55, pp.y)))
				if not wood_zone and drng.randf() < 0.35 and stains.size() < 160:   # sangue sull'asfalto
					var sp := p + n * drng.randf_range(-w * 0.4, w * 0.4)
					stains.append(Transform3D(Basis(Vector3.UP, drng.randf() * TAU) * Basis.from_scale(Vector3(drng.randf_range(0.6, 2.2), 1, drng.randf_range(0.4, 1.4))), Vector3(sp.x, 0.025, sp.y)))
				if not wood_zone and free and drng.randf() < 0.3 and junk.size() < 260:   # sacchi, scatole, copertoni
					junk.append(Transform3D(Basis(Vector3.UP, drng.randf() * TAU) * Basis.from_scale(Vector3.ONE * drng.randf_range(0.3, 0.7)), Vector3(q.x, 0.18, q.y)))
				if wood_zone and drng.randf() < 0.5:
					var fp := q + n * side * drng.randf_range(1.0, 9.0)
					if logs.size() < 120 and drng.randf() < 0.3:
						logs.append(Transform3D(Basis(Vector3.UP, drng.randf() * TAU) * Basis(Vector3(0, 0, 1), PI / 2) * Basis.from_scale(Vector3(1, drng.randf_range(2.5, 6.0), 1)), Vector3(fp.x, 0.25, fp.y)))
					if rocks.size() < 200:
						rocks.append(Transform3D(Basis(Vector3.UP, drng.randf() * TAU) * Basis.from_scale(Vector3(drng.randf_range(0.4, 1.4), drng.randf_range(0.3, 0.8), drng.randf_range(0.4, 1.2))), Vector3(fp.x + 2.0, 0.1, fp.y)))
					for k in 3:
						if ferns.size() < 900:
							ferns.append(Transform3D(Basis(Vector3.UP, drng.randf() * TAU) * Basis.from_scale(Vector3.ONE * drng.randf_range(0.6, 1.3)), Vector3(fp.x + drng.randf_range(-3, 3), 0.25, fp.y + drng.randf_range(-3, 3))))
				d += 10.0
	var cyl := CylinderMesh.new()
	cyl.radial_segments = 6
	if poles.size() > 0:
		var pole := CylinderMesh.new()
		pole.top_radius = 0.09
		pole.bottom_radius = 0.13
		pole.height = 7.2
		pole.radial_segments = 6
		_multimesh(pole, Gen.mat(Color(0.3, 0.22, 0.15), 0.9), poles, false)
		var wire := BoxMesh.new()
		wire.size = Vector3(1, 0.025, 0.025)
		_multimesh(wire, Gen.mat(Color(0.05, 0.05, 0.05), 0.8), wires, false)
	if hedges.size() > 0:
		var hm := StandardMaterial3D.new()
		hm.albedo_texture = Gen.noise_tex(0.25, 128, false, Gen.ramp([Color(0.08, 0.16, 0.06), Color(0.2, 0.32, 0.12)], [0.0, 1.0]))
		hm.roughness = 1.0
		_multimesh(BoxMesh.new(), hm, hedges, false)
	if lamps.size() > 0:
		var lp := CylinderMesh.new()
		lp.top_radius = 0.05
		lp.bottom_radius = 0.08
		lp.height = 5.2
		lp.radial_segments = 6
		_multimesh(lp, Gen.mat(Color(0.15, 0.16, 0.17), 0.5, 0.7), lamps, false)
		var lh := BoxMesh.new()
		lh.size = Vector3(0.5, 0.12, 0.25)
		_multimesh(lh, Gen.glow(Color(1.0, 0.85, 0.55), 0.9), lamp_heads, false)
	if posts.size() > 0:
		var pm := BoxMesh.new()
		pm.size = Vector3(0.08, 1.1, 0.08)
		_multimesh(pm, Gen.mat(Color(0.32, 0.25, 0.17), 0.95), posts, false)
	if stains.size() > 0:
		var st := CylinderMesh.new()
		st.top_radius = 0.5
		st.bottom_radius = 0.5
		st.height = 0.01
		st.radial_segments = 10
		_multimesh(st, Gen.mat(Color(0.2, 0.02, 0.02), 0.3), stains, false)
	if junk.size() > 0:
		_multimesh(BoxMesh.new(), Gen.mat(Color(0.18, 0.17, 0.15), 0.9), junk, false)
	if logs.size() > 0:
		var lg := CylinderMesh.new()
		lg.top_radius = 0.22
		lg.bottom_radius = 0.28
		lg.height = 1.0
		lg.radial_segments = 7
		_multimesh(lg, Gen.mat(Color(0.22, 0.16, 0.1), 0.95), logs, false)
	if rocks.size() > 0:
		var rk := SphereMesh.new()
		rk.radial_segments = 7
		rk.rings = 4
		_multimesh(rk, Gen.mat(Color(0.4, 0.4, 0.37), 0.95), rocks, false)
	if ferns.size() > 0:
		var fe := CylinderMesh.new()
		fe.top_radius = 0.55
		fe.bottom_radius = 0.0
		fe.height = 0.5
		fe.radial_segments = 5
		_multimesh(fe, Gen.mat(Color(0.12, 0.3, 0.1), 0.9), ferns, false)


func _car(pos: Vector3, yaw: float, col: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	var paint := Gen.mat(col, 0.45, 0.4)
	var dark := Gen.mat(Color(0.04, 0.045, 0.05), 0.2)
	var rust := Gen.mat(Color(0.3, 0.16, 0.08), 0.9)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(4.1, 0.75, 1.75)
	body.mesh = bm
	body.material_override = paint
	body.position.y = 0.62
	root.add_child(body)
	var cab := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(2.1, 0.62, 1.6)
	cab.mesh = cm
	cab.material_override = dark
	cab.position = Vector3(-0.25, 1.28, 0)
	root.add_child(cab)
	for wx in [-1.3, 1.3]:
		for wz in [-0.82, 0.82]:
			var w := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.33
			wm.bottom_radius = 0.33
			wm.height = 0.24
			w.mesh = wm
			w.material_override = rust
			w.position = Vector3(wx, 0.33, wz)
			w.rotation.x = PI / 2
			root.add_child(w)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.1, 1.6, 1.8)
	cs.shape = box
	cs.transform = Transform3D(Basis.from_euler(Vector3(0, yaw, 0)), pos + Vector3(0, 0.8, 0))
	statics.add_child(cs)
