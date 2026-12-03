extends RefCounted
## Cielo coperto, nebbia, sole debole: l'atmosfera alla Silent Hill.

static func make_environment(quality: int) -> Environment:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.36, 0.38, 0.4)
	sky_mat.sky_horizon_color = Color(0.62, 0.62, 0.6)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color(0.12, 0.12, 0.11)
	sky_mat.ground_horizon_color = Color(0.55, 0.55, 0.53)
	sky_mat.sun_angle_max = 40.0
	sky_mat.sun_curve = 0.3
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.56, 0.58, 0.56)
	env.fog_density = 0.028
	env.fog_aerial_perspective = 0.3
	env.fog_sky_affect = 0.85
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.82
	env.adjustment_contrast = 1.06
	apply_quality(env, quality)
	return env


static func apply_quality(env: Environment, q: int) -> void:
	# bagliore sugli accenti (chela, bolle, fuoco, lago): più forte salendo di qualità
	env.glow_intensity = [0.45, 0.55, 0.85][q]
	env.glow_bloom = [0.0, 0.04, 0.09][q]
	env.ssao_enabled = q >= 1 and not env.get_meta("senza_ssao", false)   # a Bella Farnia faceva righe all'orizzonte
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	# nebbia volumetrica e SSR non esistono nel renderer Compatibility: non si accendono (docs Godot 4.7, «Overview of renderers»)


static func make_sun() -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.86, 0.86, 0.9)
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	sun.shadow_blur = 2.5
	sun.directional_shadow_max_distance = 55.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.light_cull_mask = 1
	sun.rotation_degrees = Vector3(-38, -120, 0)
	return sun
