extends RefCounted
## Oggetti della Asset Factory (res://assets/props/*.glb): colore e occlusione cotti nei vertici.
## I materiali si riconoscono dal nome dato in Blender: opaco, metallo, luce, vetro.

const Gen = preload("res://scripts/gen.gd")

static var _parti := {}   # id -> [[Mesh, Material], ...]
static var _mat := {}


static func has(id: String) -> bool:
	return ResourceLoader.exists("res://assets/props/%s.glb" % id)


static func _materiale(nome: String) -> Material:
	if _mat.has(nome):
		return _mat[nome]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = false   # colori glTF lineari
	m.roughness = 0.88
	match nome:
		"metallo":
			m.metallic = 0.55
			m.roughness = 0.5
		"luce":
			m.vertex_color_use_as_albedo = false
			m.albedo_color = Color.BLACK
			m.emission_enabled = true
			m.emission = Color(1.0, 0.66, 0.26)
			m.emission_energy_multiplier = 1.6
		"vetro":
			m.roughness = 0.15
			m.metallic_specular = 0.8
		_:
			m.normal_enabled = true
			m.normal_texture = Gen.noise_tex(0.09, 128, true, null, 3, 17, 3.0)
			m.normal_scale = 0.45
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 1.6
	_mat[nome] = m
	return m


static func parti(id: String) -> Array:
	if _parti.has(id):
		return _parti[id]
	var out := []
	if has(id):
		var inst: Node = (load("res://assets/props/%s.glb" % id) as PackedScene).instantiate()
		for n in inst.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (n as MeshInstance3D).mesh
			var src := mesh.surface_get_material(0)
			out.append([mesh, _materiale(String(src.resource_name) if src != null else "opaco")])
		inst.free()
	_parti[id] = out
	return out


## Un esemplare. false se il modello non c'è (chi chiama usa il ripiego).
static func place(parent: Node3D, id: String, pos := Vector3.ZERO, yaw := 0.0, shadows := true) -> bool:
	var p := parti(id)
	for x in p:
		var mi := MeshInstance3D.new()
		mi.mesh = x[0]
		mi.material_override = x[1]
		mi.position = pos
		mi.rotation.y = yaw
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
	return not p.is_empty()
