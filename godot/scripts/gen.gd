extends RefCounted
## Generatori procedurali: texture, mesh e materiali usati da mondo, mani e creature.

static func noise_tex(freq: float, size: int = 256, normal: bool = false, ramp: Gradient = null, octaves: int = 4, seed_: int = 1, bump: float = 6.0) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = octaves
	n.seed = seed_
	var t := NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.noise = n
	t.generate_mipmaps = true
	if normal:
		t.as_normal_map = true
		t.bump_strength = bump
	if ramp != null:
		t.color_ramp = ramp
	return t


static func ramp(cols: Array, offs: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offs)
	g.colors = PackedColorArray(cols)
	return g


static func mat(col: Color, rough: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func unshaded(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	return m


static func glow(col: Color, energy: float = 3.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m


static func shader_mat(code: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = code
	var m := ShaderMaterial.new()
	m.shader = s
	return m


## Texture delle foglie di eucalipto (sfondo trasparente) per le chiome a schede incrociate.
static func leaf_texture(cols: Array, count: int = 70, seed_: int = 7) -> ImageTexture:
	var S := 128
	var img := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
	var c0: Color = cols[0]
	img.fill(Color(c0.r, c0.g, c0.b, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in count:
		var x0 := rng.randf_range(8.0, 120.0)
		var y0 := rng.randf_range(4.0, 108.0)
		var a := PI / 2.0 + rng.randf_range(-0.6, 0.6)
		var L := rng.randf_range(12.0, 22.0)
		var W := rng.randf_range(2.0, 3.6)
		var c: Color = cols[i % cols.size()]
		var dx := cos(a)
		var dy := sin(a)
		var minx := int(clampf(minf(x0, x0 + dx * L) - W - 1.0, 0.0, S - 1))
		var maxx := int(clampf(maxf(x0, x0 + dx * L) + W + 1.0, 0.0, S - 1))
		var miny := int(clampf(minf(y0, y0 + dy * L) - W - 1.0, 0.0, S - 1))
		var maxy := int(clampf(maxf(y0, y0 + dy * L) + W + 1.0, 0.0, S - 1))
		for py in range(miny, maxy + 1):
			for px in range(minx, maxx + 1):
				var rx := px - x0
				var ry := py - y0
				var along := rx * dx + ry * dy
				if along < 0.0 or along > L:
					continue
				var across := absf(-rx * dy + ry * dx)
				var t := along / L
				var wdt := W * sin(t * PI) * (1.0 - t * 0.3)
				if across <= wdt:
					var sh := 0.85 + 0.25 * (1.0 - across / maxf(wdt, 0.01))
					img.set_pixel(px, py, Color(c.r * sh, c.g * sh, c.b * sh, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Gradiente radiale morbido (per foschia, lampi, cenere).
static func soft_dot() -> GradientTexture2D:
	var g := GradientTexture2D.new()
	g.gradient = ramp([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)], [0.0, 0.35, 1.0])
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 64
	g.height = 64
	return g


## n schede verticali incrociate, centrate sull'asse Y (erba, chiome).
static func crossed_quads(w: float, h: float, n: int, y0: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var ang := PI * i / n
		var d := Vector3(cos(ang), 0, sin(ang)) * (w * 0.5)
		var p := [-d + Vector3(0, y0, 0), d + Vector3(0, y0, 0), d + Vector3(0, y0 + h, 0), -d + Vector3(0, y0 + h, 0)]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[k])
			st.add_vertex(p[k])
	return st.commit()


## Tubo organico lungo un percorso: guscio della chela, dita, segmenti.
## path(t)->Vector3, rad(t)->float. opts: amp, freq, bumps, bump_h, bump_r, top, under, tip, tip_from, tip_len, length, seed
static func tube(path: Callable, rad: Callable, nl: int, nr: int, sx: float, sy: float, opts: Dictionary) -> ArrayMesh:
	var arrays := _tube_arrays(path, rad, nl, nr, sx, sy, opts, false)
	# controllo dell'orientamento: le normali devono puntare verso l'esterno
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var mid := (nl / 2) * (nr + 1) + nr / 4
	var c: Vector3 = path.call(float(nl / 2) / nl)
	if norms[mid].dot(verts[mid] - c) < 0.0:
		arrays = _tube_arrays(path, rad, nl, nr, sx, sy, opts, true)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


static func _tube_arrays(path: Callable, rad: Callable, nl: int, nr: int, sx: float, sy: float, opts: Dictionary, flip: bool) -> Array:
	var noise := FastNoiseLite.new()
	noise.frequency = opts.get("freq", 40.0)
	noise.seed = opts.get("seed", 3)
	var amp: float = opts.get("amp", 0.003)
	var rng := RandomNumberGenerator.new()
	rng.seed = opts.get("seed", 3)
	var length: float = opts.get("length", 1.0)
	var bumps := []
	for i in int(opts.get("bumps", 0)):
		bumps.append([rng.randf_range(0.06, 0.94), rng.randf_range(0.0, TAU), float(opts.get("bump_h", 0.006)) * rng.randf_range(0.5, 1.5), float(opts.get("bump_r", 0.012)) * rng.randf_range(0.6, 1.4)])
	var top: Color = opts.get("top", Color(0.55, 0.12, 0.05))
	var under: Color = opts.get("under", Color(0.82, 0.45, 0.22))
	var tip: Color = opts.get("tip", Color(0.12, 0.04, 0.02))
	var tip_from: float = opts.get("tip_from", 99.0)
	var tip_len: float = opts.get("tip_len", 0.1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in nl + 1:
		var t := float(i) / nl
		var c: Vector3 = path.call(t)
		var c2: Vector3 = path.call(minf(1.0, t + 0.01))
		var c1: Vector3 = path.call(maxf(0.0, t - 0.01))
		var tg := (c2 - c1).normalized()
		var side := tg.cross(Vector3.UP).normalized()
		var up := side.cross(tg).normalized()
		var r: float = rad.call(t)
		for j in nr + 1:
			var a := TAU * j / nr
			var p := c + (side * cos(a) * sx + up * sin(a) * sy) * r
			var radial := (side * cos(a) / sx + up * sin(a) / sy).normalized()
			var d := noise.get_noise_3dv(p * 1.0) * amp
			for b in bumps:
				var dt: float = (t - b[0]) * length
				var da: float = wrapf(a - b[1], -PI, PI) * r
				d += b[2] * exp(-(dt * dt + da * da) / (b[3] * b[3]))
			p += radial * d
			var col := under.lerp(top, smoothstep(-0.55, 0.65, radial.y))
			var v := 0.85 + noise.get_noise_3dv(p * 3.0) * 0.18
			col = Color(col.r * v, col.g * v, col.b * v, 1.0)
			col = col.lerp(tip, smoothstep(tip_from, tip_from + tip_len, t * length) * 0.92)
			st.set_color(col)
			st.set_uv(Vector2(float(j) / nr * 2.0, t * 2.0))
			st.add_vertex(p)
	for i in nl:
		for j in nr:
			var a0 := i * (nr + 1) + j
			var a1 := a0 + 1
			var b0 := a0 + nr + 1
			var b1 := b0 + 1
			if flip:
				for k in [a0, b0, a1, a1, b0, b1]:
					st.add_index(k)
			else:
				for k in [a0, a1, b0, a1, b1, b0]:
					st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	return st.commit_to_arrays()


## Arco piegato nel piano YZ, lungo -Z: verso l'alto se A>0, verso il basso se A<0.
static func bent(L: float, A: float, t: float) -> Vector3:
	if absf(A) < 0.0001:
		return Vector3(0, 0, -L * t)
	var R := L / A
	var th := t * A
	return Vector3(0, R * (1.0 - cos(th)), -R * sin(th))


static func profile(vals: Array, t: float) -> float:
	var f := clampf(t, 0.0, 1.0) * (vals.size() - 1)
	var i := int(floor(f))
	if i >= vals.size() - 1:
		return vals[vals.size() - 1]
	return lerpf(vals[i], vals[i + 1], f - i)
