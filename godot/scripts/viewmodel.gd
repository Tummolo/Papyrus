extends Node3D
## Le mani in prima persona: sinistra umana, destra la chela del gambero pistola innestata al polso.
## Vive in un mondo 3D separato (SubViewport), così non entra mai nei muri.

const Gen = preload("res://scripts/gen.gd")

const RELAX := [0.18, 0.28, 0.22]
const FIST := [1.55, 1.7, 1.25]

var cam: Camera3D
var left := {}
var right := {}
var claw := {}
var vein_mat: StandardMaterial3D
var sp_p := Vector3(0.33, -0.3, -0.5)
var sp_v := Vector3.ZERO
var sp_r := Vector3(0.26, 0.92, -0.08)
var sp_rv := Vector3.ZERO
var yaw_lag := 0.0
var yaw_v := 0.0
var twitch_t := 5.0
var twitch_age := 9.0
var hsun: DirectionalLight3D


static func shell_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.42
	m.metallic_specular = 0.6
	m.normal_enabled = true
	m.normal_texture = Gen.noise_tex(0.09, 256, true, null, 4, 31, 5.0)
	m.normal_scale = 0.6
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.6
	return m


## Costruisce la chela: carpo, palmo, dito fisso (sotto) e dattilo mobile (sopra).
## Mesh di un modello fatto in Blender (godot/tools/blender/chela.py), o null se manca.
static func _glb(name: String) -> Mesh:
	var path := "res://assets/chela/%s.glb" % name
	if not ResourceLoader.exists(path):
		return null
	var sc: PackedScene = load(path)
	var inst := sc.instantiate()
	var found: Mesh = null
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		found = (n as MeshInstance3D).mesh
		break
	inst.free()
	return found


## Materiale con le texture cotte in Blender (colore + normali), o null se mancano.
static func _baked(name: String) -> StandardMaterial3D:
	var a := "res://assets/chela/%s_albedo.png" % name
	var n := "res://assets/chela/%s_normal.png" % name
	if not ResourceLoader.exists(a) or not ResourceLoader.exists(n):
		return null
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(a)
	m.normal_enabled = true
	m.normal_texture = load(n)
	m.normal_scale = 1.0
	m.roughness = 0.36   # guscio bagnato
	m.metallic_specular = 0.6
	m.rim_enabled = true
	m.rim = 0.2
	m.rim_tint = 0.6
	return m


