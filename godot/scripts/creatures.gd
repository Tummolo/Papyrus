extends RefCounted
## Zombie (scheletro procedurale con animazione da codice) e gambero pistola del filmato.

const Gen = preload("res://scripts/gen.gd")
const Viewmodel = preload("res://scripts/viewmodel.gd")

const TYPES := {
	"contadino": {"hp": 70.0, "speed": 0.95, "dmg": 16.0, "reach": 1.35},
	"annegato": {"hp": 110.0, "speed": 0.7, "dmg": 20.0, "reach": 1.4},
	"corridore": {"hp": 45.0, "speed": 3.4, "dmg": 11.0, "reach": 1.25},
	"strisciante": {"hp": 40.0, "speed": 0.6, "dmg": 10.0, "reach": 1.15},
	"gonfio": {"hp": 90.0, "speed": 0.6, "dmg": 14.0, "reach": 1.3},
	# bestie del Bosco del Circeo (non boss): veloce, a cariche, enorme
	"lupo": {"hp": 95.0, "speed": 3.9, "dmg": 18.0, "reach": 1.5, "scale": 1.15, "beast": true},
	"daino": {"hp": 120.0, "speed": 2.8, "dmg": 22.0, "reach": 1.7, "scale": 1.25, "beast": true},
	"sasquatch": {"hp": 280.0, "speed": 1.9, "dmg": 34.0, "reach": 2.2, "scale": 1.65, "beast": true},
	# boss (storia.md cap. 5): scale = dimensione, name = nome e titolo a schermo, short = nome nei testi.
	# Le chiavi interne restano quelle del prototipo per non rompere i salvataggi.
	"bufalaro": {"hp": 650.0, "speed": 2.2, "dmg": 28.0, "reach": 2.6, "scale": 1.9, "name": "Maze, il Soverchiatore", "short": "Maze"},
	"signora": {"hp": 520.0, "speed": 2.0, "dmg": 24.0, "reach": 2.2, "scale": 1.6, "name": "Mattew, l'Immondo", "short": "Mattew"},
	"campanaro": {"hp": 800.0, "speed": 1.6, "dmg": 30.0, "reach": 3.0, "scale": 2.3, "name": "Lino, il Divoratore di Mondi", "short": "Lino"},
}