static func build_claw(arm: bool) -> Dictionary:
	var g := Node3D.new()
	var shell := shell_mat()
	var glb_c := _glb("carpo")
	var glb_p := _glb("propodo")
	var glb_d := _glb("dattilo")
	var use_glb := glb_c != null and glb_p != null and glb_d != null
	var mats := [shell, shell, shell]   # carpo, propodo, dattilo
	if use_glb:
		shell.vertex_color_is_srgb = false   # i colori dei modelli glTF sono lineari
		var bc := _baked("carpo")
		var bp := _baked("propodo")
		var bd := _baked("dattilo")
		if bc and bp and bd:
			mats = [bc, bp, bd]
	var carpus := Node3D.new()
	carpus.position = Vector3(0, 0, -0.03)
	g.add_child(carpus)
	var cmesh := Gen.tube(func(t): return Vector3(0, 0, -0.126 * t), func(t): return Gen.profile([0.05, 0.062, 0.068, 0.063, 0.052], t), 10, 28, 0.9, 1.0, {"amp": 0.003, "freq": 45.0, "bumps": 16, "bump_h": 0.005, "bump_r": 0.01, "length": 0.126, "seed": 4})
	_mi(carpus, glb_c if use_glb else cmesh, mats[0])
	var membrane := Gen.mat(Color(0.9, 0.75, 0.55), 0.35)
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 20
	sm.rings = 10
	if not use_glb:
		_mi(carpus, sm, membrane, Vector3(0, 0, -0.124), Vector3(0.05, 0.047, 0.02))
	var prop := Node3D.new()
	prop.position = Vector3(0, 0, -0.128)
	carpus.add_child(prop)
	var pmesh := Gen.tube(func(t): return Vector3(0, 0, -0.26 * t), func(t): return Gen.profile([0.044, 0.07, 0.094, 0.104, 0.101, 0.087, 0.064, 0.04, 0.012], t), 22, 36, 0.8, 1.0, {"amp": 0.004, "freq": 36.0, "bumps": 48, "bump_h": 0.007, "bump_r": 0.012, "length": 0.26, "seed": 5})
	_mi(prop, glb_p if use_glb else pmesh, mats[1])
	var pore := Gen.glow(Color(0.35, 0.8, 0.2), 0.8)
	for i in (0 if use_glb else 6):
		var a := randf_range(0.3, 2.8)
		_mi(prop, sm, pore, Vector3(cos(a) * 0.076, sin(a) * 0.094, -0.08 - randf() * 0.12), Vector3.ONE * (0.0025 + randf() * 0.002))
	# dito fisso
	var ffL := 0.35
	var ffA := 0.5
	var ff := Node3D.new()
	ff.position = Vector3(0, -0.032, -0.215)
	prop.add_child(ff)
	ff.visible = not use_glb   # nel modello Blender il dito fisso è già nel propodo
	var ffmesh := Gen.tube(func(t): return Gen.bent(ffL, ffA, t), func(t): return lerpf(0.062, 0.006, t) * (1.0 + 0.12 * sin(t * PI)), 24, 24, 0.8, 1.0, {"amp": 0.002, "freq": 60.0, "bumps": 10, "bump_h": 0.003, "bump_r": 0.008, "tip_from": 0.2, "tip_len": 0.14, "length": ffL, "seed": 6})
	_mi(ff, ffmesh, shell)
	var tooth := CylinderMesh.new()
	tooth.top_radius = 0.0
	tooth.bottom_radius = 1.0
	tooth.height = 1.0
	tooth.radial_segments = 6
	tooth.rings = 1
	var ivory := Gen.mat(Color(0.93, 0.87, 0.72), 0.3)
	for i in 8:
		var t := 0.1 + i * 0.1
		var r := lerpf(0.062, 0.006, t)
		var s := 0.9 - t * 0.5
		var p := Gen.bent(ffL, ffA, t) + Vector3(0, r * 0.75, 0)
		_mi(ff, tooth, ivory, p, Vector3(0.006, 0.02, 0.006) * s)
	# dattilo
	var dfL := 0.38
	var dfA := -0.55
	var dactyl := Node3D.new()
	dactyl.position = Vector3(0, 0.05, -0.19)
	prop.add_child(dactyl)
	var dfmesh := Gen.tube(func(t): return Gen.bent(dfL, dfA, t), func(t): return lerpf(0.056, 0.006, t) * (1.0 + 0.1 * sin(t * PI)), 24, 24, 0.8, 1.0, {"amp": 0.002, "freq": 60.0, "bumps": 12, "bump_h": 0.003, "bump_r": 0.008, "tip_from": 0.22, "tip_len": 0.14, "length": dfL, "seed": 7})
	_mi(dactyl, glb_d if use_glb else dfmesh, mats[2])
	var plain := Gen.mat(Color(0.55, 0.14, 0.07), 0.4)
	if not use_glb:
		_mi(dactyl, sm, plain, Vector3(0, 0.02, 0.008), Vector3(0.026, 0.026, 0.034))
	for i in (0 if use_glb else 8):
		var t := 0.1 + i * 0.1
		var r := lerpf(0.056, 0.006, t)
		var s := 0.9 - t * 0.5
		var p := Gen.bent(dfL, dfA, t) - Vector3(0, r * 0.75, 0)
		_mi(dactyl, tooth, ivory, p, Vector3(0.006, 0.02, 0.006) * s, Vector3(PI, 0, 0))
	# setole
	var hair := Gen.mat(Color(0.2, 0.1, 0.05), 0.8)
	var hm := CylinderMesh.new()
	hm.top_radius = 0.0006
	hm.bottom_radius = 0.0012
	hm.height = 1.0
	hm.radial_segments = 3
	hm.rings = 1
	for i in (0 if use_glb else 22):
		var t := 0.1 + randf() * 0.7
		var r := lerpf(0.056, 0.006, t)
		var p := Gen.bent(dfL, dfA, t) + Vector3(randf_range(-0.005, 0.005), r * 0.95, 0)
		_mi(dactyl, hm, hair, p, Vector3(1, randf_range(0.015, 0.03), 1), Vector3(-0.5 - randf() * 0.4, 0, randf_range(-0.3, 0.3)))
	# nucleo luminoso tra le pinze
	var core := _mi(prop, sm, Gen.glow(Color(0.6, 1.0, 1.0), 6.0), Vector3(0, 0.015, -0.4), Vector3.ONE * 0.016)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.albedo_color = Color(0.25, 0.8, 1.0, 0.25)
	var halo := _mi(prop, sm, halo_mat, Vector3(0, 0.015, -0.4), Vector3.ONE * 0.04)
	var out := {"g": g, "carpus": carpus, "prop": prop, "dactyl": dactyl, "core": core, "halo": halo, "halo_mat": halo_mat, "shell": shell, "shells": mats}
	if arm:
		var fabric := _fabric()
		var sl := CylinderMesh.new()
		sl.top_radius = 0.072
		sl.bottom_radius = 0.09
		sl.height = 0.6
		_mi(g, sl, fabric, Vector3(0, 0, 0.34), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var cf := CylinderMesh.new()
		cf.top_radius = 0.077
		cf.bottom_radius = 0.077
		cf.height = 0.07
		_mi(g, cf, Gen.mat(Color(0.2, 0.24, 0.16), 0.9), Vector3(0, 0, 0.07), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var wr := CylinderMesh.new()
		wr.top_radius = 0.05
		wr.bottom_radius = 0.055
		wr.height = 0.06
		_mi(g, wr, _skin_mat(), Vector3(0, 0, 0.02), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var tor := TorusMesh.new()
		tor.inner_radius = 0.04
		tor.outer_radius = 0.073
		tor.rings = 32
		tor.ring_segments = 12
		var raw := Gen.mat(Color(0.5, 0.12, 0.13), 0.3)
		_mi(g, tor, raw, Vector3(0, 0, -0.012), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var thread := Gen.mat(Color(0.06, 0.04, 0.03), 0.7)
		var bx := BoxMesh.new()
		bx.size = Vector3(0.003, 0.003, 0.05)
		for i in 14:
			var a := TAU * i / 14.0
			_mi(g, bx, thread, Vector3(cos(a) * 0.072, sin(a) * 0.072, -0.012), Vector3.ONE, Vector3(0, 0, a))
		var vmat := Gen.glow(Color(0.35, 0.85, 0.2), 2.0)
		out["vein_mat"] = vmat
		var vc := CylinderMesh.new()
		vc.top_radius = 0.0035
		vc.bottom_radius = 0.0035
		vc.height = 0.16
		vc.radial_segments = 5
		for i in 5:
			var a := TAU * i / 5.0 + 0.3
			_mi(g, vc, vmat, Vector3(cos(a) * 0.066, sin(a) * 0.066, -0.03), Vector3.ONE, Vector3(PI / 2 + 0.08, 0, 0))
		var light := OmniLight3D.new()
		light.light_color = Color(0.45, 0.95, 1.0)
		light.omni_range = 0.8
		light.light_energy = 1.0
		light.position = Vector3(0, 0.03, -0.4)
		prop.add_child(light)
		out["light"] = light
	return out


static func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, scale: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.scale = scale
	m.rotation = rot
	parent.add_child(m)
	return m


static func _skin_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = Gen.noise_tex(0.08, 128, false, Gen.ramp([Color(0.72, 0.52, 0.42), Color(0.84, 0.64, 0.53), Color(0.78, 0.55, 0.45)], [0.0, 0.5, 1.0]), 3, 40)
	m.roughness = 0.6
	m.rim_enabled = true
	m.rim = 0.15
	return m


static func _fabric() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = Gen.noise_tex(0.12, 128, false, Gen.ramp([Color(0.2, 0.24, 0.16), Color(0.3, 0.35, 0.24)], [0.0, 1.0]), 3, 41)
	m.roughness = 0.95
	return m


func _build_hand() -> Dictionary:
	var g := Node3D.new()
	var skin := _skin_mat()
	var nail := Gen.mat(Color(0.93, 0.8, 0.74), 0.25)
	var sl := CylinderMesh.new()
	sl.top_radius = 0.07
	sl.bottom_radius = 0.088
	sl.height = 0.6
	_mi(g, sl, _fabric(), Vector3(0, 0, 0.36), Vector3.ONE, Vector3(PI / 2, 0, 0))
	var cf := CylinderMesh.new()
	cf.top_radius = 0.075
	cf.bottom_radius = 0.075
	cf.height = 0.07
	_mi(g, cf, Gen.mat(Color(0.2, 0.24, 0.16), 0.9), Vector3(0, 0, 0.07), Vector3.ONE, Vector3(PI / 2, 0, 0))
	var wr := CylinderMesh.new()
	wr.top_radius = 0.04
	wr.bottom_radius = 0.047
	wr.height = 0.1
	_mi(g, wr, skin, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	_mi(g, sm, skin, Vector3(0, -0.002, -0.075), Vector3(0.06, 0.024, 0.072))
	_mi(g, sm, skin, Vector3(0, 0.004, -0.07), Vector3(0.058, 0.028, 0.06))
	var fingers := []
	var FD := [[-0.042, 0.78, 0.0105, 0.1], [-0.014, 0.95, 0.0118, 0.03], [0.014, 1.0, 0.0122, -0.01], [0.042, 0.92, 0.0118, -0.06]]
	for f in FD:
		var root := Node3D.new()
		root.position = Vector3(f[0], 0.003, -0.128)
		root.rotation.y = f[3]
		g.add_child(root)
		_mi(root, sm, skin, Vector3(0, 0.006, 0), Vector3.ONE * 0.0135)
		var parent := root
		var joints := []
		for i in 3:
			var L: float = [0.042, 0.028, 0.022][i] * f[1]
			var r: float = f[2] * (1.0 - i * 0.1)
			var j := Node3D.new()
			parent.add_child(j)
			joints.append(j)
			var cap := CapsuleMesh.new()
			cap.radius = r
			cap.height = L + r * 2.0
			cap.radial_segments = 10
			cap.rings = 2
			_mi(j, cap, skin, Vector3(0, 0, -L * 0.5), Vector3.ONE, Vector3(PI / 2, 0, 0))
			if i == 2:
				var bm := BoxMesh.new()
				bm.size = Vector3(r * 1.35, 0.003, L * 0.7)
				_mi(j, bm, nail, Vector3(0, r * 0.82, -L * 0.55))
			var nx := Node3D.new()
			nx.position.z = -L
			j.add_child(nx)
			parent = nx
		fingers.append(joints)
	var troot := Node3D.new()
	troot.position = Vector3(0.05, -0.008, -0.045)
	troot.rotation = Vector3(-0.1, -0.8, 0.6)
	g.add_child(troot)
	var tp := troot
	var thumb := []
	for i in 2:
		var L: float = [0.036, 0.028][i]
		var j := Node3D.new()
		tp.add_child(j)
		thumb.append(j)
		var cap := CapsuleMesh.new()
		cap.radius = 0.0135 * (1.0 - i * 0.1)
		cap.height = L + cap.radius * 2.0
		_mi(j, cap, skin, Vector3(0, 0, -L * 0.5), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var nx := Node3D.new()
		nx.position.z = -L
		j.add_child(nx)
		tp = nx
	g.rotation_order = EULER_ORDER_XYZ
	var h := {"g": g, "fingers": fingers, "thumb": thumb}
	_use_mpfb_hand(h, skin, nail)
	return h


## Mano realistica da MPFB (godot/tools/blender/mano.py), con ossa delle dita. Se manca resta quella a capsule.
static func _use_mpfb_hand(h: Dictionary, skin: Material, nail: Material) -> void:
	var path := "res://assets/mano/mano.glb"
	if not ResourceLoader.exists(path):
		return
	var g: Node3D = h["g"]
	for n in g.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override == skin or mi.material_override == nail:
			mi.visible = false   # la pelle a capsule lascia il posto al modello
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	g.add_child(inst)
	var pelle := StandardMaterial3D.new()
	pelle.vertex_color_use_as_albedo = true
	pelle.vertex_color_is_srgb = false   # colori glTF lineari
	pelle.roughness = 0.62
	pelle.rim_enabled = true
	pelle.rim = 0.2
	pelle.normal_enabled = true
	pelle.normal_texture = Gen.noise_tex(0.25, 128, true, null, 3, 52, 1.5)
	pelle.normal_scale = 0.25
	if ResourceLoader.exists("res://assets/mano/mano_albedo.png") and ResourceLoader.exists("res://assets/mano/mano_normal.png"):
		# texture cotte in Blender: pieghe delle nocche, pori, unghie, sporco
		pelle.vertex_color_use_as_albedo = false
		pelle.albedo_texture = load("res://assets/mano/mano_albedo.png")
		pelle.normal_texture = load("res://assets/mano/mano_normal.png")
		pelle.normal_scale = 1.0
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = pelle
	var sk := inst.find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		return
	var skel: Skeleton3D = sk[0]
	var bones := {}
	for i in skel.get_bone_count():
		bones[skel.get_bone_name(i)] = [i, skel.get_bone_rest(i).basis.get_rotation_quaternion()]
	h["skel"] = skel
	h["bones"] = bones


static func _bone_curl(h: Dictionary, name: String, angle: float) -> void:
	var b = h["bones"].get(name)
	if b == null:
		return
	(h["skel"] as Skeleton3D).set_bone_pose_rotation(b[0], b[1] * Quaternion(Vector3.RIGHT, angle))


func _set_curl(h: Dictionary, c: float) -> void:
	if h.has("skel"):
		# mano MPFB: si piegano le ossa vere (asse X locale = verso il palmo)
		for f in ["index", "middle", "ring", "pinky"]:
			for i in 3:
				_bone_curl(h, "%s_0%d_l" % [f, i + 1], RELAX[i] + (FIST[i] - RELAX[i]) * c)
		for i in 3:
			_bone_curl(h, "thumb_0%d_l" % (i + 1), (0.1 + c * 0.35) if i == 0 else (0.15 + c * (0.9 if i == 2 else 0.5)))
	for joints in h["fingers"]:
		for i in joints.size():
			joints[i].rotation.x = -(RELAX[i] + (FIST[i] - RELAX[i]) * c)
	for i in h["thumb"].size():
		h["thumb"][i].rotation.x = -(0.15 + c * (0.9 if i else 0.5))


func build() -> void:
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.01
	cam.far = 5.0
	add_child(cam)
	cam.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.52, 0.55)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	hsun = DirectionalLight3D.new()
	hsun.light_color = Color(0.85, 0.86, 0.9)
	hsun.light_energy = 0.8
	add_child(hsun)
	hsun.look_at_from_position(Vector3(1.5, 2.0, -0.4), Vector3.ZERO)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.7, 0.75, 0.8)
	rim.light_energy = 0.35
	add_child(rim)
	rim.look_at_from_position(Vector3(-0.5, 0.6, -2.0), Vector3.ZERO)
	left = _build_hand()
	add_child(left["g"])
	right = _build_hand()
	right["g"].scale = Vector3(-1, 1, 1)
	add_child(right["g"])
	claw = build_claw(true)
	claw["g"].rotation_order = EULER_ORDER_XYZ
	claw["g"].scale = Vector3.ONE * 1.05
	add_child(claw["g"])
	vein_mat = claw["vein_mat"]
	_set_curl(left, 0.0)
	_set_curl(right, 0.0)


func _spring(x: Vector3, v: Vector3, target: Vector3, k: float, d: float, dt: float) -> Array:
	var a := (target - x) * k - v * d
	v += a * dt
	x += v * dt
	return [x, v]


## s: anim, bob_t, move_amt, sway, sprint, punch_t, fire_t, inspect_t, has_claw, claw_in, right_on, energy, pick_glow, mouse_vx, dim
func animate(dt: float, s: Dictionary) -> void:
	var anim: float = s["anim"]
	var bob_t: float = s["bob_t"]
	var mv: float = s["move_amt"]
	var sway: Vector2 = s["sway"]
	var sprint: float = s["sprint"]
	var bx := cos(bob_t) * 0.012 * mv
	var by := -absf(sin(bob_t)) * 0.012 * mv + sin(anim * 1.6) * 0.003
	var punch_t: float = s["punch_t"]
	var p := sin(punch_t / 0.32 * PI) if punch_t < 0.32 else 0.0
	var fist := minf(1.0, punch_t / 0.06) * minf(1.0, (0.45 - punch_t) / 0.1) if punch_t < 0.45 else 0.0
	var lg: Node3D = left["g"]
	lg.position = Vector3(-0.2 + bx + sway.x + p * 0.12, -0.2 + by + sway.y + p * 0.05 - sprint * 0.03, -0.42 - p * 0.2)
	lg.rotation = Vector3(0.25 + p * 0.2 + sprint * 0.25, -0.28 + p * 0.35, 0.5 - p * 0.3)
	# carte in mano: la sinistra sale davanti e si chiude a metà per tenerle
	var cards_on: bool = s.get("cards", false)
	if cards_on:
		var ct: float = s.get("cast_t", 9.0)
		var flick := sin(minf(1.0, ct / 0.35) * PI) if ct < 0.35 else 0.0
		# mano alzata davanti al petto, palmo verso l'alto: si vede il mazzo
		# mano un po' più alta e girata verso il centro: il mazzo tra pollice e polpastrelli si vede
		lg.position += Vector3(0.05, 0.05 + flick * 0.04, -0.02 - flick * 0.1)
		lg.rotation += Vector3(-0.1, 0.25, 0.35 + flick * 0.3)
	# bottiglia rotta: fendente da destra a sinistra
	var bt: float = s.get("bottle_t", 9.0)
	_set_bottle(bt < 0.55)
	if bt < 0.55:
		# fendente, non affondo: carica alta a sinistra, colpo diagonale verso destra e in basso, ritorno
		var rest_p := lg.position
		var rest_r := lg.rotation
		var wind_p := Vector3(-0.25, -0.05, -0.5)
		var wind_r := Vector3(0.95, 0.4, 0.75)    # mano alta, vetro puntato in su e indietro
		var hit_p := Vector3(0.08, -0.21, -0.55)
		var hit_r := Vector3(0.85, -0.6, -0.65)   # il polso ha girato: il vetro taglia di lato
		var e := func(x: float) -> float: return x * x * (3.0 - 2.0 * x)
		if bt < 0.12:
			var k: float = e.call(bt / 0.12)
			lg.position = rest_p.lerp(wind_p, k)
			lg.rotation = rest_r.lerp(wind_r, k)
		elif bt < 0.24:
			var k := (bt - 0.12) / 0.12
			k = 1.0 - (1.0 - k) * (1.0 - k)   # parte di scatto
			lg.position = wind_p.lerp(hit_p, k)
			lg.rotation = wind_r.lerp(hit_r, k)
		else:
			var k: float = e.call((bt - 0.24) / 0.31)
			lg.position = hit_p.lerp(rest_p, k)
			lg.rotation = hit_r.lerp(rest_r, k)
	# supercarica: la sinistra porta una siringa alla chela, la pianta nel polso e spinge lo stantuffo
	var syr: float = s.get("syr_t", -1.0)
	_set_syringe(syr >= 0.0 and syr < 1.7, syr)
	if syr >= 0.0 and syr < 1.7:
		var reach := clampf(syr / 0.5, 0.0, 1.0) * clampf((1.7 - syr) / 0.3, 0.0, 1.0)
		var stab := 0.05 * sin(clampf((syr - 0.5) / 0.15, 0.0, 1.0) * PI * 0.5)
		lg.position = lg.position.lerp(Vector3(0.06 - stab, -0.17, -0.4), reach)
		lg.rotation = lg.rotation.lerp(Vector3(0.1, -0.9, 0.2), reach)
	# urlo del diavolo: le braccia si raccolgono al petto e poi spingono in avanti, a mani aperte
	var sc_t: float = s.get("scream_t", 9.0)
	var push := scream_push(sc_t)
	var gather := scream_gather(sc_t)
	if gather + push > 0.0:
		lg.position += Vector3(0.06, -0.03, 0.1) * gather + Vector3(-0.07, 0.12, -0.2) * push
		lg.rotation += Vector3(0.2, 0.15, 0.25) * gather + Vector3(0.55, -0.1, -0.25) * push
	# cecchino: dopo il colpo la sinistra va sulla leva, la alza, tira indietro, spinge e abbassa
	var rack_t: float = s.get("bolt_t", 9.0)
	var racking: bool = mode == 4 and s["has_claw"] and rack_t < 0.95 and extras.has("knob") and syr < 0.0
	if racking:
		var reach := clampf(rack_t / 0.15, 0.0, 1.0) * clampf((0.95 - rack_t) / 0.15, 0.0, 1.0)
		reach = reach * reach * (3.0 - 2.0 * reach)
		var knob_l: Vector3 = (lg.get_parent() as Node3D).to_local((extras["knob"] as Node3D).global_position)
		# la mano arriva da sotto, avambraccio basso: non copre la vista
		lg.position = lg.position.lerp(knob_l + Vector3(-0.03, -0.085, -0.03), reach)
		lg.rotation = lg.rotation.lerp(Vector3(0.85, -0.35, 0.45), reach)
	_set_curl(left, lerpf(0.55, 0.0, push) if gather + push > 0.0 else 0.9 if racking and rack_t > 0.12 and rack_t < 0.82 else 0.7 if syr >= 0.0 and syr < 1.7 else 0.55 if cards_on else (0.85 if bt < 0.55 else maxf(fist, sprint * 0.6)))
	if cards_on:
		_juggle(float(s["anim"]), float(s.get("cast_t", 9.0)))
	var rg: Node3D = right["g"]
	rg.visible = s["right_on"]
	rg.position = Vector3(0.2 + bx + sway.x, -0.2 + by + sway.y, -0.42)
	rg.rotation = Vector3(0.25, 0.28, -0.5)
	var cg: Node3D = claw["g"]
	cg.visible = s["has_claw"]
	hsun.light_energy = 0.8 * float(s["dim"])
	if not s["has_claw"]:
		return
	var inspect_t: float = s["inspect_t"]
	var ins := sin(minf(1.0, inspect_t / 2.6) * PI) if inspect_t < 2.6 else 0.0
	var insE := ins * ins * (3.0 - 2.0 * ins)
	var breathe := sin(anim * 1.3)
	var claw_in: float = s["claw_in"]
	var tp := Vector3(0.33 + bx * 1.2 + sway.x * 1.2 + sprint * 0.04 - insE * 0.14,
		-0.3 + by + sway.y - (1.0 - claw_in) * 0.5 - sprint * 0.07 + breathe * 0.004 + insE * 0.1,
		-0.5 + insE * 0.06)
	var tr := Vector3(0.26 - sprint * 0.2 + breathe * 0.012 - insE * 0.3,
		0.92 + sprint * 0.2 + insE * 0.7 + cos(bob_t) * 0.03 * mv,
		-0.08 + sin(bob_t) * 0.05 * mv + insE * 0.8)
	var fire_t: float = s["fire_t"]
	# cecchino: durante il ciclo dell'otturatore la chela si inclina per mostrare la leva; col mirino sale al centro
	var bolt_t: float = s.get("bolt_t", 9.0)
	bolt_anim(bolt_t)
	if bolt_t < 0.85:
		var cant := sin(clampf((bolt_t - 0.1) / 0.75, 0.0, 1.0) * PI)
		tr += Vector3(-0.05, 0.12, -0.2) * cant   # la chela si gira verso sinistra e porge la leva alla mano
		tp += Vector3(-0.07, 0.04, 0.03) * cant
	var sc_push := scream_push(float(s.get("scream_t", 9.0)))
	var sc_gather := scream_gather(float(s.get("scream_t", 9.0)))
	tp += Vector3(-0.03, -0.03, 0.08) * sc_gather + Vector3(0.0, 0.06, -0.13) * sc_push   # la chela spinge con la sinistra
	tr += Vector3(0.1, 0.0, 0.0) * sc_gather + Vector3(-0.3, 0.0, 0.0) * sc_push
	# doppietta: durante la ricarica la chela si abbassa e le canne si aprono (come una doppietta che si spezza)
	var rl: float = s.get("reload_t", 0.0)
	if rl > 0.0 and extras.has("gun"):
		var k := sin(clampf((1.6 - rl) / 1.6, 0.0, 1.0) * PI)
		tr += Vector3(0.5, -0.3, 0.2) * k
		tp += Vector3(-0.05, -0.06, 0.04) * k
		(extras["gun"] as Node3D).rotation.x = -0.45 * k
	elif extras.has("gun"):
		(extras["gun"] as Node3D).rotation.x = 0.0
	var aim: float = s.get("scope", 0.0)
	if aim > 0.0:
		tp = tp.lerp(Vector3(0.0, -0.3, -0.35), aim)
		tr = tr.lerp(Vector3(0.0, 0.0, 0.0), aim)
	if s.get("kick", false):
		sp_v.z += 1.4
		sp_rv.x += 9.0
		sp_rv.z += randf_range(-2.5, 2.5)
		sp_v.y += 0.3
	var a := _spring(sp_p, sp_v, tp, 140.0, 17.0, dt)
	sp_p = a[0]
	sp_v = a[1]
	var b := _spring(sp_r, sp_rv, tr, 140.0, 17.0, dt)
	sp_r = b[0]
	sp_rv = b[1]
	cg.position = sp_p
	cg.rotation = sp_r
	var yaw_target := clampf(-float(s["mouse_vx"]) * 0.0016, -0.35, 0.35)
	yaw_v += (180.0 * (yaw_target - yaw_lag) - 14.0 * yaw_v) * dt
	yaw_lag += yaw_v * dt
	var shiver := randf_range(-0.025, 0.025) * (1.0 - fire_t / 0.18) if fire_t < 0.18 else 0.0
	(claw["carpus"] as Node3D).rotation = Vector3(sin(anim * 1.1 + 1.0) * 0.03 + sprint * 0.15 + shiver, yaw_lag + sin(anim * 0.9) * 0.03, sin(anim * 0.7) * 0.02)
	(claw["prop"] as Node3D).rotation = Vector3(sin(anim * 1.3 + 2.0) * 0.02 - insE * 0.2 + shiver, -yaw_lag * 0.5, 0)
	var dac := 0.12 + sin(anim * 2.1) * 0.015
	var bubbles := mode == 1   # solo le bolle escono dalla chela: le armi sparano dalle canne
	if not bubbles:
		pass
	elif fire_t < 0.05:
		dac = 0.12 + (fire_t / 0.05) * 0.75
	elif fire_t < 0.075:
		dac = 0.87 - ((fire_t - 0.05) / 0.025) * 0.93
	elif fire_t < 0.35:
		dac = -0.06 + (fire_t - 0.075) / 0.275 * 0.18
	twitch_t -= dt
	if twitch_t <= 0.0 and s.get("playing", false) and fire_t > 1.0:
		twitch_t = randf_range(4.0, 10.0)
		twitch_age = 0.0
	twitch_age += dt
	if twitch_age < 0.35:
		dac += sin(twitch_age / 0.35 * PI) * (0.35 if twitch_age < 0.12 else 0.3)
	if inspect_t > 0.8 and inspect_t < 2.0:
		dac += maxf(0.0, sin((inspect_t - 0.8) / 0.6 * PI * 2.0)) * 0.55
	if sprint > 0.5:
		dac = minf(dac, 0.05)
	(claw["dactyl"] as Node3D).rotation.x = dac
	var pulse := 0.5 + 0.5 * sin(anim * 5.0)
	var charged := 1.0 if float(s["energy"]) > 0.0 else 0.3
	var pg: float = s["pick_glow"]
	var fl := 1.0 - fire_t / 0.12 if fire_t < 0.12 and mode == 1 else 0.0
	_muzzle(fire_t)
	if extras.has("glint"):
		var gk := clampf(absf(float(s["mouse_vx"])) * 0.02 + 0.25 + 0.2 * sin(anim * 1.7), 0.0, 1.6)
		(extras["glint"] as Node3D).scale = Vector3(0.012, 0.012, 0.004) * gk
	(claw["core"] as Node3D).scale = Vector3.ONE * (charged * (0.013 + pulse * 0.005) + fl * 0.05 + pg * 0.02)
	(claw["halo"] as Node3D).scale = Vector3.ONE * (charged * (0.03 + pulse * 0.012) + fl * 0.12 + pg * 0.05)
	(claw["halo_mat"] as StandardMaterial3D).albedo_color.a = 0.18 + fl * 0.5 + pg * 0.3
	(claw["light"] as OmniLight3D).light_energy = charged * (0.8 + pulse * 0.5) + fl * 6.0 + pg * 2.0
	vein_mat.emission = Color(0.25 + pulse * 0.2 + pg * 0.5, 0.55 + pulse * 0.35 + pg * 0.4, 0.15 + pg * 0.3)


## Urlo: 0–0,3 s le braccia si raccolgono, 0,3–0,42 spingono di scatto, restano aperte fino a 1,1, tornano entro 1,6.
static func scream_gather(t: float) -> float:
	if t < 0.3:
		return sin(t / 0.3 * PI * 0.5)
	if t < 0.42:
		return 1.0 - (t - 0.3) / 0.12
	return 0.0


static func scream_push(t: float) -> float:
	if t < 0.3 or t > 1.6:
		return 0.0
	if t < 0.42:
		var k := (t - 0.3) / 0.12
		return 1.0 - (1.0 - k) * (1.0 - k)
	if t < 1.1:
		return 1.0
	var r := (t - 1.1) / 0.5
	return 1.0 - r * r * (3.0 - 2.0 * r)


## true se l'animazione dello schiocco è nel momento in cui la pinza si chiude.
func twitching() -> bool:
	return twitch_age < 0.02


# ------------------------------------------------------------------ modalità della chela (storia.md SYS-CLAW-03)
var mode := 1
var extras := {}


## 1 = bolle (com'è sempre stata), 2 = doppietta ammazza-lupi-mannari, 3 = lanciafiamme. Resta sempre una chela.
func set_mode(m: int) -> void:
	if m == mode and not extras.is_empty():
		return
	mode = m
	if extras.is_empty():
		_build_extras()
	for shell in claw.get("shells", [claw["shell"]]):
		shell.albedo_color = [Color(1, 1, 1), Color(0.42, 0.32, 0.3), Color(0.3, 0.26, 0.24), Color(0.36, 0.38, 0.34)][m - 1]
		shell.emission_enabled = m == 3
		shell.emission = Color(0.5, 0.12, 0.02)
		shell.emission_energy_multiplier = 0.35
	var glow: Color = [Color(0.6, 1.0, 1.0), Color(1.0, 0.35, 0.3), Color(1.0, 0.55, 0.15), Color(0.75, 0.95, 0.5)][m - 1]
	var core_mat: StandardMaterial3D = (claw["core"] as MeshInstance3D).material_override
	core_mat.albedo_color = glow
	core_mat.emission = glow
	(claw["halo_mat"] as StandardMaterial3D).albedo_color = Color(glow.r * 0.5, glow.g * 0.5, glow.b * 0.5, 0.25)
	(claw["light"] as OmniLight3D).light_color = glow
	var vc: Color = [Color(0.35, 0.85, 0.2), Color(0.85, 0.12, 0.08), Color(1.0, 0.45, 0.08), Color(0.55, 0.75, 0.2)][m - 1]
	vein_mat.emission = vc
	vein_mat.albedo_color = vein_mat.emission
	extras["gun"].visible = m == 2
	extras["flame"].visible = m == 3
	extras["sniper"].visible = m == 4


func _build_extras() -> void:
	# modelli Blender (godot/tools/blender/chela_extra.py), se ci sono: metallo arrugginito, cartucce, bombola, tubi
	var g_mesh := _glb("doppietta")
	var f_mesh := _glb("lanciafiamme")
	if g_mesh != null and f_mesh != null:
		var metal := StandardMaterial3D.new()
		metal.vertex_color_use_as_albedo = true
		metal.vertex_color_is_srgb = false   # colori glTF lineari
		metal.metallic = 0.55
		metal.roughness = 0.5
		metal.normal_enabled = true
		metal.normal_texture = Gen.noise_tex(0.12, 128, true, null, 3, 41, 2.0)
		metal.normal_scale = 0.35
		var gun_b := Node3D.new()
		claw["prop"].add_child(gun_b)
		_mi(gun_b, g_mesh, metal)
		extras["gun"] = gun_b
		var flame_b := Node3D.new()
		claw["prop"].add_child(flame_b)
		_mi(flame_b, f_mesh, metal)
		var pilot_b := SphereMesh.new()
		pilot_b.radius = 0.01
		pilot_b.height = 0.02
		_mi(flame_b, pilot_b, Gen.glow(Color(1.0, 0.5, 0.1), 4.0), Vector3(0, 0.03, -0.445))
		extras["flame"] = flame_b
		_build_sniper(_glb("cecchino"), metal)
		return
	# doppietta: due canne di guscio scuro lungo le pinze, borchie d'argento
	var gun := Node3D.new()
	claw["prop"].add_child(gun)
	var bone := Gen.mat(Color(0.16, 0.11, 0.09), 0.35, 0.2)
	var silver := Gen.mat(Color(0.82, 0.82, 0.86), 0.2, 0.9)
	var hole := Gen.mat(Color(0.01, 0.01, 0.01), 0.9)
	for sx in [-1, 1]:
		var b := CylinderMesh.new()
		b.top_radius = 0.019
		b.bottom_radius = 0.024
		b.height = 0.34
		b.radial_segments = 10
		_mi(gun, b, bone, Vector3(sx * 0.026, 0.07, -0.2), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var h := CylinderMesh.new()
		h.top_radius = 0.013
		h.bottom_radius = 0.013
		h.height = 0.01
		_mi(gun, h, hole, Vector3(sx * 0.026, 0.07, -0.372), Vector3.ONE, Vector3(PI / 2, 0, 0))
		for k in 3:
			var st := SphereMesh.new()
			st.radius = 0.008
			st.height = 0.016
			_mi(gun, st, silver, Vector3(sx * 0.045, 0.07, -0.08 - k * 0.1))
	extras["gun"] = gun
	# lanciafiamme: sacca gonfia sotto il polso e fiammella pilota in punta
	var flame := Node3D.new()
	claw["carpus"].add_child(flame)
	var sac := SphereMesh.new()
	sac.radius = 0.06
	sac.height = 0.12
	_mi(flame, sac, Gen.mat(Color(0.55, 0.42, 0.18), 0.15, 0.1), Vector3(0, -0.07, -0.06), Vector3(1.0, 0.8, 1.4))
	var tube := CylinderMesh.new()
	tube.top_radius = 0.008
	tube.bottom_radius = 0.012
	tube.height = 0.3
	_mi(flame, tube, Gen.mat(Color(0.25, 0.18, 0.1), 0.5), Vector3(0, -0.05, -0.24), Vector3.ONE, Vector3(PI / 2, 0, 0))
	var pilot := SphereMesh.new()
	pilot.radius = 0.012
	pilot.height = 0.024
	_mi(flame, pilot, Gen.glow(Color(1.0, 0.5, 0.1), 4.0), Vector3(0, -0.05, -0.4))
	extras["flame"] = flame
	_build_sniper(null, Gen.mat(Color(0.12, 0.12, 0.13), 0.4, 0.7))


## Cecchino: modello Blender (canna, cannocchiale, castello) + otturatore a leva costruito qui, che si anima.
func _build_sniper(mesh: Mesh, metal: Material) -> void:
	var sn := Node3D.new()
	sn.position = Vector3(-0.012, 0.03, 0.0)   # un filo più su e verso il centro: la canna si vede sopra le spine
	claw["prop"].add_child(sn)
	if mesh != null:
		_mi(sn, mesh, metal)
	else:   # senza Blender: canna e cannocchiale semplici
		var barrel := CylinderMesh.new()
		barrel.top_radius = 0.013
		barrel.bottom_radius = 0.013
		barrel.height = 0.62
		_mi(sn, barrel, metal, Vector3(0, 0.12, -0.36), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var scope := CylinderMesh.new()
		scope.top_radius = 0.018
		scope.bottom_radius = 0.018
		scope.height = 0.26
		_mi(sn, scope, metal, Vector3(0, 0.182, -0.06), Vector3.ONE, Vector3(PI / 2, 0, 0))
	# otturatore: perno dietro al castello, ruota per alzare la leva e scorre indietro
	var steel := Gen.mat(Color(0.55, 0.55, 0.58), 0.25, 0.95)
	# guida dell'otturatore fissata alla chela: un manicotto d'acciaio su una piastra che affonda nel guscio,
	# così l'otturatore scorre sempre dentro qualcosa e non resta sospeso quando torna indietro
	var housing_m := Gen.mat(Color(0.16, 0.16, 0.17), 0.35, 0.85)
	var housing := BoxMesh.new()
	housing.size = Vector3(0.026, 0.026, 0.13)
	_mi(sn, housing, housing_m, Vector3(0.0, 0.1, 0.015))
	var plate := BoxMesh.new()
	plate.size = Vector3(0.016, 0.08, 0.09)
	_mi(sn, plate, housing_m, Vector3(0.0, 0.055, 0.0))
	for zz in [-0.03, 0.04]:   # due fascette che stringono la piastra al guscio
		var strap := TorusMesh.new()
		strap.inner_radius = 0.085
		strap.outer_radius = 0.097
		_mi(sn, strap, housing_m, Vector3(0.0, -0.03, zz), Vector3(1.0, 1.0, 1.0), Vector3(PI / 2, 0, 0))
	var bolt := Node3D.new()
	bolt.position = Vector3(0.0, 0.1, 0.0)
	sn.add_child(bolt)
	var body := CylinderMesh.new()
	body.top_radius = 0.011
	body.bottom_radius = 0.011
	body.height = 0.06
	body.radial_segments = 12
	_mi(bolt, body, steel, Vector3(0, 0, 0.0), Vector3.ONE, Vector3(PI / 2, 0, 0))
	var arm := CylinderMesh.new()
	arm.top_radius = 0.004
	arm.bottom_radius = 0.005
	arm.height = 0.075
	# leva a SINISTRA della chela, vista da Aniele: la chela è girata di ~50°, quindi nel sistema del fucile
	# "sinistra sullo schermo" è in diagonale tra -x e avanti (misurato in t_cecchino). La mano sinistra la afferra.
	var dir := Vector3(-0.7, -0.08, -0.7).normalized()   # corta e bassa: il pomello resta sul fianco del guscio
	var lever := MeshInstance3D.new()
	lever.mesh = arm
	lever.material_override = steel
	lever.basis = Basis(Quaternion(Vector3.UP, dir))
	lever.position = dir * 0.0375
	bolt.add_child(lever)
	var knob := SphereMesh.new()
	knob.radius = 0.016
	knob.height = 0.032
	extras["knob"] = _mi(bolt, knob, Gen.mat(Color(0.08, 0.06, 0.05), 0.5, 0.3), dir * 0.082)
	# riflesso sulla lente dell'obiettivo: un lampo di luce che scorre quando giri la testa
	var glint := Gen.glow(Color(0.85, 0.95, 1.0), 2.5)
	extras["glint"] = _mi(sn, SphereMesh.new(), glint, Vector3(0.006, 0.188, -0.236), Vector3(0.012, 0.012, 0.004))
	sn.visible = false
	extras["sniper"] = sn
	extras["bolt"] = bolt


## Vampata alla bocca delle canne: stella di fiamma (due quadrati incrociati) e una sfera calda.
func _make_flash(parent: Node3D, pos: Vector3, size: float) -> Node3D:
	var f := Node3D.new()
	f.position = pos
	parent.add_child(f)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.55, 0.15, 0.9)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(size * 0.6, size * 1.6)
	for r in [0.0, PI / 2]:
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.rotation = Vector3(PI / 2, r, 0)
		mi.position.z = -size * 0.6
		f.add_child(mi)
	var sp := SphereMesh.new()
	sp.radius = size * 0.35
	sp.height = size * 0.7
	var core := Gen.glow(Color(1.0, 0.75, 0.35), 4.0)
	var c := MeshInstance3D.new()
	c.mesh = sp
	c.material_override = core
	f.add_child(c)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 3.0
	l.omni_range = 2.5
	f.add_child(l)
	f.visible = false
	return f


func _muzzle(fire_t: float) -> void:
	if not extras.has("flash_gun"):
		if extras.has("gun"):
			extras["flash_gun"] = [_make_flash(extras["gun"], Vector3(-0.026, 0.07, -0.42), 0.12), _make_flash(extras["gun"], Vector3(0.026, 0.07, -0.42), 0.12)]
		if extras.has("sniper"):
			extras["flash_sniper"] = [_make_flash(extras["sniper"], Vector3(0, 0.12, -0.73), 0.09)]
		if not extras.has("flash_gun"):
			return
	var on := fire_t < 0.07
	for f in extras["flash_gun"]:
		(f as Node3D).visible = on and mode == 2
		(f as Node3D).scale = Vector3.ONE * randf_range(0.8, 1.3)
		(f as Node3D).rotation.z = randf() * TAU
	if extras.has("flash_sniper"):
		for f in extras["flash_sniper"]:
			(f as Node3D).visible = on and mode == 4
			(f as Node3D).scale = Vector3.ONE * randf_range(0.9, 1.4)
			(f as Node3D).rotation.z = randf() * TAU


## Ciclo dell'otturatore dopo il colpo (t = secondi dallo sparo): su, indietro (bossolo), avanti, giù.
func bolt_anim(t: float) -> void:
	if not extras.has("bolt"):
		return
	var b: Node3D = extras["bolt"]
	var lift := 0.0
	var back := 0.0
	if t < 0.15:
		pass
	elif t < 0.3:
		lift = (t - 0.15) / 0.15
	elif t < 0.48:
		lift = 1.0
		back = (t - 0.3) / 0.18
	elif t < 0.66:
		lift = 1.0
		back = 1.0 - (t - 0.48) / 0.18
	elif t < 0.8:
		lift = 1.0 - (t - 0.66) / 0.14
	var e := func(x: float) -> float: return x * x * (3.0 - 2.0 * x)
	b.rotation.z = -e.call(clampf(lift, 0, 1)) * 0.8   # leva a sinistra: si alza ruotando verso l'alto
	b.position.z = 0.0 + e.call(clampf(back, 0, 1)) * 0.05


# ------------------------------------------------------------------ magia delle carte: ventaglio nella sinistra
var cards_node: Node3D = null


func set_cards(on: bool) -> void:
	if on and cards_node == null:
		_build_deck()
	if cards_node:
		cards_node.visible = on


## Una carta: dorso rosso con bordo bianco, fronte crema con un seme rosso.
func _card(parent: Node3D) -> Node3D:
	var c := Node3D.new()
	parent.add_child(c)
	var back := BoxMesh.new()
	back.size = Vector3(0.058, 0.0008, 0.088)
	_mi(c, back, deck_mats[0])
	var face := QuadMesh.new()
	face.size = Vector2(0.054, 0.084)
	_mi(c, face, deck_mats[1], Vector3(0, -0.0006, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
	var pip := QuadMesh.new()
	pip.size = Vector2(0.014, 0.014)
	_mi(c, pip, deck_mats[2], Vector3(0, -0.0008, 0), Vector3.ONE, Vector3(PI / 2, 0, PI / 4))
	var edge := QuadMesh.new()
	edge.size = Vector2(0.05, 0.08)
	_mi(c, edge, deck_mats[3], Vector3(0, 0.0005, 0), Vector3.ONE, Vector3(-PI / 2, 0, 0))
	return c


var deck_mats := []
var deck_low: Node3D = null    # metà bassa del mazzo
var deck_top: Node3D = null    # metà alta (taglio a una mano)
var flip_card: Node3D = null
var orbit := []


func _build_deck() -> void:
	deck_mats = [Gen.mat(Color(0.95, 0.94, 0.9), 0.6), Gen.mat(Color(0.93, 0.91, 0.85), 0.55),
		Gen.mat(Color(0.7, 0.05, 0.05), 0.5), Gen.mat(Color(0.55, 0.06, 0.07), 0.55)]
	cards_node = Node3D.new()
	left["g"].add_child(cards_node)
	# il mazzo nel palmo (presa del prestigiatore): carte parallele al palmo, sotto la mano
	cards_node.position = Vector3(0.012, 0.0, -0.15)
	cards_node.rotation = Vector3(1.1, 0.0, 0.25)   # di taglio verso la vista, come in una presa a pinza
	var stack_m := BoxMesh.new()
	stack_m.size = Vector3(0.058, 0.009, 0.088)
	deck_low = Node3D.new()
	cards_node.add_child(deck_low)
	_mi(deck_low, stack_m, deck_mats[0])
	_card(deck_low).position.y = -0.0048
	deck_top = Node3D.new()
	cards_node.add_child(deck_top)
	deck_top.position.y = -0.009
	_mi(deck_top, stack_m, deck_mats[0])
	_card(deck_top).position.y = -0.0048
	flip_card = _card(cards_node)
	for i in 8:
		var c := _card(cards_node)
		c.visible = false
		orbit.append(c)


## Giocherellare: taglio a una mano, una carta che fa la capriola; al trucco le carte orbitano intorno alla mano.
func _juggle(t: float, cast_t: float) -> void:
	if cards_node == null or deck_top == null:
		return
	# taglio a una mano ogni ~3 s: la metà alta si alza, ruota e torna sotto
	var cyc := fmod(t, 3.2) / 3.2
	var lift := sin(clampf((cyc - 0.55) / 0.4, 0.0, 1.0) * PI)
	deck_top.position = Vector3(0.0, -0.009 - lift * 0.035, -lift * 0.015)
	deck_top.rotation = Vector3(lift * 0.9, 0, 0)
	# una carta fa la capriola sopra il mazzo
	var fl := fmod(t * 0.9, 1.0)
	flip_card.visible = cyc < 0.5
	flip_card.position = Vector3(0.0, -0.016 - sin(fl * PI) * 0.05, -0.01)
	flip_card.rotation = Vector3(fl * TAU, 0, 0)
	# trucco: le carte si staccano e orbitano intorno alla mano, girando su se stesse, poi rientrano
	var k := clampf(cast_t / 1.4, 0.0, 1.0)
	var r := sin(k * PI) * 0.16
	for i in orbit.size():
		var c: Node3D = orbit[i]
		c.visible = cast_t < 1.4
		if not c.visible:
			continue
		var a := TAU * i / orbit.size() + cast_t * 5.0
		c.position = Vector3(cos(a) * r, -0.02 + sin(a * 2.0 + i) * 0.03 * sin(k * PI), sin(a) * r - 0.02)
		c.rotation = Vector3(cast_t * 9.0 + i, a, 0.3)



# ------------------------------------------------------------------ bottiglia di birra rotta (tasto V)
var bottle_node: Node3D = null


func _set_bottle(on: bool) -> void:
	if on and bottle_node == null:
		bottle_node = Node3D.new()
		left["g"].add_child(bottle_node)
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.32, 0.18, 0.05, 0.85)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.1
		glass.metallic_specular = 0.9
		var label := Gen.mat(Color(0.88, 0.85, 0.74), 0.7)
		var body := CylinderMesh.new()
		body.top_radius = 0.026
		body.bottom_radius = 0.03
		body.height = 0.16
		body.radial_segments = 14
		# impugnata dal collo, la parte rotta in avanti
		var root := Node3D.new()
		root.position = Vector3(0.0, -0.01, -0.06)
		root.rotation = Vector3(-0.45, 0, 0.15)   # impugnata dal collo, il vetro rotto sporge in su dal pugno
		bottle_node.add_child(root)
		_mi(root, body, glass, Vector3(0, 0.09, 0))
		var lb := CylinderMesh.new()
		lb.top_radius = 0.0305
		lb.bottom_radius = 0.0305
		lb.height = 0.05
		lb.radial_segments = 14
		_mi(root, lb, label, Vector3(0, 0.07, 0))
		var neck := CylinderMesh.new()
		neck.top_radius = 0.011
		neck.bottom_radius = 0.024
		neck.height = 0.06
		_mi(root, neck, glass, Vector3(0, -0.02, 0))
		# schegge del vetro rotto sul fondo, puntate in avanti
		for k in 6:
			var sh := CylinderMesh.new()
			sh.top_radius = 0.0
			sh.bottom_radius = 0.006
			sh.height = 0.03 + (k % 3) * 0.012
			sh.radial_segments = 4
			var a := TAU * k / 6.0
			_mi(root, sh, glass, Vector3(cos(a) * 0.024, 0.18, sin(a) * 0.024), Vector3.ONE, Vector3(sin(a) * 0.3, 0, -cos(a) * 0.3))
	if bottle_node:
		bottle_node.visible = on


# ------------------------------------------------------------------ siringa della supercarica
var syringe: Node3D = null
var plunger: Node3D = null


func _set_syringe(on: bool, t: float) -> void:
	if on and syringe == null:
		syringe = Node3D.new()
		left["g"].add_child(syringe)
		syringe.position = Vector3(0.01, 0.0, -0.1)
		syringe.rotation = Vector3(0, -PI / 2, 0)   # ago verso destra, verso la chela
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.85, 0.95, 1.0, 0.35)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.05
		var barrel := CylinderMesh.new()
		barrel.top_radius = 0.013
		barrel.bottom_radius = 0.013
		barrel.height = 0.11
		_mi(syringe, barrel, glass, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
		var fluid := CylinderMesh.new()
		fluid.top_radius = 0.011
		fluid.bottom_radius = 0.011
		fluid.height = 0.1
		syringe.set_meta("fluid", _mi(syringe, fluid, Gen.glow(Color(0.35, 0.95, 1.0), 3.0), Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0)))
		var needle := CylinderMesh.new()
		needle.top_radius = 0.0012
		needle.bottom_radius = 0.0012
		needle.height = 0.06
		_mi(syringe, needle, Gen.mat(Color(0.8, 0.8, 0.82), 0.2, 0.9), Vector3(0, 0, -0.085), Vector3.ONE, Vector3(PI / 2, 0, 0))
		plunger = Node3D.new()
		syringe.add_child(plunger)
		var rod := CylinderMesh.new()
		rod.top_radius = 0.004
		rod.bottom_radius = 0.004
		rod.height = 0.08
		_mi(plunger, rod, Gen.mat(Color(0.9, 0.9, 0.9), 0.4), Vector3(0, 0, 0.07), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var cap := CylinderMesh.new()
		cap.top_radius = 0.016
		cap.bottom_radius = 0.016
		cap.height = 0.005
		_mi(plunger, cap, Gen.mat(Color(0.2, 0.2, 0.22), 0.5), Vector3(0, 0, 0.11), Vector3.ONE, Vector3(PI / 2, 0, 0))
	if syringe == null:
		return
	syringe.visible = on
	if on:
		var push := clampf((t - 0.7) / 0.7, 0.0, 1.0)   # stantuffo giù, liquido che cala
		plunger.position.z = -0.09 * push
		var fl: Node3D = syringe.get_meta("fluid")
		fl.scale = Vector3(1, 1.0 - push * 0.95, 1)
		fl.position.z = -0.05 * push