static func _plaid(a: Color, b: Color, c: Color) -> ImageTexture:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var sx := (x / 8) % 2 == 0
			var sy := (y / 8) % 2 == 0
			var col := a
			if sx and sy:
				col = c
			elif sx or sy:
				col = a.lerp(c, 0.45)
			if x % 16 == 3 or y % 16 == 3:
				col = col.lerp(b, 0.6)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _cloth(base: Color, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	if tex:
		m.albedo_texture = tex
		m.uv1_scale = Vector3(3, 3, 1)
	m.roughness = 0.95
	m.detail_enabled = true
	m.detail_mask = Gen.noise_tex(0.05, 128, false, Gen.ramp([Color(0, 0, 0), Color(0, 0, 0), Color(1, 1, 1)], [0.0, 0.62, 0.75]), 3, randi())
	m.detail_albedo = Gen.noise_tex(0.08, 64, false, Gen.ramp([Color(0.25, 0.02, 0.02), Color(0.12, 0.01, 0.01)], [0.0, 1.0]))
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	return m


static func _skin(base: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = Gen.noise_tex(0.06, 128, false, Gen.ramp([base.darkened(0.35), base, base.lightened(0.08), Color(0.3, 0.12, 0.1)], [0.0, 0.45, 0.8, 1.0]), 4, randi())
	m.roughness = rough
	return m


static func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scale: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


static func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 4
	return c


## Restituisce un dizionario con i nodi dello scheletro e i materiali (per il lampo quando è colpito).
static func build_zombie(kind: String, seed_: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var root := Node3D.new()
	var skin_c := Color(0.45, 0.48, 0.4)
	var shirt: StandardMaterial3D
	var pants: StandardMaterial3D
	var skin: StandardMaterial3D
	match kind:
		"annegato":
			skin = _skin(Color(0.56, 0.6, 0.6), 0.25)
			shirt = _cloth(Color(0.62, 0.62, 0.58))
			pants = _cloth(Color(0.12, 0.2, 0.3))
		"gonfio", "bufalaro":
			skin = _skin(Color(0.42, 0.5, 0.36), 0.3)
			shirt = _cloth(Color(0.3, 0.33, 0.25))
			pants = _cloth(Color(0.2, 0.18, 0.14))
		"signora":   # Mattew, l'Immondo: pelle grigioverde, vestaglia bordeaux lurida
			skin = _skin(Color(0.42, 0.47, 0.36), 0.3)
			shirt = _cloth(Color(0.28, 0.1, 0.08))
			pants = _cloth(Color(0.14, 0.12, 0.09))
		"campanaro":
			skin = _skin(Color(0.4, 0.42, 0.42), 0.5)
			shirt = _cloth(Color(0.07, 0.065, 0.06))
			pants = _cloth(Color(0.12, 0.1, 0.1))
		"lupo", "daino", "sasquatch":
			var fur: Color = {"lupo": Color(0.2, 0.19, 0.18), "daino": Color(0.36, 0.25, 0.16), "sasquatch": Color(0.26, 0.18, 0.11)}[kind]
			skin = _skin(fur, 0.9)
			shirt = _cloth(fur)
			pants = _cloth(fur.darkened(0.2))
		"corridore":
			skin = _skin(Color(0.5, 0.47, 0.42), 0.55)
			shirt = _cloth(Color(1, 1, 1), _plaid(Color(0.1, 0.12, 0.18), Color(0.8, 0.8, 0.8), Color(0.12, 0.14, 0.22)))
			pants = _cloth(Color(0.1, 0.11, 0.15))
		_:
			skin = _skin(skin_c, 0.55)
			var tints := [[Color(0.5, 0.08, 0.06), Color(0.05, 0.05, 0.05), Color(0.35, 0.05, 0.04)], [Color(0.18, 0.28, 0.16), Color(0.85, 0.8, 0.6), Color(0.12, 0.2, 0.1)], [Color(0.55, 0.45, 0.2), Color(0.1, 0.1, 0.1), Color(0.4, 0.3, 0.12)]]
			var t: Array = tints[rng.randi_range(0, 2)]
			shirt = _cloth(Color(1, 1, 1), _plaid(t[0], t[1], t[2]))
			pants = _cloth(Color(0.17, 0.22, 0.33))
	var dark := Gen.mat(Color(0.03, 0.02, 0.02), 0.4)
	var eye := Gen.mat(Color(0.75, 0.74, 0.62), 0.15)
	var teeth := Gen.mat(Color(0.7, 0.62, 0.45), 0.3)
	var hair := Gen.mat(Color(0.1, 0.08, 0.06).lightened(rng.randf() * 0.25), 0.9)
	var hips := _joint(root, Vector3(0, 0.95, 0))
	_part(hips, _capsule(0.15, 0.36), pants, Vector3(0, 0, 0), Vector3(1.15, 1, 0.8), Vector3(0, 0, PI / 2))
	var spine := _joint(hips, Vector3(0, 0.05, 0))
	_part(spine, _capsule(0.17, 0.6), shirt, Vector3(0, 0.27, 0), Vector3(1.12, 1, 0.72))
	var chest := _joint(spine, Vector3(0, 0.5, 0))
	var neck := _joint(chest, Vector3(0, 0.07, 0))
	_part(neck, _capsule(0.045, 0.14), skin, Vector3(0, 0.05, 0))
	var head := _joint(neck, Vector3(0, 0.15, 0))
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.22
	_part(head, sm, skin, Vector3(0, 0.03, 0), Vector3(0.92, 1.1, 1.0))
	_part(head, sm, hair, Vector3(0, 0.07, 0.015), Vector3(0.97, 0.75, 1.02))
	_part(head, sm, skin, Vector3(0, -0.06, -0.035), Vector3(0.62, 0.42, 0.62))
	_part(head, sm, dark, Vector3(0, -0.055, -0.085), Vector3(0.32, 0.2, 0.12))
	_part(head, sm, teeth, Vector3(0, -0.035, -0.088), Vector3(0.27, 0.05, 0.08))
	for s in [-1, 1]:
		_part(head, sm, dark, Vector3(s * 0.04, 0.035, -0.088), Vector3(0.2, 0.17, 0.1))
		_part(head, sm, eye, Vector3(s * 0.04, 0.035, -0.097), Vector3(0.07, 0.07, 0.05))
	var arms := []
	var forearms := []
	for s in [-1, 1]:
		var sh := _joint(chest, Vector3(s * 0.22, 0.0, 0))
		_part(sh, _capsule(0.055, 0.32), shirt, Vector3(0, -0.14, 0))
		var el := _joint(sh, Vector3(0, -0.29, 0))
		_part(el, _capsule(0.045, 0.29), skin, Vector3(0, -0.13, 0))
		_part(el, sm, skin, Vector3(0, -0.29, -0.01), Vector3(0.38, 0.5, 0.25))
		arms.append(sh)
		forearms.append(el)
	var legs := []
	var shins := []
	for s in [-1, 1]:
		var th := _joint(hips, Vector3(s * 0.1, -0.04, 0))
		_part(th, _capsule(0.075, 0.48), pants, Vector3(0, -0.22, 0))
		var kn := _joint(th, Vector3(0, -0.44, 0))
		_part(kn, _capsule(0.058, 0.46), pants, Vector3(0, -0.21, 0))
		var bm := BoxMesh.new()
		bm.size = Vector3(0.11, 0.08, 0.26)
		_part(kn, bm, dark, Vector3(0, -0.45, -0.05))
		legs.append(th)
		shins.append(kn)
	_use_mpfb_body(kind, root, hips, spine, chest, neck, head, arms, forearms, legs, shins)
	if kind in ["contadino", "corridore", "annegato", "gonfio"] and rng.randf() < 0.18:
		# a qualcuno manca un avambraccio: moncherino sanguinante con l'osso che sporge
		var lost: Node3D = forearms[rng.randi() % 2]
		for ch in lost.get_children():
			if ch is MeshInstance3D:
				(ch as MeshInstance3D).visible = false
		var smm := SphereMesh.new()
		_part(lost, smm, Gen.mat(Color(0.35, 0.02, 0.02), 0.3), Vector3(0, -0.02, 0), Vector3.ONE * 0.045)
		_part(lost, _capsule(0.012, 0.12), Gen.mat(Color(0.85, 0.8, 0.7), 0.5), Vector3(0, -0.06, 0))
	if kind == "annegato":
		var algae := Gen.mat(Color(0.12, 0.22, 0.1), 0.3)
		for k in 5:
			_part(spine, _capsule(0.012, rng.randf_range(0.2, 0.4)), algae, Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.1, 0.45), rng.randf_range(-0.13, 0.13)))
	var glowm := Gen.glow(Color(0.5, 1.0, 0.3), 2.2)
	# boss rifatti in Blender (tools/blender/boss.py): corna, campana, tonaca, melma sono già nel modello
	var boss_v2: bool = _mpfb_data(kind).get("joints", {}).has("boss_v2")
	if boss_v2 and kind == "signora":   # mosche (sferette nere, non più quadrati) intorno alla testa e alla pancia
		for at in [[head, 0.35, 26], [chest, 0.45, 18]]:
			var flies := CPUParticles3D.new()
			flies.amount = at[2]
			flies.lifetime = 1.6
			flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			flies.emission_sphere_radius = at[1]
			flies.gravity = Vector3.ZERO
			flies.initial_velocity_min = 0.2
			flies.initial_velocity_max = 0.7
			flies.spread = 180.0
			flies.orbit_velocity_min = 0.6
			flies.orbit_velocity_max = 1.4
			var fm := SphereMesh.new()
			fm.radius = 0.008
			fm.height = 0.012
			fm.radial_segments = 4
			fm.rings = 2
			fm.material = Gen.mat(Color(0.02, 0.02, 0.02), 0.5)
			flies.mesh = fm
			(at[0] as Node3D).add_child(flies)
	var heart_n: Node3D = null
	if boss_v2 and kind == "bufalaro":   # storia BOSS-01: la pustola verde (punto debole) e il forcone piantato nella schiena
		var pusm := Gen.mat(Color(0.42, 0.55, 0.14), 0.12)
		pusm.emission_enabled = true   # lucida e appena accesa: si legge il volume, non un disco verde
		pusm.emission = Color(0.3, 0.75, 0.1)
		pusm.emission_energy_multiplier = 0.35
		for pu in [[0.06, -0.08, 0.3, 0.085], [-0.05, -0.16, 0.29, 0.05], [0.12, -0.18, 0.27, 0.04]]:
			_part(chest, sm, pusm, Vector3(pu[0], pu[1], pu[2]), Vector3.ONE * float(pu[3]) * 10.0)
		var wood2 := Gen.mat(Color(0.3, 0.2, 0.1), 0.8)
		var fork := Node3D.new()
		fork.position = Vector3(-0.12, 0.0, 0.16)
		fork.rotation = Vector3(1.05, 0, 0.25)
		chest.add_child(fork)
		_part(fork, _capsule(0.02, 0.9), wood2, Vector3(0, 0.45, 0))
		var tine := Gen.mat(Color(0.3, 0.28, 0.26), 0.4, 0.7)
		for k in 3:
			_part(fork, _capsule(0.01, 0.22), tine, Vector3((k - 1) * 0.06, 0.0, 0))
		_part(fork, _capsule(0.012, 0.16), tine, Vector3(0, 0.1, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
	if boss_v2 and kind == "campanaro":   # storia BOSS-03: occhi di brace sotto l'orlo, fiammelle dei moccoli, campanello
		var ember2 := Gen.glow(Color(1.0, 0.3, 0.05), 1.1)
		var fl2 := Gen.glow(Color(1.0, 0.6, 0.2), 3.0)
		for sx in [-1, 1]:
			_part(head, sm, ember2, Vector3(sx * 0.06, -0.125, -0.165), Vector3(0.2, 0.1, 0.1))
		for k in 3:
			_part(chest, sm, fl2, Vector3((k - 1) * 0.073, 0.155 + 0.022 * k, 0.12), Vector3(0.12, 0.28, 0.12))
		var lk := TorusMesh.new()
		lk.inner_radius = 0.012
		lk.outer_radius = 0.026
		lk.rings = 10
		lk.ring_segments = 5
		for k in 6:
			_part(forearms[0], lk, Gen.mat(Color(0.16, 0.15, 0.14), 0.5, 0.7), Vector3(0, -0.3 - k * 0.042, 0), Vector3(1, 1, 1.6), Vector3(PI / 2, (k % 2) * PI / 2, 0))
		var hb2 := CylinderMesh.new()
		hb2.top_radius = 0.035
		hb2.bottom_radius = 0.085
		hb2.height = 0.11
		hb2.radial_segments = 12
		_part(forearms[0], hb2, Gen.mat(Color(0.4, 0.28, 0.12), 0.45, 0.8), Vector3(0, -0.6, 0))
	if boss_v2 and kind == "campanaro":   # maglie della catena: nel modello erano cerchi senza facce, la mazza sembrava volare
		var lk2 := TorusMesh.new()
		lk2.inner_radius = 0.013
		lk2.outer_radius = 0.027
		lk2.rings = 10
		lk2.ring_segments = 5
		for k in 12:
			_part(forearms[1], lk2, Gen.mat(Color(0.16, 0.15, 0.14), 0.5, 0.7), Vector3(0, -0.2 - k * 0.04, 0), Vector3(1, 1, 1.5), Vector3(PI / 2, (k % 2) * PI / 2, 0))
	if boss_v2 and kind == "campanaro":   # il cuore nello squarcio: luce vera, pulsa con il rintocco
		var heart := _part(chest, sm, Gen.glow(Color(1.0, 0.35, 0.08), 3.0), Vector3(0, 0.08, -0.17), Vector3(0.07, 0.09, 0.04))
		var hl := OmniLight3D.new()
		hl.light_color = Color(1.0, 0.4, 0.12)
		hl.light_energy = 1.8
		hl.omni_range = 4.0
		hl.position = Vector3(0, 0.08, -0.3)
		chest.add_child(hl)
		heart.name = "cuore"
		heart_n = heart
	match ("" if boss_v2 else kind):
		"strisciante":
			for l in legs:
				(l as Node3D).visible = false
		"gonfio":
			spine.get_child(0).scale = Vector3(1.7, 1.15, 1.5)
			for k in 6:
				_part(spine, sm, glowm, Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.1, 0.45), rng.randf_range(-0.16, 0.16)), Vector3.ONE * rng.randf_range(0.2, 0.4))
		"bufalaro":
			spine.get_child(0).scale = Vector3(1.6, 1.1, 1.3)
			_part(chest, sm, skin, Vector3(0, 0.05, 0.16), Vector3(1.9, 1.4, 1.5))
			_part(chest, sm, glowm, Vector3(0.05, 0.12, 0.3), Vector3.ONE * 0.75)
			var pole := CylinderMesh.new()
			pole.top_radius = 0.02
			pole.bottom_radius = 0.025
			pole.height = 1.6
			var wood := Gen.mat(Color(0.3, 0.2, 0.1), 0.8)
			_part(forearms[1], pole, wood, Vector3(0, -0.3, -0.2), Vector3.ONE, Vector3(1.2, 0, 0))
			for k in 3:
				var prong := CylinderMesh.new()
				prong.top_radius = 0.0
				prong.bottom_radius = 0.015
				prong.height = 0.35
				_part(forearms[1], prong, Gen.mat(Color(0.35, 0.33, 0.3), 0.4, 0.7), Vector3((k - 1) * 0.06, -0.18, -0.95), Vector3.ONE, Vector3(-PI / 2 + 1.2, 0, 0))
		"signora":
			# Mattew, l'Immondo: lungo e curvo, coperto della melma delle piscine abbandonate,
			# vestaglia da villa a brandelli, unghie lunghissime, mosche intorno alla testa
			var slime := Gen.mat(Color(0.26, 0.34, 0.08), 0.05, 0.15)
			var nail := Gen.mat(Color(0.55, 0.5, 0.38), 0.35)
			spine.rotation.x = 0.35
			neck.rotation.x = -0.25
			for a in arms:
				(a as Node3D).scale = Vector3(0.9, 1.5, 0.9)
			var real_body := not _mpfb_data(kind).is_empty()   # col corpo MPFB vestaglia e melma sono già sul modello
			var robe := CylinderMesh.new()
			robe.top_radius = 0.2
			robe.bottom_radius = 0.33
			robe.height = 0.7
			robe.radial_segments = 9
			if not real_body:
				_part(hips, robe, shirt, Vector3(0, -0.28, 0))
			for k in (0 if real_body else 10):
				var a := TAU * k / 10.0 + rng.randf_range(-0.15, 0.15)
				var st := BoxMesh.new()
				st.size = Vector3(0.12, rng.randf_range(0.15, 0.4), 0.02)
				_part(hips, st, shirt, Vector3(sin(a) * 0.35, -0.7, cos(a) * 0.35), Vector3.ONE, Vector3(rng.randf_range(-0.3, 0.3), a, rng.randf_range(-0.2, 0.2)))
			# melma: chiazze lucide su testa, spalle e petto, gocce che colano
			for i in (0 if real_body else 9):
				var where: Node3D = [head, chest, chest, spine, hips][i % 5]
				_part(where, sm, slime, Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.05, 0.12), rng.randf_range(-0.12, 0.12)), Vector3.ONE * rng.randf_range(0.5, 0.95))
			for i in (0 if real_body else 7):
				var drip := CapsuleMesh.new()
				drip.radius = 0.012
				drip.height = rng.randf_range(0.08, 0.22)
				_part([chest, head, spine][i % 3], drip, slime, Vector3(rng.randf_range(-0.14, 0.14), -0.12, rng.randf_range(-0.1, 0.12)))
			# unghie
			for f in forearms:
				for k in 4:
					var cone := CylinderMesh.new()
					cone.top_radius = 0.0
					cone.bottom_radius = 0.012
					cone.height = 0.2
					_part(f, cone, nail, Vector3((k - 1.5) * 0.025, -0.36, -0.03), Vector3.ONE, Vector3(-0.3, 0, 0))
			# mosche
			var flies := CPUParticles3D.new()
			flies.amount = 26
			flies.lifetime = 1.6
			flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			flies.emission_sphere_radius = 0.35
			flies.gravity = Vector3.ZERO
			flies.initial_velocity_min = 0.2
			flies.initial_velocity_max = 0.6
			flies.spread = 180.0
			flies.orbit_velocity_min = 0.6
			flies.orbit_velocity_max = 1.2
			var fm := BoxMesh.new()
			fm.size = Vector3.ONE * 0.022
			fm.material = Gen.mat(Color(0.02, 0.02, 0.02), 0.5)
			flies.mesh = fm
			flies.position = Vector3(0, 0.1, 0)
			head.add_child(flies)
		"lupo":
			# lupo mannaro: curvo, muso lungo con zanne, orecchie a punta, occhi gialli, artigli
			spine.rotation.x = 0.45
			neck.rotation.x = -0.35
			var furm := Gen.mat(Color(0.16, 0.15, 0.14), 0.95)
			var fang := Gen.mat(Color(0.88, 0.84, 0.72), 0.3)
			_part(head, sm, furm, Vector3(0, 0.02, 0.02), Vector3(1.05, 1.0, 1.1))
			var snout := CapsuleMesh.new()
			snout.radius = 0.055
			snout.height = 0.26
			_part(head, snout, furm, Vector3(0, -0.02, -0.14), Vector3(1.0, 0.85, 1.0), Vector3(PI / 2 - 0.15, 0, 0))
			_part(head, sm, Gen.mat(Color(0.03, 0.02, 0.02), 0.3), Vector3(0, 0.0, -0.265), Vector3(0.22, 0.18, 0.15))
			for sx in [-1, 1]:
				var ear := CylinderMesh.new()
				ear.top_radius = 0.0
				ear.bottom_radius = 0.035
				ear.height = 0.12
				_part(head, ear, furm, Vector3(sx * 0.06, 0.13, 0.03), Vector3.ONE, Vector3(-0.2, 0, sx * -0.3))
				_part(head, sm, Gen.glow(Color(1.0, 0.75, 0.1), 3.0), Vector3(sx * 0.045, 0.04, -0.09), Vector3.ONE * 0.12)
				for k in 2:
					var t := CylinderMesh.new()
					t.top_radius = 0.0
					t.bottom_radius = 0.008
					t.height = 0.045
					_part(head, t, fang, Vector3(sx * (0.025 + k * 0.012), -0.07, -0.2 - k * 0.03), Vector3.ONE, Vector3(PI, 0, 0))
			for f in forearms:
				for k in 4:
					var cl := CylinderMesh.new()
					cl.top_radius = 0.0
					cl.bottom_radius = 0.01
					cl.height = 0.12
					_part(f, cl, fang, Vector3((k - 1.5) * 0.022, -0.36, -0.04), Vector3.ONE, Vector3(-0.4, 0, 0))
		"daino":
			# daino demoniaco: in piedi sulle zampe, cranio scarnificato con palchi enormi, occhi rossi
			var bone := Gen.mat(Color(0.82, 0.78, 0.66), 0.55)
			var dark2 := Gen.mat(Color(0.05, 0.03, 0.02), 0.4)
			_part(head, sm, bone, Vector3(0, 0.02, -0.02), Vector3(0.75, 0.9, 1.0))
			var muz := CapsuleMesh.new()
			muz.radius = 0.045
			muz.height = 0.24
			_part(head, muz, bone, Vector3(0, -0.05, -0.13), Vector3.ONE, Vector3(PI / 2 - 0.4, 0, 0))
			for sx in [-1, 1]:
				_part(head, sm, dark2, Vector3(sx * 0.045, 0.03, -0.08), Vector3.ONE * 0.22)
				_part(head, sm, Gen.glow(Color(1.0, 0.1, 0.05), 4.0), Vector3(sx * 0.045, 0.03, -0.1), Vector3.ONE * 0.07)
				# palco: tronco principale e quattro punte
				var beam := CylinderMesh.new()
				beam.top_radius = 0.008
				beam.bottom_radius = 0.016
				beam.height = 0.42
				var ant := Node3D.new()
				ant.position = Vector3(sx * 0.05, 0.1, 0.0)
				ant.rotation = Vector3(0.3, 0, sx * -0.55)
				head.add_child(ant)
				_part(ant, beam, bone, Vector3(0, 0.21, 0))
				for k in 4:
					var tine := CylinderMesh.new()
					tine.top_radius = 0.003
					tine.bottom_radius = 0.009
					tine.height = 0.16 - k * 0.02
					_part(ant, tine, bone, Vector3(0, 0.1 + k * 0.09, -0.05), Vector3.ONE, Vector3(-0.9, 0, sx * 0.2 * k))
			for l in shins:
				_part(l, sm, dark2, Vector3(0, -0.47, -0.02), Vector3(0.45, 0.3, 0.6))   # zoccoli
			for a in arms:
				(a as Node3D).scale = Vector3(0.8, 1.25, 0.8)
		"sasquatch":
			# sasquatch: testa da primate con arcata sopracciliare, braccia lunghissime
			var furs := Gen.mat(Color(0.2, 0.14, 0.09), 0.95)
			var face := Gen.mat(Color(0.12, 0.09, 0.07), 0.7)
			_part(head, sm, furs, Vector3(0, 0.04, 0.02), Vector3(1.25, 1.3, 1.2))
			_part(head, sm, face, Vector3(0, -0.01, -0.07), Vector3(0.85, 0.85, 0.5))
			var brow := CapsuleMesh.new()
			brow.radius = 0.025
			brow.height = 0.2
			_part(head, brow, furs, Vector3(0, 0.06, -0.1), Vector3.ONE, Vector3(0, 0, PI / 2))
			for sx in [-1, 1]:
				_part(head, sm, Gen.glow(Color(0.9, 0.6, 0.2), 1.5), Vector3(sx * 0.04, 0.02, -0.12), Vector3.ONE * 0.07)
			for a in arms:
				(a as Node3D).scale = Vector3(1.2, 1.5, 1.2)
			spine.rotation.x = 0.25
		"campanaro":
			# il campanaro della Torre Civica: tonaca a brandelli, una campana di bronzo al posto della testa,
			# il cuore acceso dentro uno squarcio nel petto, il battacchio di ferro come mazza
			var bronze := Gen.mat(Color(0.58, 0.42, 0.18), 0.32, 0.85)
			var iron := Gen.mat(Color(0.17, 0.16, 0.15), 0.55, 0.8)
			var rope := Gen.mat(Color(0.33, 0.27, 0.17), 0.95)
			var ember := Gen.glow(Color(1.0, 0.3, 0.08), 2.0)
			# tonaca: corpo lungo fino a terra e brandelli irregolari sull'orlo
			var robe := CylinderMesh.new()
			robe.top_radius = 0.2
			robe.bottom_radius = 0.37
			robe.height = 1.0
			robe.radial_segments = 10
			_part(hips, robe, shirt, Vector3(0, -0.45, 0))
			for k in 12:
				var a := TAU * k / 12.0 + rng.randf_range(-0.12, 0.12)
				var st := BoxMesh.new()
				st.size = Vector3(0.13, rng.randf_range(0.18, 0.42), 0.02)
				_part(hips, st, shirt, Vector3(sin(a) * 0.41, -0.98, cos(a) * 0.41), Vector3.ONE, Vector3(rng.randf_range(-0.25, 0.25), a, rng.randf_range(-0.2, 0.2)))
			# pieghe della tonaca e stola che continua fino all'orlo
			for sx in [-1, 1]:
				var st2 := BoxMesh.new()
				st2.size = Vector3(0.05, 0.85, 0.012)
				_part(hips, st2, Gen.mat(Color(0.2, 0.05, 0.07), 0.9), Vector3(sx * 0.14, -0.42, -0.27), Vector3.ONE, Vector3(-0.17, 0, 0))
			var belt := TorusMesh.new()
			belt.inner_radius = 0.17
			belt.outer_radius = 0.2
			_part(hips, belt, rope, Vector3(0, 0.04, 0), Vector3(1.1, 1, 0.8))
			# mantellina da sacrestano sulle spalle, con orlo sfilacciato
			var cape := CylinderMesh.new()
			cape.top_radius = 0.15
			cape.bottom_radius = 0.38
			cape.height = 0.2
			cape.radial_segments = 12
			_part(chest, cape, shirt, Vector3(0, 0.02, 0.06), Vector3(1.0, 1.0, 0.75))
			for k in 7:
				var a := PI * 0.35 + PI * 1.3 * k / 6.0   # solo dietro e sui fianchi: il petto squarciato resta in vista
				var fr := BoxMesh.new()
				fr.size = Vector3(0.07, rng.randf_range(0.06, 0.14), 0.012)
				_part(chest, fr, shirt, Vector3(sin(a) * 0.36, -0.12, 0.06 + cos(a) * 0.27), Vector3.ONE, Vector3(0, a, 0))
			# stola sbiadita, due strisce porpora giù per il davanti
			var stole := Gen.mat(Color(0.2, 0.05, 0.07), 0.9)
			for sx in [-1, 1]:
				var stp := BoxMesh.new()
				stp.size = Vector3(0.05, 0.75, 0.012)
				_part(spine, stp, stole, Vector3(sx * 0.15, 0.05, -0.155), Vector3.ONE, Vector3(0.06, 0, sx * -0.04))
				_part(spine, sm, Gen.mat(Color(0.6, 0.5, 0.25), 0.4, 0.8), Vector3(sx * 0.15, -0.28, -0.165), Vector3(0.18, 0.18, 0.06))
			# gobba e spalle larghe
			_part(chest, sm, shirt, Vector3(0, 0.0, 0.13), Vector3(2.0, 1.4, 1.4))
			# petto squarciato: buco scuro, costole, brace
			_part(chest, sm, dark, Vector3(0, -0.24, -0.15), Vector3(1.0, 1.1, 0.35))
			_part(chest, sm, ember, Vector3(0, -0.25, -0.145), Vector3(0.75, 0.85, 0.45))
			for k in 4:
				_part(chest, _capsule(0.008, 0.2), skin, Vector3(0, -0.31 + k * 0.045, -0.18), Vector3.ONE, Vector3(0, 0, PI / 2))
			# testa: via la faccia, dentro una campana
			for c in head.get_children():
				(c as Node3D).visible = false
			var bell := CylinderMesh.new()
			bell.top_radius = 0.15
			bell.bottom_radius = 0.31
			bell.height = 0.33
			bell.radial_segments = 16
			_part(head, bell, bronze, Vector3(0, 0.02, 0))
			_part(head, sm, bronze, Vector3(0, 0.18, 0), Vector3(1.4, 0.6, 1.4))
			var lip := TorusMesh.new()
			lip.inner_radius = 0.29
			lip.outer_radius = 0.34
			_part(head, lip, Gen.mat(Color(0.25, 0.36, 0.3), 0.6, 0.5), Vector3(0, -0.15, 0))
			_part(head, _capsule(0.02, 0.1), iron, Vector3(0, 0.26, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
			# due occhi accesi che filtrano da sotto l'orlo
			for sx in [-1, 1]:
				_part(head, sm, ember, Vector3(sx * 0.075, -0.2, -0.19), Vector3(0.28, 0.12, 0.12))
			# la corda della campana, spezzata, che pende dietro
			_part(head, _capsule(0.018, 1.1), rope, Vector3(0.05, -0.35, 0.22), Vector3.ONE, Vector3(0.15, 0, 0.1))
			# braccia lunghe; a destra il battacchio di ferro
			for ar in arms:
				(ar as Node3D).scale = Vector3(1.15, 1.3, 1.15)
			_part(forearms[1], _capsule(0.03, 0.75), iron, Vector3(0, -0.55, -0.05))
			var knob := SphereMesh.new()
			knob.radius = 0.12
			knob.height = 0.26
			_part(forearms[1], knob, iron, Vector3(0, -0.95, -0.05), Vector3(1, 1.25, 1))
			# fascia di ferro sul battacchio e chiodi
			var band := TorusMesh.new()
			band.inner_radius = 0.1
			band.outer_radius = 0.14
			_part(forearms[1], band, iron, Vector3(0, -0.92, -0.05))
			for k in 5:
				var a := TAU * k / 5.0
				var nail := CylinderMesh.new()
				nail.top_radius = 0.0
				nail.bottom_radius = 0.018
				nail.height = 0.09
				_part(forearms[1], nail, iron, Vector3(sin(a) * 0.13, -1.0, -0.05 + cos(a) * 0.13), Vector3.ONE, Vector3(cos(a) * PI / 2, 0, -sin(a) * PI / 2))
			# a sinistra una catena (maglie piccole, alternate) con un campanello
			var link := TorusMesh.new()
			link.inner_radius = 0.012
			link.outer_radius = 0.026
			for k in 7:
				_part(forearms[0], link, iron, Vector3(0, -0.33 - k * 0.042, 0), Vector3(1, 1, 1.6), Vector3(PI / 2, (k % 2) * PI / 2, 0))
			var hb := CylinderMesh.new()
			hb.top_radius = 0.035
			hb.bottom_radius = 0.085
			hb.height = 0.11
			_part(forearms[0], hb, bronze, Vector3(0, -0.66, 0))
			_part(forearms[0], sm, iron, Vector3(0, -0.73, 0), Vector3.ONE * 0.2)
			# corona della campana: borchie tutt'intorno
			for k in 8:
				var a := TAU * k / 8.0
				_part(head, sm, iron, Vector3(sin(a) * 0.2, 0.1, cos(a) * 0.2), Vector3.ONE * 0.12)
			# sangue colato da sotto l'orlo sulla tonaca
			var blood := Gen.mat(Color(0.22, 0.02, 0.02), 0.3)
			for k in 4:
				var dr := BoxMesh.new()
				dr.size = Vector3(0.025, rng.randf_range(0.18, 0.4), 0.01)
				_part(chest, dr, blood, Vector3(-0.12 + k * 0.08, -0.02 - dr.size.y * 0.5 + 0.12, -0.185))
			# bottoni della tonaca giù per il davanti
			for k in 6:
				_part(spine, sm, dark, Vector3(0, 0.05 + k * 0.075, -0.13), Vector3.ONE * 0.12)
			# capi della corda della cintura che pendono
			for sx in [-1, 1]:
				_part(hips, _capsule(0.014, 0.5), rope, Vector3(sx * 0.07, -0.25, -0.17), Vector3.ONE, Vector3(0, 0, sx * 0.12))
			# moccoli di cera accesi sulla gobba, come un altare che cammina
			var wax := Gen.mat(Color(0.82, 0.78, 0.66), 0.6)
			var flame := Gen.glow(Color(1.0, 0.6, 0.2), 3.0)
			for k in 3:
				var cdl := CylinderMesh.new()
				cdl.top_radius = 0.025
				cdl.bottom_radius = 0.03
				cdl.height = rng.randf_range(0.08, 0.16)
				var cp := Vector3(-0.12 + k * 0.12, 0.17 + cdl.height * 0.5, 0.2)
				_part(chest, cdl, wax, cp)
				_part(chest, sm, flame, cp + Vector3(0, cdl.height * 0.5 + 0.025, 0), Vector3(0.12, 0.25, 0.12))
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		# ombre solo per i boss: per gli zombie comuni nella nebbia non si vedono e costano il doppio
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if TYPES[kind].has("name") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sc: float = TYPES[kind].get("scale", rng.randf_range(0.94, 1.06))
	root.scale = Vector3.ONE * sc
	_details(kind, rng, head, chest, arms, forearms)
	return {"root": root, "hips": hips, "spine": spine, "chest": chest, "neck": neck, "head": head, "arms": arms, "forearms": forearms, "legs": legs, "shins": shins, "mats": [skin, shirt, pants], "phase": rng.randf() * TAU, "drag": rng.randi_range(0, 1), "tilt": rng.randf_range(-0.45, 0.45), "kind": kind, "heart": heart_n, "crawl": kind == "strisciante"}


## Anima lo scheletro. s: velocità attuale, atk (0..1 durante il morso), hurt (0..1), dead_t, t
static func animate_zombie(z: Dictionary, s: float, atk: float, hurt: float, dead_t: float, dt: float, run: bool) -> void:
	var r: Dictionary = z["rig"]
	var ph: float = r["phase"]
	var rate := 7.0 if run else 3.2
	ph += dt * (0.6 + s * rate)
	r["phase"] = ph
	var t: float = Time.get_ticks_msec() / 1000.0
	var amp := clampf(s / (3.0 if run else 0.9), 0.0, 1.0)
	var drag: int = r["drag"]
	var legs: Array = r["legs"]
	var shins: Array = r["shins"]
	var arms: Array = r["arms"]
	var fore: Array = r["forearms"]
	for i in 2:
		var side_amp := amp * (0.45 if (i == drag and not run) else (1.0 if run else 0.7))
		var sw := sin(ph + i * PI)
		legs[i].rotation = Vector3(sw * 0.55 * side_amp, 0, 0)
		shins[i].rotation = Vector3(-maxf(0.0, sin(ph + i * PI + 1.2)) * (1.1 if run else 0.7) * side_amp - (0.0 if run else 0.08), 0, 0)
	var hips: Node3D = r["hips"]
	hips.position.y = 0.95 - absf(sin(ph)) * 0.04 * amp
	hips.rotation = Vector3(0, sin(ph) * 0.12 * amp, sin(ph) * 0.06 * amp)
	var spine: Node3D = r["spine"]
	var lean := -0.42 if run else -0.2
	spine.rotation = Vector3(lean + sin(t * 1.3 + ph) * 0.04 - atk * 0.35 + hurt * 0.6, 0, sin(ph) * 0.05)
	var head: Node3D = r["head"]
	head.rotation = Vector3(sin(t * 0.9) * 0.15 - atk * 0.3 + hurt * 0.5, sin(t * 0.7 + ph) * 0.25, r["tilt"] + sin(t * 1.1) * 0.08)
	for i in 2:
		var reach := 1.35 if not run else 0.45
		var sway := sin(t * 1.7 + i * 1.3) * 0.12
		if run:
			arms[i].rotation = Vector3(-sin(ph + i * PI) * 0.9, 0, (i * 2 - 1) * -0.15)
			fore[i].rotation = Vector3(1.2, 0, 0)
		else:
			arms[i].rotation = Vector3(reach + sway + atk * 0.35 - (0.9 if i == drag else 0.0) * 0.4, 0, (i * 2 - 1) * -0.1 * (1.0 - atk))
			fore[i].rotation = Vector3(0.25 + atk * 0.2 + sin(t * 2.3 + i) * 0.08, 0, 0)
	# andature proprie di boss e bestie (al posto della posa unica a braccia alzate)
	match String(r.get("kind", "")):
		"bufalaro":   # Maze: curvo, braccia larghe e basse, passi pesanti; attacco = braccio alzato e abbattuto
			hips.position.y = 0.95 - absf(sin(ph)) * 0.08 * amp
			spine.rotation.x = -0.38 + sin(t * 1.1) * 0.03 - atk * 0.25 + hurt * 0.5
			head.rotation.x = 0.25 + sin(t * 0.8) * 0.06
			for i in 2:
				var smash := atk * (2.6 if i == 1 else 0.4)   # il palo è nella destra
				arms[i].rotation = Vector3(0.25 + sin(ph + i * PI) * 0.35 * amp + smash - (atk * atk * 3.0 if i == 1 else 0.0), 0, (i * 2 - 1) * -0.42)
				fore[i].rotation = Vector3(0.45 + atk * 0.6, 0, 0)
		"signora":   # Mattew: ciondola da un lato all'altro, braccia molli, testa che ciondola
			hips.rotation.z = sin(ph) * 0.22 * maxf(amp, 0.4)
			spine.rotation = Vector3(-0.12 - atk * 0.4 + hurt * 0.5, 0, -sin(ph) * 0.18)
			head.rotation.z = float(r["tilt"]) + sin(t * 0.8) * 0.25
			for i in 2:
				arms[i].rotation = Vector3(0.35 + sin(ph * 0.5 + i) * 0.25 + atk * 1.2, 0, (i * 2 - 1) * -0.25)
				fore[i].rotation = Vector3(0.3 + sin(t * 1.5 + i) * 0.15, 0, 0)
		"campanaro":   # Lino: dritto e lento; un braccio fa roteare la catena con la mazza
			spine.rotation = Vector3(-0.05 + sin(t * 0.6) * 0.03 - atk * 0.3 + hurt * 0.4, 0, 0)
			head.rotation = Vector3(sin(t * 0.5) * 0.08, sin(t * 0.4) * 0.2, 0)
			var w := t * (3.0 + atk * 6.0)
			arms[1].rotation = Vector3(0.9 + sin(w) * 0.7, 0, 0.5 - cos(w) * 0.45)   # la catena è nella destra
			fore[1].rotation = Vector3(0.3, 0, 0)
			arms[0].rotation = Vector3(0.1 + sin(ph) * 0.15 * amp, 0, -0.12)
			fore[0].rotation = Vector3(0.2, 0, 0)
			if r.get("heart") != null:
				(r["heart"] as Node3D).scale = Vector3(0.07, 0.09, 0.04) * (1.0 + 0.22 * pow(maxf(0.0, sin(t * 4.0)), 4.0))
		"lupo":   # lupo mannaro: chino, artigli avanti
			spine.rotation.x = -0.6 - atk * 0.3 + hurt * 0.5
			head.rotation.x = 0.5 + sin(t * 2.0) * 0.08
			for i in 2:
				arms[i].rotation = Vector3(0.9 + sin(ph + i * PI) * 0.5 * amp + atk * 0.8, 0, (i * 2 - 1) * -0.2)
				fore[i].rotation = Vector3(0.5, 0, 0)
		"sasquatch":   # braccia lunghe che oscillano quasi a terra
			spine.rotation.x = -0.32 - atk * 0.35 + hurt * 0.4
			head.rotation.x = 0.3
			for i in 2:
				arms[i].rotation = Vector3(0.2 + sin(ph + i * PI) * 0.45 * maxf(amp, 0.3) + atk * 1.6, 0, (i * 2 - 1) * -0.18)
				fore[i].rotation = Vector3(0.15, 0, 0)
		"daino":   # rigido, scatti della testa
			spine.rotation.x = -0.08 - atk * 0.3
			head.rotation = Vector3(0.1 + (0.35 if fmod(t * 0.7 + ph, 2.0) < 0.12 else 0.0), sin(t * 3.0) * 0.1, 0)
			for i in 2:
				arms[i].rotation = Vector3(0.3 + sin(ph + i * PI) * 0.3 * amp + atk * 1.0, 0, (i * 2 - 1) * -0.12)
	if r.get("crawl", false):
		# strisciante: corpo orizzontale, si tira avanti con le braccia
		hips.position.y = 0.3
		hips.rotation = Vector3(0, sin(ph) * 0.15, 0)
		spine.rotation = Vector3(-1.45 + sin(ph * 2.0) * 0.05, 0, sin(ph) * 0.1)
		head.rotation = Vector3(1.15 - atk * 0.4, sin(t * 0.7) * 0.2, float(r["tilt"]) * 0.5)
		for i in 2:
			arms[i].rotation = Vector3(0.3 + sin(ph + i * PI) * 0.6 * maxf(amp, 0.3) - atk * 0.4, 0, (i * 2 - 1) * -0.25)
			fore[i].rotation = Vector3(0.4 + maxf(0.0, sin(ph + i * PI + 1.0)) * 0.6, 0, 0)
	var root: Node3D = r["root"]
	if dead_t > 0.0:
		var k := clampf(dead_t / 0.7, 0.0, 1.0)
		k = k * k
		root.rotation.x = k * (PI / 2.0) * float(r.get("fall_dir", 1.0))
		root.rotation.z = k * float(r.get("tilt", 0.0)) * 0.6   # cadute un po' di lato, tutte diverse
		root.position.y = 0.0
		for i in 2:
			arms[i].rotation = arms[i].rotation.lerp(Vector3(0.4, 0, (i * 2 - 1) * -0.9), k)
			legs[i].rotation = legs[i].rotation.lerp(Vector3(0.1 * (i * 2 - 1), 0, 0), k)
	var flash := hurt * 0.8
	for m in r["mats"]:
		(m as StandardMaterial3D).emission_enabled = flash > 0.01
		(m as StandardMaterial3D).emission = Color(0.6, 0.05, 0.03) * flash


static func set_layers(n: Node, layer: int) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = layer
	for c in n.get_children():
		set_layers(c, layer)


## Dettagli che si leggono anche nella nebbia: occhi che brillano, ferite, costole scoperte;
## Maze con le corna di bufalo («il guardiano ha le corna», storia.md SYS-SEAL-01), Mattew che cola melma.
static func _details(kind: String, rng: RandomNumberGenerator, head: Node3D, chest: Node3D, arms: Array, forearms: Array) -> void:
	if _mpfb_data(kind).get("joints", {}).has("boss_v2"):
		return   # il boss rifatto ha già tutto nel modello
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 8
	var human := kind in ["contadino", "corridore", "annegato", "gonfio", "strisciante", "bufalaro", "signora"]
	if human:   # pupille che brillano, verde malato (rosse per i boss)
		var ec := Color(1.0, 0.1, 0.05) if kind in ["bufalaro", "signora"] else Color(0.75, 1.0, 0.35)
		var em := Gen.glow(ec, 0.9)   # brace negli occhi, non fari
		for sx in [-1, 1]:
			_part(head, sm, em, Vector3(sx * 0.04, 0.035, -0.098), Vector3.ONE * 0.0075)
	match kind:
		"bufalaro":   # Maze: corna di bufalo a tre segmenti, anello al naso, finimenti di cuoio
			var horn := Gen.mat(Color(0.82, 0.76, 0.62), 0.35)
			var tip := Gen.mat(Color(0.12, 0.1, 0.08), 0.3)
			for sx in [-1, 1]:
				var h := _joint(head, Vector3(sx * 0.09, 0.08, -0.02))
				h.rotation = Vector3(0, 0, -sx * 1.25)
				_part(h, _capsule(0.035, 0.2), horn, Vector3(0, 0.08, 0))
				var h2 := _joint(h, Vector3(0, 0.17, 0))
				h2.rotation = Vector3(-0.3, 0, sx * 0.9)
				_part(h2, _capsule(0.026, 0.18), horn, Vector3(0, 0.08, 0))
				var h3 := _joint(h2, Vector3(0, 0.16, 0))
				h3.rotation = Vector3(-0.4, 0, sx * 0.7)
				_part(h3, cone, tip, Vector3(0, 0.06, 0), Vector3(0.022, 0.14, 0.022))
			var ring := TorusMesh.new()
			ring.inner_radius = 0.018
			ring.outer_radius = 0.026
			_part(head, ring, Gen.mat(Color(0.3, 0.3, 0.32), 0.3, 0.9), Vector3(0, -0.02, -0.115), Vector3.ONE, Vector3(PI / 2, 0, 0))
			var leather := Gen.mat(Color(0.22, 0.13, 0.07), 0.7)
			for sx in [-1, 1]:
				var strap := BoxMesh.new()
				strap.size = Vector3(0.05, 0.5, 0.02)
				_part(chest, strap, leather, Vector3(sx * 0.08, 0.0, -0.16), Vector3.ONE, Vector3(0, 0, sx * 0.45))
		"signora":   # Mattew: melma che cola da braccia e petto
			var slime := Gen.glow(Color(0.35, 0.6, 0.1), 0.6)
			slime.albedo_color = Color(0.25, 0.35, 0.08)
			for k in 7:
				var par: Node3D = forearms[k % forearms.size()] if k < 4 else chest
				_part(par, _capsule(0.012, rng.randf_range(0.15, 0.35)), slime, Vector3(rng.randf_range(-0.08, 0.08), -0.25, rng.randf_range(-0.12, 0.05)))


## Gambero pistola gigante, mutante e demoniaco, per il filmato sott'acqua (guarda verso +Z, cioè verso la camera).
## Costruito con la testa verso -Z e poi girato. Restituisce i giunti per animarlo (testa, antenne, zampe, addome, bocca).
static func build_shrimp() -> Dictionary:
	var g := Node3D.new()
	var shell := StandardMaterial3D.new()     # corazza rosso-arancio, lucida e bagnata
	shell.albedo_color = Color(0.72, 0.28, 0.14)
	shell.roughness = 0.22
	shell.metallic_specular = 0.8
	shell.rim_enabled = true
	shell.rim = 0.35
	shell.emission_enabled = true
	shell.emission = Color(0.08, 0.2, 0.04)
	var dark := StandardMaterial3D.new()      # giunture e bande scure tra le placche
	dark.albedo_color = Color(0.25, 0.07, 0.05)
	dark.roughness = 0.4
	var spike := Gen.mat(Color(0.12, 0.05, 0.04), 0.3)
	var bone := Gen.mat(Color(0.85, 0.8, 0.68), 0.4)
	var pus := Gen.glow(Color(0.5, 1.0, 0.3), 2.5)
	var red_eye := Gen.glow(Color(1.0, 0.0, 0.0), 3.2)
	red_eye.disable_fog = true                 # gli occhi si vedono nel buio prima del corpo
	var yel_eye := Gen.glow(Color(1.0, 0.75, 0.1), 1.8)
	yel_eye.disable_fog = true
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 6
	# carapace con cresta di spine e pustole
	_part(g, sm, shell, Vector3.ZERO, Vector3(0.36, 0.31, 0.62))
	for k in 7:
		var z := -0.45 + k * 0.15
		_part(g, cone, spike, Vector3(0, 0.3 - absf(z) * 0.12, z), Vector3(0.035, 0.16 + (k % 2) * 0.06, 0.035), Vector3(-0.25, 0, 0))
	for k in 12:
		_part(g, sm, pus, Vector3(randf_range(-0.3, 0.3), randf_range(0.05, 0.26), randf_range(-0.5, 0.5)), Vector3.ONE * randf_range(0.02, 0.055))
	for s in [-1, 1]:   # fianchi segnati da cicatrici scure
		_part(g, sm, dark, Vector3(s * 0.3, -0.02, 0.1), Vector3(0.05, 0.08, 0.4), Vector3(0, 0, s * 0.3))
	# addome a sei placche articolate, coda a ventaglio
	var abd := []
	var parent: Node3D = g
	var seg_z := 0.5
	for k in 6:
		var j := _joint(parent, Vector3(0, -0.02 - k * 0.012, seg_z if k == 0 else 0.27 - k * 0.012))
		var r := 0.3 - k * 0.03
		_part(j, sm, shell, Vector3(0, 0, 0.1), Vector3(r, r * 0.82, 0.17))
		_part(j, sm, dark, Vector3(0, -0.005, 0.0), Vector3(r * 1.02, r * 0.84, 0.03))   # banda tra le placche
		_part(j, cone, spike, Vector3(0, r * 0.82, 0.08), Vector3(0.025, 0.1, 0.025), Vector3(-0.4, 0, 0))
		for s in [-1, 1]:   # pleopodi sotto l'addome
			_part(j, sm, shell, Vector3(s * r * 0.5, -r * 0.8, 0.1), Vector3(0.03, 0.09, 0.05), Vector3(0.4, 0, s * 0.3))
		abd.append(j)
		parent = j
	var tail := _joint(parent, Vector3(0, -0.02, 0.24))
	_part(tail, sm, shell, Vector3(0, 0, 0.18), Vector3(0.07, 0.025, 0.22))   # telson
	for k in [-2, -1, 1, 2]:
		_part(tail, sm, shell, Vector3(k * 0.07, 0, 0.16), Vector3(0.07, 0.02, 0.2), Vector3(0, k * 0.28, 0))
	abd.append(tail)
	# testa: rostro a pugnale, occhi su peduncoli, occhi mutanti in più, bocca con mandibole
	var head := _joint(g, Vector3(0, 0.03, -0.55))
	_part(head, sm, shell, Vector3(0, 0, -0.1), Vector3(0.26, 0.21, 0.3))
	_part(head, cone, spike, Vector3(0, 0.08, -0.5), Vector3(0.05, 0.42, 0.05), Vector3(-PI / 2 + 0.12, 0, 0))
	var eyes := []
	for s in [-1, 1]:
		var stalk := _joint(head, Vector3(s * 0.12, 0.13, -0.24))
		_part(stalk, _capsule(0.025, 0.16), shell, Vector3(0, 0.06, 0), Vector3.ONE, Vector3(0, 0, -s * 0.5))
		eyes.append(_part(stalk, sm, red_eye, Vector3(s * 0.05, 0.13, -0.02), Vector3.ONE * 0.06))
		_part(stalk, sm, Gen.mat(Color(0.02, 0.02, 0.02), 0.05), Vector3(s * 0.06, 0.135, -0.07), Vector3.ONE * 0.025)   # pupilla
	for k in 3:   # tre occhi mutanti sulla fronte, gialli
		eyes.append(_part(head, sm, yel_eye, Vector3((k - 1) * 0.07, 0.17 - absf(k - 1) * 0.02, -0.3), Vector3.ONE * 0.028))
	var mouth := []
	for s in [-1, 1]:   # mandibole e denti d'osso
		var mj := _joint(head, Vector3(s * 0.07, -0.12, -0.3))
		_part(mj, cone, bone, Vector3(0, -0.04, -0.03), Vector3(0.025, 0.1, 0.025), Vector3(PI, 0, s * 0.3))
		_part(mj, cone, bone, Vector3(s * 0.03, -0.03, 0.0), Vector3(0.018, 0.07, 0.018), Vector3(PI, 0, s * 0.5))
		mouth.append(mj)
	# antenne lunghe a sei segmenti (frustano) e antennule corte
	var ant := []
	for s in [-1, 1]:
		var chain := []
		var p: Node3D = _joint(head, Vector3(s * 0.1, 0.12, -0.32))
		p.rotation = Vector3(-0.6, 0, -s * 0.5)
		for k in 6:
			var seg := _joint(p, Vector3(0, 0, 0) if k == 0 else Vector3(0, 0.3, 0))
			_part(seg, _capsule(0.012 - k * 0.0015, 0.32), shell, Vector3(0, 0.15, 0))
			chain.append(seg)
			p = seg
		ant.append(chain)
		_part(head, _capsule(0.01, 0.4), shell, Vector3(s * 0.05, 0.05, -0.45), Vector3.ONE, Vector3(-1.2, 0, -s * 0.3))
	# cinque paia di zampe articolate
	var legs := []
	for k in 5:
		for s in [-1, 1]:
			var hip := _joint(g, Vector3(s * 0.22, -0.2, -0.3 + k * 0.14))
			hip.rotation = Vector3(0, 0, s * 0.9)
			_part(hip, _capsule(0.018, 0.3), shell, Vector3(0, -0.15, 0))
			var knee := _joint(hip, Vector3(0, -0.3, 0))
			knee.rotation = Vector3(0, 0, -s * 1.4)
			_part(knee, _capsule(0.013, 0.3), dark, Vector3(0, -0.15, 0))
			legs.append(hip)
	# chela gigante (quella che diventerà di Aniele) e chela piccola
	var big: Dictionary = Viewmodel.build_claw(false)
	big["g"].scale = Vector3.ONE * 2.6
	big["g"].position = Vector3(0.7, -0.4, -0.25)   # di lato e in basso: non copre la faccia
	big["g"].rotation = Vector3(0.15, -0.5, 0.25)
	g.add_child(big["g"])
	var small: Dictionary = Viewmodel.build_claw(false)
	small["g"].scale = Vector3.ONE * 1.4
	small["g"].position = Vector3(-0.42, -0.25, -0.5)
	g.add_child(small["g"])
	g.rotation.y = PI
	return {"g": g, "head": head, "big": big, "small": small, "eyes": eyes, "ant": ant, "legs": legs, "abd": abd, "mouth": mouth}


## Il gambero è pazzo: scatti di testa, antenne che frustano, zampe che remano, addome che pompa, bocca che mastica.
## fury 0..1: quanto è agitato. talk: true mentre parla (la bocca va più veloce).
static func animate_shrimp(sh: Dictionary, t: float, fury: float, talk: bool) -> void:
	var head: Node3D = sh["head"]
	var jerk := 0.0
	if fmod(t * (1.3 + fury * 2.0), 1.0) < 0.12:
		jerk = sin(t * 47.0) * (0.15 + fury * 0.25)   # scatto nervoso
	head.rotation = Vector3(sin(t * 2.3) * 0.08 + jerk * 0.5, sin(t * 1.7) * 0.15 + jerk, sin(t * 3.1) * 0.06 * (1.0 + fury))
	for i in sh["ant"].size():
		var chain: Array = sh["ant"][i]
		for k in chain.size():
			var seg: Node3D = chain[k]
			seg.rotation.x = (-0.6 if k == 0 else 0.0) + sin(t * (3.0 + fury * 5.0) + k * 0.7 + i * 2.0) * (0.12 + fury * 0.25)
			seg.rotation.z = (0.5 * (1 if i == 0 else -1) if k == 0 else 0.0) + cos(t * 2.1 + k * 0.5 + i) * 0.1
	for k in sh["legs"].size():
		var hip: Node3D = sh["legs"][k]
		hip.rotation.x = sin(t * (5.0 + fury * 6.0) + k * 0.9) * 0.35
	for k in sh["abd"].size():
		(sh["abd"][k] as Node3D).rotation.x = sin(t * 2.0 - k * 0.5) * (0.06 + fury * 0.08)
	for k in sh["mouth"].size():
		(sh["mouth"][k] as Node3D).rotation.z = sin(t * (18.0 if talk else 6.0) + k * PI) * (0.35 if talk else 0.12)
	for k in sh["eyes"].size():   # gli occhi pulsano, quelli mutanti sfarfallano
		(sh["eyes"][k] as Node3D).scale = Vector3.ONE * ((0.06 if k < 2 else 0.028) * (1.0 + 0.15 * sin(t * 9.0 + k)))


# ------------------------------------------------------------------ corpi realistici da MPFB (godot/tools/blender/mostri.py)
static var _mpfb := {}   # tipo -> {"parts": {nome: Mesh}, "joints": {nome: Vector3}}
static var _mpfb_mat: StandardMaterial3D = null


## Materiale con le texture cotte in Blender per un tipo (colore + normali), o null.
static func _mpfb_baked(src: String) -> StandardMaterial3D:
	var a := "res://assets/mostri/%s_albedo.png" % src
	var n := "res://assets/mostri/%s_normal.png" % src
	if not ResourceLoader.exists(a) or not ResourceLoader.exists(n):
		return null
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(a)
	m.normal_enabled = true
	m.normal_texture = load(n)
	m.roughness = 0.78
	m.rim_enabled = true
	m.rim = 0.12
	return m


static func _mpfb_data(kind: String) -> Dictionary:
	if _mpfb.has(kind):
		return _mpfb[kind]
	var src: String = {"strisciante": "contadino"}.get(kind, kind)
	var glb := "res://assets/mostri/%s.glb" % src
	var js := "res://assets/mostri/%s.json" % src
	var d := {}
	if ResourceLoader.exists(glb) and FileAccess.file_exists(js):
		var j = JSON.parse_string(FileAccess.get_file_as_string(js))
		var inst := (load(glb) as PackedScene).instantiate()
		var parts := {}
		for n in inst.find_children("*", "MeshInstance3D", true, false):
			var nm := String(n.name)
			if nm.ends_with("_l") or nm.ends_with("_r") or nm in ["hips", "spine", "neck", "head"]:
				parts[nm] = (n as MeshInstance3D).mesh
			else:
				# l'importatore può dare il nome al nodo genitore
				parts[String(n.get_parent().name)] = (n as MeshInstance3D).mesh
		inst.free()
		var joints := {}
		for k in j:
			joints[k] = Vector3(j[k][0], j[k][1], j[k][2])
		d = {"parts": parts, "joints": joints, "mat": _mpfb_baked(src)}
	_mpfb[kind] = d
	return d


## Sostituisce le capsule del corpo con i pezzi MPFB, spostando le giunture dove sono nel corpo vero.
## Gli accessori aggiunti dopo (forcone, campana, tonaca, melma...) restano.
static func _use_mpfb_body(kind: String, root: Node3D, hips: Node3D, spine: Node3D, chest: Node3D, neck: Node3D, head: Node3D, arms: Array, forearms: Array, legs: Array, shins: Array) -> void:
	var d := _mpfb_data(kind)
	if d.is_empty():
		return
	for n in root.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).visible = false   # le capsule del corpo
	# altezza umana normale (testa a ~1,62 m): la grandezza dei boss la decide già TYPES.scale
	var k := 1.62 / maxf(0.5, (d["joints"]["head"] as Vector3).y)
	var J := {}
	for nm in d["joints"]:
		J[nm] = (d["joints"][nm] as Vector3) * k
	hips.position = J["hips"]
	spine.position = J["spine"] - J["hips"]
	var chest_w: Vector3 = Vector3(0, (J["arm_l"] as Vector3).y, (J["arm_l"] as Vector3).z)
	chest.position = chest_w - J["spine"]
	neck.position = J["neck"] - chest_w
	head.position = J["head"] - J["neck"]
	for i in 2:
		var sd := "lr"[i]
		arms[i].position = J["arm_" + sd] - chest_w
		forearms[i].position = J["fore_" + sd] - J["arm_" + sd]
		legs[i].position = J["leg_" + sd] - J["hips"]
		shins[i].position = J["shin_" + sd] - J["leg_" + sd]
	if _mpfb_mat == null:
		_mpfb_mat = StandardMaterial3D.new()
		_mpfb_mat.vertex_color_use_as_albedo = true
		_mpfb_mat.vertex_color_is_srgb = false   # colori glTF lineari
		_mpfb_mat.roughness = 0.82
		_mpfb_mat.normal_enabled = true
		_mpfb_mat.normal_texture = Gen.noise_tex(0.2, 128, true, null, 3, 61, 2.0)
		_mpfb_mat.normal_scale = 0.4
	var where := {"hips": hips, "spine": spine, "neck": neck, "head": head, "arm_l": arms[0], "arm_r": arms[1],
		"fore_l": forearms[0], "fore_r": forearms[1], "leg_l": legs[0], "leg_r": legs[1], "shin_l": shins[0], "shin_r": shins[1]}
	for nm in d["parts"]:
		if not where.has(nm):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = d["parts"][nm]
		mi.material_override = d["mat"] if d.get("mat") != null else _mpfb_mat
		mi.scale = Vector3.ONE * k
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if TYPES[kind].has("name") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(where[nm] as Node3D).add_child(mi)
