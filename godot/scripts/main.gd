extends Node3D
## Papyrus: survival horror nell'Agro Pontino.
## Zone reali (OpenStreetMap): Bella Farnia → Colle Piuccio → Sabaudia, Piazza del Comune.

const World = preload("res://scripts/world.gd")
const Atmo = preload("res://scripts/atmosphere.gd")
const Viewmodel = preload("res://scripts/viewmodel.gd")
const Creatures = preload("res://scripts/creatures.gd")
const Sfx = preload("res://scripts/sfx.gd")
const UI = preload("res://scripts/ui.gd")
const Gen = preload("res://scripts/gen.gd")
const Bot = preload("res://scripts/bot.gd")
const Splash = preload("res://scripts/splash.gd")
const Cine = preload("res://scripts/cinematic.gd")
const Suite = preload("res://scripts/suite.gd")
const Store = preload("res://scripts/superstore.gd")
const Esplora = preload("res://scripts/esplora.gd")

const SAVE_PATH := "user://papyrus_salvataggio.json"
const TEST_SAVE_PATH := "user://prova_salvataggio.json"   # le prove (--auto) usano questo, mai quello vero
const SETTINGS_PATH := "user://papyrus_impostazioni.json"
const EYE := 1.62
const ZOMBIES := {"bella_farnia": 12, "conad": 5, "colle_piuccio": 14, "conad_notte": 9, "circeo": 18, "sabaudia": 16}
const ITEM_KINDS := ["cella", "finocchietto", "bottiglia", "kit", "benzina", "cella", "cartucce", "finocchietto", "cella", "kit", "bottiglia", "cartucce", "benzina", "cella"]
const L_WORLD := 1
const L_ZOMBIE := 2
const L_PLAYER := 4
const Q_NAMES := ["Bassa", "Media", "Alta"]

var world: Node3D
var env: Environment
var sun: DirectionalLight3D
var player: CharacterBody3D
var cam: Camera3D
var flashlight: SpotLight3D
var claw_light: OmniLight3D
var proj_lights := []
var hands_vp: SubViewport
var vm: Node3D
var ui: CanvasLayer
var sfx: Node
var ash: CPUParticles3D
var under: Node3D
var ucam: Camera3D
var shrimp := {}
var under_lights := []      # luci del lago (si abbassano quando arrivano gli occhi)
var under_weeds := []       # alghe che ondeggiano nel filmato
var mouth_bub: CPUParticles3D
var cut_said := []          # battute del filmato già mostrate

var phase := "boot"
var resume_to := "play"
var zone := "bella_farnia"
var yaw := 0.0
var pitch := 0.0
var hp := 100.0
var energy := 15
var kills := 0
var play_time := 0.0
var zombies := []
var pickups := []
var projs := []
var taken := []
var finale := 0
var finale_t := 3.0         # dopo Lino: secondi prima dell'epilogo
var loading := false         # un solo caricamento alla volta
var fire_t := 9.0
var punch_t := 9.0
var fire_cd := 0.0
var inspect_t := 9.0
var bob_t := 0.0
var move_amt := 0.0
var sprint := 0.0
var sway := Vector2.ZERO
var mouse_vx := 0.0
var hurt_f := 0.0
var flash_f := 0.0
var shake := 0.0
var keys_held := []        # chiavi trovate (id)
var done := []             # porte aperte, mobili perquisiti (id), salvati
var looking := {}          # oggetto interattivo inquadrato
var lock_toast_t := 0.0
const L_INTERACT := 8
var pick_glow := 0.0
var kick := false
var has_claw := false
var claw_in := 0.0
var right_on := true
var anim := 0.0
var autosave_t := 60.0
var step_sign := 1.0
var in_casa := false        # dentro una stanza: passi sul pavimento, riverbero, niente grilli
var cut_t := 0.0
var cut_stage := 0
var head_vel := Vector3.ZERO
var bubble: MeshInstance3D
var quality := 1
var save_cache := {}
var mouse_l := false
var shot_path := ""
var bot: Node = null
var testing := false
var save_path := SAVE_PATH
var splash_node: Node = null        # avviato con --auto: niente salvataggi
var obj_target := Vector3.ZERO
var bottles := 0           # molotov: bottiglie vuote, benzina, molotov pronte
var fuel := 0
var molotovs := 0
var throw_cd := 0.0
var flying := []           # molotov in volo: {node, vel}
var fires := []            # pozze di fuoco: {node, pos, t}
var fire_mesh: QuadMesh = null
var fire_hurt_t := 0.0
var slime_pools := []      # pozze di Mattew: {node, pos, t}
var flies_t := 0.0         # mosche di Mattew: torcia spenta finché > 0
var torch_was_on := true
var claw_mode := 1          # 1 bolle, 2 doppietta, 3 lanciafiamme (storia.md SYS-CLAW-03)
var claw_unlocked := [1]
var shells := 0             # cartucce d'argento della doppietta
var bullets := 0            # proiettili del cecchino
var bolt_t := 9.0           # secondi dall'ultimo colpo del cecchino (ciclo dell'otturatore)
var scope_on := false       # destro tenuto premuto col cecchino
var scope_a := 0.0          # 0..1 quanto è dentro il mirino
var in_barrel := 2          # colpi in canna prima della ricarica
var reload_t := 0.0
var switch_t := 0.0         # la chela si riforma: niente colpi
var flame_left := 0.0       # secondi di getto rimasti dalla tanica in uso
var flame_tick := 0.0
var flame_fx: CPUParticles3D = null
var flame_core: CPUParticles3D = null   # nucleo caldo del getto
var flame_smoke: CPUParticles3D = null  # fumo del getto
var flame_light: OmniLight3D = null
const CLAW_NAMES := ["", "BOLLE DI CAVITAZIONE", "DOPPIETTA AMMAZZA-LUPI-MANNARI", "LANCIAFIAMME", "CECCHINO"]
var beach_on := false       # prologo 1.2: falso risveglio sulla spiaggia (storia.md NAR-02)
var beach := {}
var beach_t := -1.0         # >= 0: frattura in corso dopo il relitto
var beach_fog := 0.0
const BEACH_O := Vector3(4000, 0, 0)   # la spiaggia è lontana dal mondo OSM
var magic_on := false       # magia delle carte (storia.md SYS-MAGIC-01)
var focus := 100.0          # concentrazione
var trick := 0
var has_ace := false        # Asso di Picche: sblocca "Il mazzo che vola"
var marks := []             # carte sopra i nemici segnati: {z, node}
const TRICKS := [["La carta scelta", 20.0], ["Spinta", 35.0], ["Presa", 55.0], ["Il mazzo che vola", 80.0]]
var cards_out := false     # carte in mano (Z): il clic fa i trucchi invece di sparare
var cast_t := 9.0
var bottle_t := 9.0        # colpo con la bottiglia rotta (V)
var supercharge := 0.0           # supercarica della chela (0-100)
var super_t := -1.0        # >= 0: siringa e bomba in corso
var super_boom := false
const SUPER_KILL := 12.0
const SUPER_SHELL := 34.0
var store: Node            # interludi al Conad: Ricordi e sfide a tempo
var esplora: Node          # luoghi da scoprire e missione notturna del Bosco del Circeo
var scream_t := 9.0        # secondi dall'urlo (animazione delle braccia)
var urlo_cd := 0.0         # urlo del diavolo (U)
var amb_t := 6.0           # suoni sinistri del bosco
var forest_t := 5.0        # prima registrazione del bosco dopo 5 s
var forest_first := false
var jump_req := false      # Spazio premuto: salta al prossimo passo fisico se a terra
var was_air := false
var obj_way := Vector3.ZERO      # prossimo punto sulle strade verso l'obiettivo
var obj_dist := 0.0
var obj_route_t := 0.0
var obj_route_to := Vector3.INF
var scare := 0             # eventi del prologo già scattati
var scare_t := 0.0
var intro_d0 := 1.0
var burst_meshes := {}
var ghost := {}            # figura nella nebbia (solo scena, niente collisioni)


# ================================================================== avvio

func _ready() -> void:
	randomize()
	Engine.max_fps = 60   # niente frame inutili: su Intel Iris scalda e blocca il WindowServer
	_load_settings()
	sfx = Sfx.new()
	add_child(sfx)
	var we := WorldEnvironment.new()
	env = Atmo.make_environment(quality)
	we.environment = env
	add_child(we)
	sun = Atmo.make_sun()
	add_child(sun)
	_build_player()
	_build_hands()
	var post_layer := CanvasLayer.new()
	post_layer.layer = 2
	add_child(post_layer)
	ui = UI.new()
	add_child(ui)
	ui.build(post_layer)
	store = Store.new()
	add_child(store)
	esplora = Esplora.new()
	add_child(esplora)
	_build_under()
	save_cache = _read_save()
	load_zone("bella_farnia", null)
	apply_quality()
	get_viewport().size_changed.connect(apply_quality)   # schermo intero o finestra ridimensionata
	ui.map_ctrl.draw.connect(_draw_map)
	sfx.play_mauro()
	_handle_args()


func _handle_args() -> void:
	var auto := ""
	var wait := -1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wait="):   # secondi prima della foto con --shot
			wait = float(a.substr(7))
		if a.begins_with("--auto="):
			auto = a.substr(7)
		elif a.begins_with("--shot="):
			shot_path = a.substr(7)
		elif a.begins_with("--zone="):
			zone = a.substr(7)
		elif a == "--ontop":   # prove con foto mentre il Mac è in uso: finestrella in un angolo, non ruba la tastiera
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
			DisplayServer.window_set_position(Vector2i(20, 60))
		elif a.begins_with("--q="):
			quality = int(a.substr(4))
			apply_quality()
	testing = auto != ""
	if testing:
		# prove automatiche: salvataggio separato, partono sempre da zero
		save_path = TEST_SAVE_PATH
		_delete_save()
	match auto:
		"inside", "map", "boss":
			start_zone(zone, false)
			if auto == "inside" and world.inter["rooms"].size() > 0:
				var room: Array = world.inter["rooms"][0]
				var c := (room[0] + room[1]) * 0.5 as Vector2
				c += ((room[3] as Vector2) - (room[0] as Vector2)).normalized() * 1.5
				player.global_position = Vector3(c.x, 0.05, c.y)
				_set_yaw_from_ang(atan2(room[1].y - room[0].y, room[1].x - room[0].x))
			elif auto == "boss":
				_test_boss()
			elif auto == "map":
				pause()
		"dead":
			start_zone(zone, false)
			_hurt(999.0)
		"zombie":
			start_zone(zone, false)
			var b := Basis(Vector3.UP, yaw)
			var fwd := -b.z
			var kinds := ["contadino", "annegato", "corridore"]
			for i in 3:
				var side := b.x * (i - 1) * 1.6
				var z := _make_zombie(kinds[i], player.global_position + fwd * (4.0 + i * 0.7) + side, 900 + i)
				z["body"].rotation.y = yaw
		"intro":
			new_game()
		"cut":
			new_game()
			start_cut()
		"play":
			start_zone(zone, false)
		"monkey":
			bot = Bot.new()
			bot.name = "Bot"
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--time="):
					bot.time_limit = float(a.substr(7))
				elif a.begins_with("--dir="):
					bot.shot_dir = a.substr(6)
			add_child(bot)
			if "--boss" in OS.get_cmdline_user_args():
				start_zone(zone, false)
				_test_boss()
			elif zone != "bella_farnia":
				start_zone(zone, false)
			else:
				main_menu()
		"suite":
			var su: Node = Suite.new()
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--test="):
					su.test = a.substr(7)
				elif a.begins_with("--dir="):
					su.shot_dir = a.substr(6)
			add_child(su)
		"splash", "":
			_splash()
		_:
			main_menu()
	if shot_path != "" and bot == null:
		await get_tree().create_timer(wait if wait > 0.0 else (4.0 if auto != "cut" else 9.5)).timeout
		get_viewport().get_texture().get_image().save_png(shot_path)
		print("foto salvata, fps ", Engine.get_frames_per_second())
		get_tree().quit()


## Prova: mette il giocatore a 9 m dal boss della zona (a Sabaudia fa comparire il Campanaro).
func _test_boss() -> void:
	if zone == "sabaudia":
		finale = 2
		_make_zombie("campanaro", _tower_front(), 400)
	for z in zombies:
		if z["boss"]:
			var bp: Vector3 = z["body"].global_position
			player.global_position = bp + Vector3(15 if "--far" in OS.get_cmdline_user_args() else 9, 0.05, 0)
			_set_yaw_from_ang(PI)
			z["state"] = "chase"
			if "--pose" in OS.get_cmdline_user_args():
				# ritratto: boss fermo a 5 m, visuale dritta su di lui
				var away := Vector3(1, 0, 0.35).normalized()
				player.global_position = bp + away * (5.0 * float(z["scale"]) / 2.0)
				_set_yaw_from_ang(atan2(-away.z, -away.x))
				pitch = 0.22
				z["body"].look_at(player.global_position, Vector3.UP)
				phase = "pose"
				ui.hud.visible = false
				ui.area_t = 0.0
				(hands_vp.get_parent() as CanvasItem).visible = false
	energy = 60


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.collision_layer = L_PLAYER
	player.collision_mask = L_WORLD | L_ZOMBIE | 16   # 16: colonne dei portici
	player.floor_snap_length = 0.3
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	player.add_child(cs)
	add_child(player)
	# l'ombra del corpo di Aniele (solo ombra: in prima persona il corpo non si vede)
	var shadow_m := StandardMaterial3D.new()
	for part in [[Vector3(0, 0.95, 0.05), Vector3(0.34, 0.75, 0.22)], [Vector3(0, 1.62, 0.05), Vector3(0.12, 0.14, 0.13)], [Vector3(-0.1, 0.45, 0.05), Vector3(0.11, 0.45, 0.11)], [Vector3(0.1, 0.45, 0.05), Vector3(0.11, 0.45, 0.11)]]:
		var sh := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radial_segments = 10
		sm.rings = 5
		sh.mesh = sm
		sh.material_override = shadow_m
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		sh.position = part[0]
		sh.scale = part[1]
		player.add_child(sh)
	cam = Camera3D.new()
	cam.position.y = EYE
	cam.fov = 72.0
	cam.near = 0.05
	cam.far = 160.0
	cam.cull_mask = 1
	cam.rotation_order = EULER_ORDER_YXZ
	player.add_child(cam)
	flashlight = SpotLight3D.new()
	flashlight.light_color = Color(1.0, 0.94, 0.82)
	flashlight.light_energy = 2.4
	flashlight.spot_range = 30.0
	flashlight.spot_angle = 27.0
	flashlight.spot_attenuation = 0.9
	flashlight.light_cull_mask = 1
	flashlight.position = Vector3(0.18, -0.15, 0)
	cam.add_child(flashlight)
	claw_light = OmniLight3D.new()
	claw_light.light_color = Color(0.45, 0.95, 1.0)
	claw_light.omni_range = 3.5
	claw_light.light_energy = 0.0
	claw_light.position = Vector3(0.3, -0.25, -0.5)
	claw_light.light_cull_mask = 1
	cam.add_child(claw_light)
	for i in 3:
		var l := OmniLight3D.new()
		l.light_color = Color(0.45, 0.95, 1.0)
		l.omni_range = 4.0
		l.light_energy = 0.0
		l.light_cull_mask = 1
		add_child(l)
		proj_lights.append(l)
	ash = CPUParticles3D.new()
	ash.amount = 260
	ash.lifetime = 9.0
	ash.local_coords = false
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(18, 6, 18)
	ash.gravity = Vector3(0.15, -0.12, 0.05)
	ash.initial_velocity_min = 0.0
	ash.initial_velocity_max = 0.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.03, 0.03)
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	am.albedo_color = Color(0.75, 0.75, 0.72, 0.8)
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.material = am
	ash.mesh = qm
	ash.position.y = 3.0
	player.add_child(ash)


func _build_hands() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var cont := SubViewportContainer.new()
	cont.set_anchors_preset(Control.PRESET_FULL_RECT)
	cont.stretch = true
	cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(cont)
	hands_vp = SubViewport.new()
	hands_vp.transparent_bg = true
	hands_vp.own_world_3d = true
	hands_vp.handle_input_locally = false
	cont.add_child(hands_vp)
	vm = Viewmodel.new()
	hands_vp.add_child(vm)
	vm.build()


func _build_under() -> void:
	under = Node3D.new()
	under.position = Vector3(0, -600, 0)
	add_child(under)
	ucam = Camera3D.new()
	ucam.cull_mask = 2
	ucam.fov = 70.0
	var uenv := Environment.new()
	uenv.background_mode = Environment.BG_COLOR
	uenv.background_color = Color(0.02, 0.1, 0.06)
	uenv.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	uenv.ambient_light_color = Color(0.3, 0.7, 0.4)
	uenv.ambient_light_energy = 0.8
	uenv.fog_enabled = true
	uenv.fog_light_color = Color(0.04, 0.22, 0.12)
	uenv.fog_density = 0.18
	uenv.tonemap_mode = Environment.TONE_MAPPER_AGX
	uenv.glow_enabled = true
	uenv.glow_intensity = 0.8
	ucam.environment = uenv
	under.add_child(ucam)
	var l := DirectionalLight3D.new()
	l.light_cull_mask = 2
	l.light_color = Color(0.7, 1.0, 0.75)
	l.light_energy = 0.9
	under.add_child(l)
	l.look_at_from_position(under.global_position + Vector3(0, 6, 2), under.global_position)
	under_lights = [l]
	var pl := OmniLight3D.new()
	pl.light_cull_mask = 2
	pl.light_color = Color(0.4, 1.0, 0.5)
	pl.light_energy = 2.0
	pl.omni_range = 9.0
	pl.position = Vector3(0, 1.5, -2)
	under.add_child(pl)
	under_lights.append(pl)
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	floor_m.mesh = pm
	floor_m.material_override = Gen.mat(Color(0.18, 0.17, 0.1), 1.0)
	floor_m.position.y = -1.3
	floor_m.layers = 2
	under.add_child(floor_m)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var stem := CylinderMesh.new()
	stem.top_radius = 0.01
	stem.bottom_radius = 0.025
	stem.height = 1.0
	var stem_mat := Gen.mat(Color(0.16, 0.3, 0.12), 0.9)
	for i in 110:
		var m := MeshInstance3D.new()
		m.mesh = stem
		m.material_override = stem_mat
		var h := rng.randf_range(1.5, 4.0)
		m.scale = Vector3(1, h, 1)
		m.position = Vector3(rng.randf_range(-9, 9), -1.3 + h * 0.5, rng.randf_range(-15, 1.5))
		m.rotation = Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.1, 0.1))
		m.layers = 2
		under.add_child(m)
	var shaft_mat := StandardMaterial3D.new()
	shaft_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shaft_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shaft_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	shaft_mat.albedo_color = Color(0.6, 1.0, 0.7, 0.05)
	shaft_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	shaft_mat.disable_fog = true
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.3
	cyl.bottom_radius = 1.2
	cyl.height = 9.0
	cyl.cap_top = false
	cyl.cap_bottom = false
	for i in 6:
		var m := MeshInstance3D.new()
		m.mesh = cyl
		m.material_override = shaft_mat
		m.position = Vector3(rng.randf_range(-4, 4), 2.5, rng.randf_range(-9, -2))
		m.rotation.z = rng.randf_range(-0.2, 0.2)
		m.layers = 2
		under.add_child(m)
	var bub := CPUParticles3D.new()
	bub.amount = 140
	bub.lifetime = 4.0
	bub.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bub.emission_box_extents = Vector3(4, 0.2, 5)
	bub.position = Vector3(0, -1.2, -3)
	bub.direction = Vector3.UP
	bub.gravity = Vector3(0, 0.5, 0)
	bub.initial_velocity_min = 0.2
	bub.initial_velocity_max = 0.6
	var sm := SphereMesh.new()
	sm.radius = 0.02
	sm.height = 0.04
	sm.material = Gen.glow(Color(0.7, 1.0, 0.85), 1.2)
	bub.mesh = sm
	bub.layers = 2
	under.add_child(bub)
	_build_under_detail(rng)


## Il fondo del lago verde: cose affondate da decenni, polvere in sospensione, il respiro di Aniele che sale.
func _build_under_detail(rng: RandomNumberGenerator) -> void:
	var rust := Gen.mat(Color(0.32, 0.2, 0.1), 0.9, 0.4)
	var mud := Gen.mat(Color(0.12, 0.11, 0.06), 1.0)
	var bonem := Gen.mat(Color(0.78, 0.76, 0.62), 0.6)
	var add := func(mesh: Mesh, mat: Material, pos: Vector3, sc := Vector3.ONE, rot := Vector3.ZERO) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = pos
		mi.scale = sc
		mi.rotation = rot
		mi.layers = 2
		under.add_child(mi)
	var box := BoxMesh.new()
	var cyl := CylinderMesh.new()
	cyl.radial_segments = 14
	var sph := SphereMesh.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.8
	tor.outer_radius = 1.0
	# trattore rovesciato, mezzo affondato nel fango
	add.call(box, rust, Vector3(-3.2, -0.7, -7.5), Vector3(1.6, 1.0, 2.6), Vector3(0, 0.4, 2.9))
	add.call(box, rust, Vector3(-3.0, -0.35, -6.6), Vector3(1.0, 0.8, 1.0), Vector3(0, 0.4, 2.9))
	for w in [Vector3(-2.3, -0.5, -8.4), Vector3(-4.0, -0.4, -6.4)]:
		add.call(tor, Gen.mat(Color(0.05, 0.05, 0.05), 0.9), w, Vector3.ONE * 0.6, Vector3(0.2, 0.4, PI / 2))
	# bicicletta: due ruote e il telaio
	for w in [Vector3(2.6, -1.0, -5.0), Vector3(3.5, -1.05, -5.3)]:
		add.call(tor, rust, w, Vector3.ONE * 0.32, Vector3(PI / 2 - 0.3, 0.3, 0))
	add.call(cyl, rust, Vector3(3.05, -0.95, -5.15), Vector3(0.02, 0.5, 0.02), Vector3(0, 0, 1.2))
	# ossa e teschi, rocce, alghe lunghe che ondeggiano
	for k in 9:
		add.call(cyl, bonem, Vector3(rng.randf_range(-5, 5), -1.25, rng.randf_range(-12, -2)), Vector3(0.03, rng.randf_range(0.2, 0.45), 0.03), Vector3(PI / 2, rng.randf() * TAU, 0))
	for k in 3:
		var sp := Vector3(rng.randf_range(-3, 3), -1.15, rng.randf_range(-10, -4))
		add.call(sph, bonem, sp, Vector3(0.13, 0.12, 0.15))
		add.call(sph, Gen.mat(Color(0.02, 0.02, 0.02), 0.9), sp + Vector3(0.04, 0.02, 0.12), Vector3.ONE * 0.03)
		add.call(sph, Gen.mat(Color(0.02, 0.02, 0.02), 0.9), sp + Vector3(-0.04, 0.02, 0.12), Vector3.ONE * 0.03)
	for k in 14:
		add.call(sph, mud, Vector3(rng.randf_range(-9, 9), -1.3, rng.randf_range(-16, 0)), Vector3(rng.randf_range(0.4, 1.2), rng.randf_range(0.2, 0.5), rng.randf_range(0.4, 1.2)))
	under_weeds = []
	var leaf := BoxMesh.new()
	leaf.size = Vector3(0.12, 1.0, 0.01)
	var weed_m := Gen.mat(Color(0.18, 0.38, 0.14), 0.8)
	weed_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in 40:
		var mi := MeshInstance3D.new()
		mi.mesh = leaf
		mi.material_override = weed_m
		var h := rng.randf_range(1.2, 3.5)
		mi.scale = Vector3(1, h, 1)
		mi.position = Vector3(rng.randf_range(-7, 7), -1.3 + h * 0.5, rng.randf_range(-14, 0))
		mi.rotation.y = rng.randf() * TAU
		mi.layers = 2
		under.add_child(mi)
		under_weeds.append(mi)
	# polvere verde in sospensione davanti alla camera
	var dust := CPUParticles3D.new()
	dust.amount = 160
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(5, 3, 6)
	dust.position = Vector3(0, 0.5, -4)
	dust.gravity = Vector3(0, -0.02, 0)
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.08
	dust.spread = 180.0
	var dm := SphereMesh.new()
	dm.radius = 0.008
	dm.height = 0.016
	dm.material = Gen.glow(Color(0.6, 0.9, 0.5), 0.8)
	dust.mesh = dm
	dust.layers = 2
	under.add_child(dust)
	# il respiro di Aniele: bolle dalla bocca, verso l'alto
	mouth_bub = CPUParticles3D.new()
	mouth_bub.amount = 30
	mouth_bub.lifetime = 1.6
	mouth_bub.emitting = false
	mouth_bub.direction = Vector3.UP
	mouth_bub.spread = 25.0
	mouth_bub.gravity = Vector3(0, 1.2, 0)
	mouth_bub.initial_velocity_min = 0.3
	mouth_bub.initial_velocity_max = 0.8
	mouth_bub.scale_amount_min = 0.6
	mouth_bub.scale_amount_max = 2.0
	var bm2 := SphereMesh.new()
	bm2.radius = 0.012
	bm2.height = 0.024
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.85, 1.0, 0.95, 0.5)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm2.material = bmat
	mouth_bub.mesh = bm2
	mouth_bub.layers = 2
	ucam.add_child(mouth_bub)
	mouth_bub.position = Vector3(0, -0.12, -0.35)


# ================================================================== zone

var tempi_carico := {}   # ms per fase dell'ultimo start_zone (M7-01): letti da t_osserva


func load_zone(id: String, data) -> void:
	var t0 := Time.get_ticks_usec()
	tempi_carico = {}
	_clear_actors()
	if world:
		world.queue_free()
	world = World.new()
	add_child(world)
	world.build(id)
	tempi_carico["mondo"] = (Time.get_ticks_usec() - t0) / 1000.0
	zone = id
	finale = 0
	taken = []
	world.set_grass_quality([60, 95, 130][quality])
	var p: Vector3 = world.start_pos
	_set_yaw_from_ang(world.start_yaw)
	if data != null:
		p = Vector3(data["pos"][0], data["pos"][1], data["pos"][2])
		yaw = float(data["yaw"])
		pitch = float(data["pitch"])
		done = data.get("done", [])
		keys_held = data.get("keys", [])
	for it in world.inter.get("inter", []):
		if it["id"] in done:
			if it["kind"] == "door":
				_set_door(it, true, false)
			else:
				it["done"] = true
	player.global_position = p + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	_zone_light(id)


func _set_yaw_from_ang(a: float) -> void:
	yaw = -a - PI / 2.0
	pitch = 0.0


func _clear_actors() -> void:
	for z in zombies:
		if is_instance_valid(z["body"]):
			z["body"].queue_free()
		if z.has("pool") and is_instance_valid(z["pool"]):
			z["pool"].queue_free()
		if z.has("flame") and is_instance_valid(z["flame"]):
			z["flame"].queue_free()
	for p in pickups:
		if is_instance_valid(p["node"]):
			p["node"].queue_free()
	for p in projs:
		if is_instance_valid(p["node"]):
			p["node"].queue_free()
	for p in flying + fires:
		if is_instance_valid(p["node"]):
			p["node"].queue_free()
	for sp in slime_pools:
		if is_instance_valid(sp["node"]):
			sp["node"].queue_free()
	for mk in marks:
		if is_instance_valid(mk["node"]):
			mk["node"].queue_free()
	marks = []
	flying = []
	fires = []
	slime_pools = []
	if flies_t > 0.0:
		flashlight.visible = torch_was_on   # le mosche di Mattew l'avevano spenta
	flies_t = 0.0
	zombies = []
	pickups = []
	projs = []
	if store:
		store.clear()
	if esplora:
		esplora.clear()


func _spawn_actors(data) -> void:
	_clear_actors()
	if data != null and data.has("zombies"):
		for zd in data["zombies"]:
			var z := _make_zombie(zd["k"], Vector3(zd["x"], 0, zd["z"]), zombies.size())
			z["hp"] = float(zd["hp"])
			z["horde"] = bool(zd.get("h", false))
			if z["horde"]:
				z["state"] = "chase"
			if zd["dead"]:
				_kill(z, false, true)
		taken = data.get("taken", []).map(func(x): return int(x))   # dal JSON tornano decimali: 1250 non sarebbe in [1250.0]
	else:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(zone + "zombie")
		var n: int = mini(ZOMBIES[zone], world.spawns.size())
		for i in n:
			var pos: Vector3 = world.spawns[i]
			var r := rng.randf()
			var kind := "contadino"
			if zone == "circeo":
				kind = "lupo" if r < 0.45 else ("daino" if r < 0.8 else "sasquatch")
			elif zone == "bella_farnia" and Vector2(pos.x, pos.z).distance_to(world.lake_c) < 90.0:
				kind = "annegato" if r < 0.7 else "gonfio"
			elif r < 0.25:
				kind = "corridore"
			elif r < 0.38:
				kind = "annegato"
			elif r < 0.48:
				kind = "gonfio"
			elif r < 0.58:
				kind = "strisciante"
			_make_zombie(kind, pos, i)
		# zombie dentro case e ville
		var inner: Array = world.inter.get("spawns", [])
		for i in inner.size():
			_make_zombie(["strisciante", "gonfio", "contadino"][i % 3], inner[i], 200 + i)
		# boss della zona
		var boss_kind: String = {"bella_farnia": "bufalaro", "colle_piuccio": "signora"}.get(zone, "")
		if boss_kind != "":
			var spot: Vector3 = world.inter.get("boss_spot", Vector3.INF)
			if boss_kind == "bufalaro" or spot == Vector3.INF:
				var back := Vector2(world.exit_pos.x, world.exit_pos.z)
				back -= back.normalized() * 30.0
				spot = Vector3(back.x, 0, back.y)
			_make_zombie(boss_kind, spot, 300)
	# incontri sul percorso: gruppetti ogni ~55 m tra partenza e meta, con una cella vicino
	var path := _path_points()
	for k in path.size():
		var g: Vector3 = path[k]
		if data == null and not ("--nopath" in OS.get_cmdline_user_args()):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(zone + "path") + k
			var kinds := ["lupo", "lupo", "daino", "daino", "sasquatch", "lupo"] if zone == "circeo" else ["contadino", "contadino", "corridore", "strisciante", "gonfio", "annegato"]
			for j in 2 + (1 if k % 3 == 2 else 0):
				var off := Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6))
				var z := _make_zombie(kinds[rng.randi() % kinds.size()], g + off, 400 + k * 4 + j)
				z["body"].rotation.y = rng.randf() * TAU
		if not ((1000 + k) in taken):   # 1000+: oggetti del percorso (100–999 sono quelli lasciati dagli zombie)
			_make_pickup(["cella", "finocchietto", "cartucce", "benzina", "bottiglia", "cella"][k % 6], g + Vector3(2.5, 0, -2.0), 1000 + k)
	for i in mini(ITEM_KINDS.size(), world.items.size()):
		if i in taken:
			continue
		_make_pickup(ITEM_KINDS[i], world.items[i], i)
	# scorte sparse per tutta la mappa, non solo sul percorso: munizioni poche ma da cercare (con un bagliore)
	var arng := RandomNumberGenerator.new()
	arng.seed = hash(zone) + 4242
	var ammo_kinds := ["cella", "cella", "cella", "cartucce", "benzina", "cella", "cartucce", "cella"]
	if zone in ["circeo", "sabaudia"]:
		ammo_kinds += ["proiettili", "proiettili"]
	var roads: Array = world.data.get("roads", [])
	var placed := 0
	var tries := 0
	while placed < 16 and tries < 600 and roads.size() > 0:
		tries += 1
		var rp: Array = roads[arng.randi_range(0, roads.size() - 1)]["p"]
		if rp.size() < 1:
			continue
		var q: Array = rp[arng.randi_range(0, rp.size() - 1)]
		var v := Vector2(float(q[0]), float(q[1])) + Vector2(arng.randf_range(-6, 6), arng.randf_range(-6, 6))
		if maxf(absf(v.x), absf(v.y)) > world.half - 10.0 or world.near_building(v, 1.5) or v.distance_to(Vector2(world.start_pos.x, world.start_pos.z)) < 20.0:
			continue
		var kidx := 1500 + placed
		if not (kidx in taken):
			_make_pickup(ammo_kinds[placed % ammo_kinds.size()], Vector3(v.x, 0, v.y), kidx)
		placed += 1
	# conchiglie lungo i percorsi: ricaricano la supercarica della chela
	var cpts := _path_points()
	for k in cpts.size():
		if k % 2 == 1 and not ((1300 + k) in taken):
			_make_pickup("conchiglia", cpts[k] + Vector3(-2.5, 0, 2.0), 1300 + k)
	# l'Asso di Picche, nascosto a Sabaudia (SYS-MAGIC-01)
	if zone == "sabaudia" and not (1200 in taken):
		var apts := _path_points()
		if apts.size() > 2:
			var ap: Vector3 = apts[apts.size() / 2]
			_make_pickup("asso", ap + Vector3(-3.0, 0, 2.5), 1200)
	# il fucile del guardiaparco, nel Bosco del Circeo (a Sabaudia se nel bosco non l'hai preso): la chela impara il cecchino
	if (zone == "circeo" or (zone == "sabaudia" and not (4 in claw_unlocked))) and not (1250 in taken):
		var fpts := _path_points()
		var fp: Vector3 = fpts[fpts.size() / 3] + Vector3(2.5, 0, -2.0) if fpts.size() > 0 else world.start_pos + Vector3(3.0, 0, -8.0)
		if zone == "circeo":
			fp = esplora.hut_spot() + Vector3(0.7, 0, -0.9)   # appoggiato nel capanno del guardiaparco
		_make_pickup("fucile", fp, 1250)
	if zone == "circeo" or zone == "sabaudia":
		var bpts := _path_points()
		if bpts.size() < 3:
			bpts = [world.start_pos + Vector3(-4.0, 0, -12.0), world.start_pos + Vector3(5.0, 0, -20.0), world.start_pos + Vector3(-3.0, 0, -28.0)]
		for k in bpts.size():
			if k % 3 == 2 and not ((1270 + k) in taken):
				_make_pickup("proiettili", bpts[k] + Vector3(2.0, 0, 2.5), 1270 + k)
	# scorta prima dello scontro: tre celle e un kit a ~25 m dal boss (o dalla Torre), sulla via d'arrivo
	var arena: Vector3 = world.landmark_pos if zone == "sabaudia" else Vector3.INF
	for z in zombies:
		if z["boss"] and zone == "bella_farnia":
			arena = z["body"].global_position
	if arena != Vector3.INF and path.size() > 0:
		var back: Vector3 = (path[path.size() - 1] - arena)
		back.y = 0
		var c: Vector3 = arena + back.normalized() * minf(25.0, back.length())
		for j in 4:
			if not ((1100 + j) in taken):
				_make_pickup("kit" if j == 3 else "cella", c + Vector3(j * 1.2 - 1.8, 0, 0), 1100 + j)


## Punti per gli incontri sul percorso principale della zona (dalla partenza, o dal lago, verso l'uscita o la Torre).
func _path_points() -> Array:
	var from: Vector3 = world.start_pos
	if zone == "bella_farnia" and world.lake_c.x < 9999.0:
		from = Vector3(world.lake_c.x, 0, world.lake_c.y)
	var to: Vector3 = world.exit_pos if world.has_exit else world.landmark_pos
	var d := Vector2(to.x - from.x, to.z - from.z)
	var L := d.length()
	var res := []
	var t := 45.0
	while t < L - 35.0 and res.size() < 9:
		var p := Vector2(from.x, from.z) + d / L * t
		# se cade dentro un edificio, scivola di lato finché trova spazio
		var side := Vector2(-d.y, d.x) / L
		for step in [0.0, 6.0, -6.0, 12.0, -12.0, 20.0, -20.0]:
			var q: Vector2 = p + side * step
			if not world.near_building(q, 2.0):
				res.append(Vector3(q.x, 0, q.y))
				break
		t += 55.0
	return res


func _make_zombie(kind: String, pos: Vector3, idx: int) -> Dictionary:
	var body := CharacterBody3D.new()
	body.collision_layer = L_ZOMBIE
	body.collision_mask = L_WORLD | L_ZOMBIE | L_PLAYER
	var t: Dictionary = Creatures.TYPES[kind]
	var sc: float = t.get("scale", 1.0)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3 * sc
	cap.height = 0.7 if kind == "strisciante" else 1.75 * sc
	cs.shape = cap
	cs.position.y = cap.height * 0.5
	body.add_child(cs)
	var rig: Dictionary = Creatures.build_zombie(kind, hash(zone) + idx * 7919)
	body.add_child(rig["root"])
	var audio := AudioStreamPlayer3D.new()
	audio.stream = sfx.streams["groan%d" % (idx % 3)]
	audio.unit_size = 5.0
	audio.max_distance = 35.0
	audio.pitch_scale = randf_range(0.8, 1.15)
	audio.position.y = 1.6
	body.add_child(audio)
	add_child(body)
	body.global_position = pos
	body.rotation.y = randf() * TAU
	if t.has("name"):
		audio.pitch_scale = 0.55
		audio.unit_size = 12.0
		audio.max_distance = 70.0
	var z := {"boss": t.has("name"), "boss_t": 4.0, "special_t": 0.0, "scale": sc, "seen": false,"body": body, "rig": rig, "kind": kind, "hp": t["hp"], "state": "idle", "cd": 0.0, "atk_t": 9.0, "hurt_t": 0.0, "dead_t": 0.0, "dead": false,
		"speed_now": 0.0, "stuck_t": 0.0, "side_t": 0.0, "side_dir": 1.0, "groan_t": randf_range(2.0, 8.0), "audio": audio, "shape": cs, "idx": idx, "last_pos": pos, "wander": Vector3.ZERO, "wander_t": 0.0}
	body.set_meta("z", zombies.size())
	zombies.append(z)
	return z


func _make_pickup(kind: String, pos: Vector3, idx: int) -> void:
	var n := Node3D.new()
	var sm := SphereMesh.new()
	match kind:
		"kit":
			var bm := BoxMesh.new()
			bm.size = Vector3(0.36, 0.22, 0.26)
			_mesh(n, bm, Gen.mat(Color(0.88, 0.88, 0.84), 0.4), Vector3(0, 0.11, 0))
			var red := Gen.glow(Color(0.9, 0.08, 0.05), 1.0)
			var c1 := BoxMesh.new()
			c1.size = Vector3(0.07, 0.01, 0.2)
			_mesh(n, c1, red, Vector3(0, 0.226, 0))
			var c2 := BoxMesh.new()
			c2.size = Vector3(0.2, 0.01, 0.07)
			_mesh(n, c2, red, Vector3(0, 0.226, 0))
		"finocchietto":
			var stem := CylinderMesh.new()
			stem.top_radius = 0.004
			stem.bottom_radius = 0.008
			stem.height = 0.5
			var green := Gen.mat(Color(0.35, 0.55, 0.2), 0.7)
			for k in 7:
				_mesh(n, stem, green, Vector3(randf_range(-0.04, 0.04), 0.25, randf_range(-0.04, 0.04)), Vector3.ONE, Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)))
			sm.radius = 0.06
			sm.height = 0.05
			_mesh(n, sm, Gen.glow(Color(0.85, 0.85, 0.2), 0.8), Vector3(0, 0.5, 0))
		"conchiglia":
			var sh := SphereMesh.new()
			sh.radius = 0.12
			sh.height = 0.12
			var pink := Gen.mat(Color(0.95, 0.8, 0.72), 0.35)
			_mesh(n, sh, pink, Vector3(0, 0.07, 0), Vector3(1.0, 0.45, 0.85))
			for r in 7:
				var rib := BoxMesh.new()
				rib.size = Vector3(0.012, 0.02, 0.2)
				_mesh(n, rib, Gen.mat(Color(0.85, 0.6, 0.55), 0.4), Vector3((r - 3) * 0.028, 0.1, 0.0), Vector3.ONE, Vector3(0, (r - 3) * 0.18, 0))
			_mesh(n, sh, Gen.glow(Color(0.4, 0.95, 1.0), 1.5), Vector3(0, 0.08, -0.06), Vector3.ONE * 0.18)
		"asso":
			var card := BoxMesh.new()
			card.size = Vector3(0.18, 0.26, 0.01)
			_mesh(n, card, Gen.mat(Color(0.95, 0.95, 0.92), 0.5), Vector3(0, 0.35, 0))
			var spm := SphereMesh.new()
			spm.radius = 0.035
			spm.height = 0.07
			_mesh(n, spm, Gen.mat(Color(0.05, 0.05, 0.05), 0.5), Vector3(0, 0.35, -0.01))
		"fucile":   # fucile a otturatore appoggiato a terra, canna lunga e cannocchiale
			var gm := Gen.mat(Color(0.12, 0.12, 0.13), 0.35, 0.8)
			var st := BoxMesh.new()
			st.size = Vector3(0.06, 0.08, 0.5)
			_mesh(n, st, Gen.mat(Color(0.35, 0.22, 0.12), 0.6), Vector3(0, 0.06, 0.25))
			var br := BoxMesh.new()
			br.size = Vector3(0.025, 0.025, 0.7)
			_mesh(n, br, gm, Vector3(0, 0.09, -0.35))
			var sc := BoxMesh.new()
			sc.size = Vector3(0.04, 0.04, 0.28)
			_mesh(n, sc, gm, Vector3(0, 0.15, 0.0))
			_mesh(n, sm, Gen.glow(Color(0.7, 1.0, 0.5), 1.2), Vector3(0, 0.3, 0), Vector3.ONE * 0.12)
		"proiettili":
			var pb := BoxMesh.new()
			pb.size = Vector3(0.16, 0.08, 0.1)
			_mesh(n, pb, Gen.mat(Color(0.3, 0.35, 0.2), 0.6), Vector3(0, 0.04, 0))
			var cart := CylinderMesh.new()
			cart.top_radius = 0.006
			cart.bottom_radius = 0.008
			cart.height = 0.07
			for k in 4:
				_mesh(n, cart, Gen.mat(Color(0.85, 0.65, 0.25), 0.3, 0.9), Vector3(-0.05 + k * 0.033, 0.1, 0))
		"cartucce":
			var bx := BoxMesh.new()
			bx.size = Vector3(0.2, 0.1, 0.14)
			_mesh(n, bx, Gen.mat(Color(0.55, 0.1, 0.08), 0.6), Vector3(0, 0.05, 0))
			var lid := BoxMesh.new()
			lid.size = Vector3(0.2, 0.02, 0.14)
			_mesh(n, lid, Gen.mat(Color(0.8, 0.8, 0.82), 0.3, 0.8), Vector3(0, 0.11, 0))
		"bottiglia", "benzina":
			_mesh(n, _bottle_mesh() if kind == "bottiglia" else _can_mesh(), Gen.mat(Color(0.25, 0.42, 0.3), 0.15, 0.1) if kind == "bottiglia" else Gen.mat(Color(0.6, 0.08, 0.05), 0.5, 0.3), Vector3(0, 0.2, 0))
		_:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.07
			cyl.bottom_radius = 0.07
			cyl.height = 0.06
			var metal := Gen.mat(Color(0.5, 0.52, 0.55), 0.3, 0.8)
			_mesh(n, cyl, metal, Vector3(0, 0.03, 0))
			_mesh(n, cyl, metal, Vector3(0, 0.33, 0))
			var core := CylinderMesh.new()
			core.top_radius = 0.055
			core.bottom_radius = 0.055
			core.height = 0.25
			_mesh(n, core, Gen.glow(Color(0.4, 1.0, 0.95), 2.5), Vector3(0, 0.18, 0))
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 1.0, 0.8) if kind in ["cella", "conchiglia"] else (Color(1.0, 0.55, 0.2) if kind in ["bottiglia", "benzina"] else Color(1.0, 0.85, 0.6))
	l.light_energy = 0.6
	l.omni_range = 2.5
	l.position.y = 0.5
	n.add_child(l)
	add_child(n)
	n.global_position = pos
	pickups.append({"node": n, "kind": kind, "idx": idx})


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scale: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.scale = scale
	m.rotation = rot
	parent.add_child(m)
	return m


# ================================================================== flussi di gioco

## Tutto ciò che una partita nuova deve ritrovare a zero (nuova partita e «Salta il prologo»).
func _azzera_partita() -> void:
	done = []
	keys_held = []
	taken = []
	store.from_save({})
	esplora.from_save({})
	hp = 100.0
	energy = 15
	bottles = 0
	fuel = 0
	molotovs = 0
	claw_unlocked = [1]
	claw_mode = 1
	shells = 0
	bullets = 0
	in_barrel = 2
	flame_left = 0.0
	magic_on = false
	has_ace = false
	trick = 0
	supercharge = 0.0
	kills = 0
	play_time = 0.0


func new_game(data = null) -> void:
	_azzera_partita()
	sfx.play("click")
	load_zone("bella_farnia", data)
	world.set_lake_solid(false)
	has_claw = true    # storia 1.2: la chela c'è già al falso risveglio, prima del lago
	claw_in = 1.0
	right_on = false
	vm.set_mode(1)
	play_time = float(data["time"]) if data != null else 0.0
	_reset_timers()
	phase = "intro"
	scare = 0
	ghost = {}
	intro_d0 = maxf(1.0, Vector2(player.global_position.x, player.global_position.z).distance_to(world.lake_c))
	ui.hide_menu()
	if data != null:
		ui.area("Bella Farnia", "Agro Pontino · all'alba, nella nebbia")
	if data == null:
		_start_beach()
	_capture(true)


func start_zone(id: String, from_cut: bool, data = null) -> void:
	load_zone(id, data)
	if id == "bella_farnia" and from_cut:
		var away: Vector2 = Vector2(world.start_pos.x, world.start_pos.z) - world.lake_c
		var shore: Vector2 = world.lake_c + away.normalized() * (world.lake_r + 3.0)
		player.global_position = Vector3(shore.x, 0.05, shore.y)
		_set_yaw_from_ang(atan2(world.exit_pos.z - shore.y, world.exit_pos.x - shore.x))
	world.set_lake_solid(true)
	if data != null:
		claw_unlocked = []
		for u in data.get("claw", {}).get("unlocked", [1]):
			claw_unlocked.append(int(u))
	var t_att := Time.get_ticks_usec()
	_spawn_actors(data)
	tempi_carico["attori"] = (Time.get_ticks_usec() - t_att) / 1000.0
	has_claw = true
	claw_in = 1.0
	right_on = false
	if data != null:
		hp = float(data["hp"])
		energy = int(data["energy"])
		kills = int(data["kills"])
		play_time = float(data["time"])
		finale = int(data.get("finale", 0))
		supercharge = float(data.get("super", 0.0))
		store.from_save(data.get("store", {}))
		esplora.from_save(data.get("esplora", {}))
		var mg: Dictionary = data.get("magic", {})
		magic_on = bool(mg.get("on", false))
		trick = int(mg.get("trick", 0))
		has_ace = bool(mg.get("ace", false))
		cards_out = false
		vm.set_cards(false)
		var cl: Dictionary = data.get("claw", {})
		shells = int(cl.get("shells", 0))
		bullets = int(cl.get("bullets", 0))
		set_claw_mode(int(cl.get("mode", 1)), true)
		var mo: Array = data.get("molo", [0, 0, 0])
		bottles = int(mo[0])
		fuel = int(mo[1])
		molotovs = int(mo[2])
	_reset_timers()
	set_claw_mode(claw_mode, true)
	if id == "sabaudia" and not magic_on:
		_unlock_magic()   # provvisorio: nella storia la insegna il Prestigiatore al Superstore (INT-02)
	phase = "play"
	ui.hide_menu()
	ui.show_title(false)
	ui.cinema(false)
	cam.current = true
	var sub := {"bella_farnia": "La campagna è piena di morti che camminano", "conad": "Interludio I · La spesa", "colle_piuccio": "Le vie dello zodiaco, deserte", "conad_notte": "Interludio II · Il mazzo", "circeo": "Dentro il Parco. Qualcosa ulula tra i lecci", "sabaudia": "La città di fondazione, sommersa dalla nebbia"}
	forest_t = 5.0 if id == "circeo" else randf_range(15.0, 30.0)
	forest_first = false
	var t_luo := Time.get_ticks_usec()
	store.setup(id)
	esplora.setup(id)
	for l in find_children("*", "OmniLight3D", true, false):
		_lampada_lontana(l)
	tempi_carico["luoghi"] = (Time.get_ticks_usec() - t_luo) / 1000.0
	ui.area(String(World.ZONES[id]["name"]), String(sub[id]))
	if from_cut:
		ui.toast("Ora sei Papyrus. I morti si sono alzati.")
	_capture(true)
	save_game(false)


## Sole velato a Bella Farnia: ombre chiare (ART_BIBLE, regola 2). Le altre zone aspettano l'approvazione.
## 0,86 lasciava la strada in ombra al 60-63% della luminanza al sole: 0,62 la porta all'81-85% e l'ombra si legge ancora.
func _ombra_fuori() -> float:
	return 0.62 if zone == "bella_farnia" else 1.0


## Luce di zona: notte al Conad, sottobosco scuro e nebbia verdastra al Circeo, alba grigia altrove.
func _zone_light(id: String) -> void:
	var night := id == "conad_notte"
	var wood := id == "circeo"
	var bf := id == "bella_farnia"
	sun.shadow_opacity = _ombra_fuori()
	sun.shadow_blur = 5.0 if bf else 2.5   # bordi morbidi sotto la nebbia; le due cascate restano (una sola dava ombre a blocchi)
	env.fog_sun_scatter = 0.18 if bf else 0.0   # la nebbia si scalda verso il sole velato
	sun.light_color = Color(0.86, 0.86, 0.9)   # il Circeo e l'epilogo lo cambiano: qui torna sempre quello di base
	sun.light_energy = 0.06 if night else (0.35 if wood else 0.55)
	env.ambient_light_energy = 0.12 if night else (0.38 if wood else 0.55)
	env.fog_density = 0.03 if night else (0.034 if wood else 0.028)
	env.fog_light_color = Color(0.1, 0.11, 0.14) if night else (Color(0.42, 0.48, 0.4) if wood else Color(0.56, 0.58, 0.56))
	# nebbia in altezza (supportata in Compatibility: docs 4.7, «Overview of renderers», riga «Fog (Depth and Height)»):
	# a Bella Farnia un velo basso sotto i 40 cm che ingoia il piede dell'erba e delle cose
	env.fog_height = 0.4
	env.fog_height_density = 0.45 if bf else 0.0
	# le righe scure all'orizzonte (a 30-50 m, y≈284 e 290 nelle foto 960x540) sono l'SSAO sul suolo radente:
	# in Compatibility la dissolvenza in distanza (environment_set_ssao_quality) non le toglie, raggio/orizzonte/dettaglio
	# le spostano, l'intensità 0,6 le dimezza soltanto. A Bella Farnia, tutta pianura e nebbia, si toglie (vedi Atmo.apply_quality)
	env.set_meta("senza_ssao", bf)
	Atmo.apply_quality(env, quality)
	if world and world.grass_mat:
		world.grass_mat.set_shader_parameter("slice", 1.0 if bf else 0.0)   # erba oliva e paglia, lame sottili


## Le lampade piccole oltre la nebbia non si calcolano. Quelle grandi (lago, fuochi, neon) schiariscono da lontano: restano.
func _lampada_lontana(l: OmniLight3D) -> void:
	if l.omni_range >= 9.0 or cam.is_ancestor_of(l):
		return
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	l.distance_fade_length = 15.0


func _reset_timers() -> void:
	in_casa = false
	sun.shadow_opacity = _ombra_fuori()
	sfx.quiet()
	fire_t = 9.0
	punch_t = 9.0
	fire_cd = 0.0
	inspect_t = 9.0
	hurt_f = 0.0
	finale_t = 3.0
	super_t = -1.0
	reload_t = 0.0
	cards_out = false
	vm.set_cards(false)
	_flame_off()
	flash_f = 0.0
	autosave_t = 60.0
	mouse_l = false


func next_zone() -> void:
	var nxt := String(World.ZONES[zone]["next"])
	if nxt == "" or loading:
		return
	flash_f = 1.0
	sfx.play("click")
	_loading(func(): start_zone(nxt, false))


func _capture(on: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func pause() -> void:
	if phase != "play" and phase != "intro":
		return
	resume_to = phase
	phase = "paused"
	_flame_off()
	_scope_off()
	vm.visible = true
	_capture(false)
	save_game(false)
	_pause_menu()


func resume() -> void:
	phase = resume_to
	ui.hide_menu()
	_capture(true)


func lose() -> void:
	phase = "dead"
	sfx.quiet()
	_flame_off()
	_scope_off()
	vm.visible = true
	ui.logo(true, "SEI MORTO")
	get_tree().create_timer(2.6).timeout.connect(func(): if phase == "dead": ui.logo(false))
	_capture(false)
	sfx.set_radio(0.0)
	sfx.set_heart(0.0)
	sfx.play_mauro()
	var btns := []
	if not save_cache.is_empty():
		btns.append(["Carica il salvataggio", true, func(): _loading(continue_game)])
	btns.append(["Ricomincia la zona", btns.is_empty(), func(): _loading(_restart_zone)])
	btns.append(["Menu principale", false, main_menu])
	ui.show_menu({"eyebrow": "Agro Pontino · rapporto", "title": "Sei morto", "text": "I morti di %s ti hanno trascinato nella nebbia. Ne hai abbattuti %d." % [String(World.ZONES[zone]["name"]), kills], "info": _describe_save(save_cache), "buttons": btns})


func _restart_zone() -> void:
	hp = hp_max()
	energy = maxi(energy, 10)
	start_zone(zone, false)


## NAR-05, epilogo: battuto Lino il sogno si spezza. Aniele si sveglia davvero sulla spiaggia del prologo,
## con la mano al posto della chela. Le didascalie chiudono il cerchio, poi la schermata di fine. Un tasto la salta.
const EPILOGO := [   # storia.md NAR-05 (canone)
	[0.5, "Aniele riapre gli occhi, nel punto in cui era svenuto. Questa volta le onde hanno il ritmo giusto."],
	[4.5, "Il sole sorge sul Circeo. Il cilindro è spaccato. Il papiro è sulla sabbia, i geroglifici spenti."],
	[8.5, "Al posto della chela, la sua mano destra. La stringe. È sua."],
	[12.5, "Sul papiro, una sola riga, per la prima volta leggibile: «I nomi sono liberi»."],
	[16.5, "Lontanissima, la campana di Sabaudia. Troppo lontana per essere sentita."],
]
var epilogue_on := false
var epilogue_ms := 0


func win() -> void:
	phase = "won"
	_capture(false)
	sfx.set_radio(0.0)
	sfx.set_music(0.0, 0.0, 1.0)
	_delete_save()
	epilogue_on = true
	epilogue_ms = Time.get_ticks_msec()
	_flame_off()
	_clear_actors()
	_start_beach()
	beach_on = false   # niente obiettivi del prologo: qui si guarda e basta
	if beach.has("relitto") and is_instance_valid(beach["relitto"]):
		beach["relitto"].queue_free()
		beach.erase("relitto")
	has_claw = false   # il vero risveglio: la mano umana
	right_on = true
	_scope_off()
	vm.visible = true
	sun.light_energy = 0.9
	sun.light_color = Color(1.0, 0.82, 0.62)
	env.ambient_light_energy = 0.6
	env.fog_light_color = Color(0.85, 0.72, 0.6)
	flash_f = 1.6
	pitch = -0.08
	ui.hud.visible = false
	ui.cinema(true)
	ui.area("Litorale del Circeo", "Il vero risveglio")
	ui.caption("")
	sfx.play("saved", -6.0, 0.6)
	for c in EPILOGO:
		get_tree().create_timer(float(c[0])).timeout.connect(func(): if epilogue_on: ui.caption(String(c[1])))
	# il papiro del prologo resta sulla sabbia, ma spento
	for mi in (beach["root"] as Node3D).find_children("*", "MeshInstance3D", false, false):
		if (mi as MeshInstance3D).mesh is PlaneMesh and ((mi as MeshInstance3D).mesh as PlaneMesh).size == Vector2(0.45, 0.32):
			(mi as MeshInstance3D).material_override = Gen.mat(Color(0.72, 0.64, 0.46), 0.9)
	get_tree().create_timer(21.0).timeout.connect(_end_epilogue)


func _end_epilogue() -> void:
	if not epilogue_on:
		return
	epilogue_on = false
	ui.caption("")
	ui.cinema(false)
	var m := int(play_time / 60.0)
	ui.show_menu({"eyebrow": "Litorale del Circeo · il vero risveglio", "title": "Fine", "text": "Aniele si è svegliato. Ha attraversato il sogno di Uekenbahr in %d minuti, ha spezzato i tre sigilli e abbattuto %d morti.\n\nI nomi sono liberi." % [m, kills], "buttons": [["Nuova partita", true, func(): new_game()], ["Menu principale", false, main_menu]]})


## Splash d'avvio stile trailer (prologo sul litorale), poi il menu.
## All'avvio: cinematica sulle mappe (cinematic.gd), poi la spiaggia col papiro (splash.gd), poi il menu.
func _splash() -> void:
	phase = "cine"
	_capture(false)
	var c: Node = Cine.new()
	splash_node = c
	add_child(c)
	c.finished.connect(_beach_splash)
	c.skipped.connect(main_menu)


func _beach_splash() -> void:
	main_menu()
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var sp: Control = Splash.new()
	sp.setup(ui.f_title, ui.f_mono, sfx)
	layer.add_child(sp)
	splash_node = sp
	sp.finished.connect(layer.queue_free)


func main_menu() -> void:
	phase = "menu"
	_capture(false)
	sfx.quiet()
	_flame_off()
	_clear_actors()
	epilogue_on = false
	_clear_beach()
	if zone != "bella_farnia" or world == null:
		load_zone("bella_farnia", null)
	player.global_position = world.start_pos + Vector3(0, 0.05, 0)
	has_claw = false
	right_on = true
	ui.cinema(false)
	ui.show_title(false)
	ui.caption("")
	var btns := []
	if not save_cache.is_empty():
		btns.append(["Continua", true, func(): _loading(continue_game)])
	btns.append(["Nuova partita", save_cache.is_empty(), func(): _confirm_new(false) if not save_cache.is_empty() else _loading(new_game)])
	btns.append(["Salta il prologo", false, func(): _confirm_new(true) if not save_cache.is_empty() else _loading(_skip_prologue)])
	btns.append(["Qualità: " + Q_NAMES[quality], false, func(): _cycle_quality(); main_menu()])
	btns.append(["Esci", false, func(): get_tree().quit()])
	ui.show_menu({"eyebrow": "Sabaudia · Agro Pontino · tra Bella Farnia e Colle Piuccio", "title": "Papyrus", "text": "All'alba, sul litorale del Circeo, il pescatore Aniele trova un cilindro tra le alghe. Dentro c'è un papiro che non dovrebbe esistere. Quando riapre gli occhi, al posto della mano destra ha una chela, e il sogno di Uekenbahr è cominciato.", "keys": true, "info": _describe_save(save_cache), "note": "La partita si salva da sola ogni minuto, a ogni cambio di zona e in pausa. Mappe reali © OpenStreetMap.", "buttons": btns})


func _skip_prologue() -> void:
	_azzera_partita()
	start_zone("bella_farnia", false)
	var away: Vector2 = Vector2(world.start_pos.x, world.start_pos.z) - world.lake_c
	var shore: Vector2 = world.lake_c + away.normalized() * (world.lake_r + 3.0)
	player.global_position = Vector3(shore.x, 0.05, shore.y)


func _confirm_new(skip: bool) -> void:
	ui.show_menu({"eyebrow": "Nuova partita", "title": "Ricominciare?", "text": "La partita salvata resta finché non salvi di nuovo. Il primo salvataggio della nuova partita la sostituisce.", "buttons": [["Sì, ricomincia", true, func(): _loading(_skip_prologue if skip else new_game)], ["Annulla", false, main_menu]]})


func _pause_menu() -> void:
	ui.show_menu({"eyebrow": String(World.ZONES[zone]["name"]) + " · in pausa", "title": "Pausa", "text": "Aniele si guarda intorno, ancora confuso." if resume_to == "intro" else "La nebbia aspetta. Anche loro.", "keys": false, "map": true, "info": _describe_save(save_cache),
		"buttons": [["Riprendi", true, resume], ["Comandi", false, _commands_menu], ["Salva partita", false, func(): save_game(true); _pause_menu(); ui.toast("Partita salvata")], ["Qualità: " + Q_NAMES[quality], false, func(): _cycle_quality(); _pause_menu()], ["Salva ed esci", false, func(): save_game(false); main_menu()]]})


func continue_game() -> void:
	var s := save_cache.duplicate(true)
	if s.is_empty():
		main_menu()
		return
	if String(s["phase"]) == "intro":
		new_game(s)
		player.global_position = Vector3(s["pos"][0], s["pos"][1], s["pos"][2])
	else:
		start_zone(String(s["zone"]), false, s)
	ui.toast("Partita ripresa")


# ================================================================== salvataggi e impostazioni

func _snapshot() -> Dictionary:
	var zs := []
	for z in zombies:
		var p: Vector3 = z["body"].global_position
		zs.append({"k": z["kind"], "hp": z["hp"], "x": snappedf(p.x, 0.01), "z": snappedf(p.z, 0.01), "dead": z["dead"], "h": z.get("horde", false)})
	var pp := player.global_position
	return {"v": 2, "zone": zone, "phase": resume_to if phase == "paused" else phase, "pos": [pp.x, pp.y, pp.z], "yaw": yaw, "pitch": pitch, "hp": hp, "energy": energy, "kills": kills, "time": play_time, "zombies": zs, "taken": taken, "finale": finale, "done": done, "keys": keys_held, "molo": [bottles, fuel, molotovs], "claw": {"mode": claw_mode, "unlocked": claw_unlocked, "shells": shells, "bullets": bullets}, "magic": {"on": magic_on, "trick": trick, "ace": has_ace}, "super": supercharge, "store": store.to_save(), "esplora": esplora.to_save(), "saved_at": Time.get_unix_time_from_system()}


func save_game(manual: bool) -> void:
	var ph := resume_to if phase == "paused" else phase
	if beach_on:
		return   # la spiaggia non si salva: si riprende dal campo
	if ph != "play" and ph != "intro":
		return
	var s := _snapshot()
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		ui.toast("Non riesco a salvare la partita")
		return
	f.store_string(JSON.stringify(s))
	f.close()
	save_cache = s.duplicate(true)   # copia: se no la partita viva modifica il salvataggio in memoria
	if manual:
		sfx.play("saved")


func _read_save() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}
	var f := FileAccess.open(save_path, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY or int(d.get("v", 0)) != 2:
		return {}
	return d


func _delete_save() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	save_cache = {}


func _describe_save(s: Dictionary) -> String:
	if s.is_empty():
		return ""
	var dt := Time.get_datetime_dict_from_unix_time(int(s["saved_at"]) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	var when := "%02d/%02d %02d:%02d" % [dt["day"], dt["month"], dt["hour"], dt["minute"]]
	var where := "Prologo, nel campo di cocomeri" if String(s["phase"]) == "intro" else "%s · salute %d · %d bolle · %d morti abbattuti" % [String(World.ZONES[s["zone"]]["name"]), ceili(float(s["hp"])), int(s["energy"]), int(s["kills"])]
	return "Ultimo salvataggio: " + where + " · " + when


func _load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var d = JSON.parse_string(FileAccess.open(SETTINGS_PATH, FileAccess.READ).get_as_text())
		if typeof(d) == TYPE_DICTIONARY:
			quality = clampi(int(d.get("quality", 1)), 0, 2)


func _cycle_quality() -> void:
	quality = (quality + 1) % 3
	apply_quality()
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"quality": quality}))
	ui.toast("Qualità " + Q_NAMES[quality])


func apply_quality() -> void:
	var vp := get_viewport()
	# risoluzione 3D interna limitata: a schermo intero (es. 2880 px) l'Intel Iris scendeva a 1-7 FPS.
	# Testi e HUD restano alla risoluzione piena.
	var w := float(maxi(1, vp.get_visible_rect().size.x))
	vp.scaling_3d_scale = minf([0.7, 0.85, 1.0][quality], [1280.0, 1600.0, 1920.0][quality] / w)
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	hands_vp.msaa_3d = [Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	sun.shadow_enabled = quality >= 1
	sun.directional_shadow_max_distance = [20.0, 30.0, 50.0][quality]
	flashlight.shadow_enabled = quality >= 2
	ash.amount = [100, 200, 300][quality]
	Atmo.apply_quality(env, quality)
	if world:
		world.set_grass_quality([60, 95, 130][quality])


# ================================================================== input

## La rotella cambia forma alla chela: gestita qui, prima dell'interfaccia, così nessun controllo la intercetta.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and phase == "play":
		var mb := event as InputEventMouseButton
		if (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN) and cards_out:
			# carte in mano: la rotella cambia trucco
			trick = (trick + (1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1) + (4 if has_ace else 3)) % (4 if has_ace else 3)
			sfx.play("cards", -8.0, 1.3)
			ui.toast("Trucco: " + TRICKS[trick][0])
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var i := claw_unlocked.find(claw_mode)
			var step := 1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
			set_claw_mode(claw_unlocked[(i + step + claw_unlocked.size()) % claw_unlocked.size()])
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and (phase == "play" or phase == "intro") and shot_path == "":
		var rel: Vector2 = event.relative
		var sens := 0.0022 * lerpf(1.0, 0.3, scope_a)   # nel mirino la mira è più fine
		yaw -= rel.x * sens
		pitch = clampf(pitch - rel.y * sens, -1.35, 1.35)
		sway.x = clampf(sway.x - rel.x * 0.00012, -0.03, 0.03)
		sway.y = clampf(sway.y + rel.y * 0.00012, -0.03, 0.03)
		mouse_vx += rel.x
	elif epilogue_on and ((event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed)):
		if Time.get_ticks_msec() - epilogue_ms > 2000:   # chi sta ancora sparando non lo salta per sbaglio
			_end_epilogue()   # un tasto salta l'epilogo
		return
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			mouse_l = false
		if mb.button_index == MOUSE_BUTTON_RIGHT and not mb.pressed:
			scope_on = false
		if not mb.pressed:
			return
		if phase == "cut":
			_skip_cut()
			return
		if phase != "play" and phase != "intro":
			return
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_capture(true)
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if phase == "play" and cards_out:
				cast_trick()
			elif phase == "play" or (phase == "intro" and has_claw):
				mouse_l = true
				if fire_cd <= 0.0 and inspect_t > 2.6:
					fire()
			else:
				punch()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if claw_mode == 4 and has_claw and phase == "play" and not cards_out:
				scope_on = true   # cecchino: il destro tenuto è il mirino
				sfx.play("click", -10.0, 0.7)
			else:
				punch()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).physical_keycode
		if k == KEY_ESCAPE and phase != "read":
			if phase == "play" or phase == "intro":
				pause()
			elif phase == "paused":
				resume()
		elif k == KEY_F and phase == "play" and inspect_t > 2.6:
			inspect_t = 0.0
			sfx.play("click")
		elif k == KEY_E and (phase == "play" or phase == "intro"):
			_interact()
		elif (k == KEY_E or k == KEY_ESCAPE) and phase == "read":
			_close_note()
		elif (k == KEY_1 or k == KEY_2 or k == KEY_3 or k == KEY_4) and phase == "play":
			set_claw_mode(k - KEY_0)
		elif k == KEY_Z and phase == "play" and magic_on:
			cards_out = not cards_out
			vm.set_cards(cards_out)
			sfx.play("cards", -6.0, 1.1 if cards_out else 0.8)
			mouse_l = false
		elif k == KEY_V and phase == "play" and not cards_out:
			bottle_attack()
		elif k == KEY_U and phase == "play":
			devil_scream()
		elif k == KEY_R and phase == "play":
			start_super()
		elif k == KEY_C and phase == "play":
			craft_molotov()
		elif k == KEY_G and phase == "play":
			throw_molotov()
		elif k == KEY_T and (phase == "play" or phase == "intro"):
			flashlight.visible = not flashlight.visible
			sfx.play("click", -6.0)
		elif k == KEY_SPACE and (phase == "play" or phase == "intro"):
			jump_req = true
		elif (k == KEY_SPACE or k == KEY_ENTER) and phase == "cut":
			_skip_cut()


func _notification(what: int) -> void:
	# finestra in secondo piano o schermo spento: quasi fermo, la GPU respira
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Engine.max_fps = 30 if (bot != null or testing) else 10
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		Engine.max_fps = 60
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and (phase == "play" or phase == "intro") and shot_path == "" and bot == null and not testing:
		pause()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and (phase == "play" or phase == "intro"):
		save_game(false)


# ================================================================== azioni

func fire() -> void:
	if switch_t > 0.0 or claw_mode == 3:
		return   # il lanciafiamme spara tenendo premuto (_update_flame)
	if claw_mode == 2:
		_fire_shotgun()
		return
	if claw_mode == 4:
		_fire_sniper()
		return
	fire_t = 0.0
	if energy <= 0:
		fire_cd = 0.35
		sfx.play("snap")
		ui.toast("Bolle finite: usa il pugno o cerca le celle")
		return
	energy -= 1
	fire_cd = 0.32 * (0.7 if store.quick else 1.0)   # premio di Rocco
	flash_f = 1.0
	kick = true
	sfx.play("shot", -6.0, randf_range(0.95, 1.05))
	sfx.play("bolla", -3.0, randf_range(0.9, 1.15))
	var fwd := -cam.global_transform.basis.z
	var right := cam.global_transform.basis.x
	var start := cam.global_position + fwd * 0.5 + right * 0.14 - cam.global_transform.basis.y * 0.12
	var n := Node3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	_mesh(n, sm, Gen.glow(Color(0.7, 1.0, 1.0), 5.0), Vector3.ZERO)
	var halo := StandardMaterial3D.new()
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.albedo_color = Color(0.3, 0.85, 1.0, 0.3)
	_mesh(n, sm, halo, Vector3.ZERO, Vector3.ONE * 2.2)
	add_child(n)
	n.global_position = start
	projs.append({"node": n, "vel": fwd * 32.0, "life": 2.0})


func punch() -> void:
	if punch_t < 0.42:
		return
	punch_t = 0.0
	sfx.play("punch")
	if phase != "play":
		return
	var from := cam.global_position
	var hit := _ray(from, from - cam.global_transform.basis.z * 1.7, L_WORLD | L_ZOMBIE)
	if hit and hit["collider"].has_meta("z"):
		var z: Dictionary = zombies[hit["collider"].get_meta("z")]
		_damage(z, 15.0, false)
		var push := -cam.global_transform.basis.z
		push.y = 0
		z["body"].velocity = push.normalized() * 4.0
		z["hurt_t"] = 0.45


func _ray(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, mask, [player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q)


## Colpo nel punto debole (danno da testa): 0 nessuno, 1 la testa, 2 un punto debole del corpo dei boss (storia.md):
## Maze (BOSS-01) la pustola verde sulla schiena, Lino (BOSS-03) il cuore di brace nel petto. Mattew (BOSS-02) è il volto.
## Il corpo si misura nel sistema del petto (scala inclusa): il punto colpito deve stare sul lato giusto e dentro
## un cilindro stretto attorno al cuore o alla pustola, non nella sfera che prima copriva quasi tutto il busto.
func _weak_hit(z: Dictionary, p: Vector3) -> int:
	if z["kind"] == "strisciante":
		return 0
	var s: float = z["scale"]
	if p.y - (z["body"] as Node3D).global_position.y > 1.45 * s:
		return 1
	if not z["boss"]:
		return 0
	var r: Dictionary = z["rig"]
	if r.get("chest") == null:
		return 0
	var lp: Vector3 = (r["chest"] as Node3D).global_transform.affine_inverse() * p
	if z["kind"] == "campanaro" and r.get("heart") != null:
		var hl: Vector3 = (r["heart"] as Node3D).position   # (0, 0.08, -0.17): davanti
		return 2 if lp.z < -0.05 and Vector2(lp.x - hl.x, lp.y - hl.y).length() < 0.1 else 0
	if z["kind"] == "bufalaro":
		return 2 if lp.z > 0.05 and Vector2(lp.x - 0.04, lp.y + 0.11).length() < 0.12 else 0
	return 0


func _damage(z: Dictionary, dmg: float, head: bool, testa := true) -> void:
	if z["dead"]:
		return
	if z["boss"]:
		# pelle dura: la testa resta il punto debole, ma serve più di un caricatore.
		# Mattew in fiamme perde la melma e prende il danno pieno.
		dmg *= 1.0 if z["kind"] == "signora" and z.get("burn_t", 0.0) > 0.0 else 0.6
	if z.get("marked_t", 0.0) > 0.0:
		dmg *= 1.5   # la carta scelta
	if z.get("weak_t", 0.0) > 0.0:
		dmg *= 1.4   # indebolito dall'urlo del diavolo
	z["hp"] -= dmg
	ui.hitmark(head or z["hp"] <= 0.0)   # segno sul mirino: il colpo è andato a segno
	z["hurt_t"] = 0.35
	z["state"] = "chase"
	var hp_pos: Vector3 = z["body"].global_position + Vector3(0, 1.6 * float(z["scale"]) if head and testa else 1.1 * float(z["scale"]), 0)
	_burst(hp_pos, 22 if head else 12, Color(0.45, 0.02, 0.02), 2.5, 9.0, 0.6, 1)
	sfx.play("headshot" if head else "hit", -3.0, randf_range(0.9, 1.1))
	if z["hp"] <= 0.0:
		_kill(z, head and testa, false)   # solo il colpo alla testa la stacca; cuore e pustola no


func _kill(z: Dictionary, head: bool, instant: bool) -> void:
	z["dead"] = true
	z["dead_t"] = 5.0 if instant else 0.001
	z["rig"]["fall_dir"] = -1.0 if randf() < 0.35 else 1.0
	(z["body"] as CharacterBody3D).collision_layer = 0
	(z["shape"] as CollisionShape3D).disabled = true
	if head:
		(z["rig"]["head"] as Node3D).visible = false
	if not instant:
		kills += 1
		if super_t < 0.0:   # le vittime della bomba non ricaricano la bomba
			_add_super(SUPER_KILL)
		sfx.play("fall", -4.0)
		if randf() < 0.45:   # i morti lasciano munizioni: soprattutto celle, a volte cartucce o proiettili
			var drop := "cella"
			var r := randf()
			if r < 0.15 and 2 in claw_unlocked:
				drop = "cartucce"
			elif r < 0.25 and 4 in claw_unlocked:
				drop = "proiettili"
			_make_pickup(drop, z["body"].global_position + Vector3(0.4, 0, 0.3), 100 + z["idx"])
	var pool := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.9
	pm.bottom_radius = 0.9
	pm.height = 0.01
	pool.mesh = pm
	pool.material_override = Gen.mat(Color(0.12, 0.01, 0.01), 0.1)
	add_child(pool)
	pool.global_position = z["body"].global_position + Vector3(0, 0.01, 0)
	pool.scale = Vector3.ONE * (1.0 if instant else 0.05)
	z["pool"] = pool
	if instant:
		return
	var zp: Vector3 = z["body"].global_position
	if z["kind"] == "gonfio":
		# scoppia: ferisce chi è vicino, zombie compresi
		sfx.play("explode", -2.0)
		_burst(zp + Vector3(0, 1.0, 0), 50, Color(0.4, 1.0, 0.2), 5.0, 6.0, 0.9, 1)
		shake = maxf(shake, 0.5)
		if player.global_position.distance_to(zp) < 3.2:
			_hurt(18.0)
		for q in zombies:
			if not q["dead"] and q != z and (q["body"] as Node3D).global_position.distance_to(zp) < 3.2:
				_damage(q, 40.0, false)
	if z["boss"]:
		ui.boss_box.visible = false
		match z["kind"]:
			"bufalaro": _unlock_claw(2)
			"signora": _unlock_claw(3)
		ui.area(String(Creatures.TYPES[z["kind"]]["short"]) + " è caduto", "La strada è libera" if zone != "sabaudia" else "")
		_make_pickup("kit", zp + Vector3(0.6, 0, 0), 150)
		_make_pickup("cella", zp + Vector3(-0.6, 0, 0.4), 151)
		if zone == "sabaudia":
			finale = 3
			finale_t = 3.0   # conta in _update_play: vale anche in pausa e dopo un caricamento
		save_game(false)
	if zone == "sabaudia" and finale == 1:
		var alive := 0
		for q in zombies:
			if not q["dead"] and q.get("horde", false):
				alive += 1
		if alive == 0:
			# dopo l'orda arriva il Campanaro dalla Torre Civica
			finale = 2
			var b := _make_zombie("campanaro", _tower_front(), 400)
			b["state"] = "chase"
			sfx.play("roar")
			ui.area(String(Creatures.TYPES["campanaro"]["name"]), "La Torre suona per te")
			save_game(false)


func _hurt(dmg: float) -> void:
	if phase != "play" or finale == 3:   # battuto Lino non si muore più
		return
	hp -= dmg
	hurt_f = 1.0
	shake = 0.6
	sfx.play("bite", -2.0)
	sfx.play("hurt", -4.0)
	if hp <= 0.0:
		hp = 0.0
		lose()


func _burst(pos: Vector3, n: int, col: Color, speed: float, grav: float, life: float, layer: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = n
	p.lifetime = life
	if not burst_meshes.has(col):   # una mesh per colore, riusata: niente materiali nuovi a ogni colpo
		var sm := SphereMesh.new()
		sm.radius = 0.025
		sm.height = 0.05
		sm.radial_segments = 6
		sm.rings = 3
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = col
		sm.material = m
		burst_meshes[col] = sm
	p.mesh = burst_meshes[col]
	n = maxi(4, n / 2) if quality == 0 else n
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -grav, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.layers = layer
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(life + 0.5).timeout.connect(p.queue_free)


# ================================================================== ciclo

func _physics_process(dt: float) -> void:
	anim += dt
	match phase:
		"play":
			_update_player(dt)
			_update_play(dt)
		"intro":
			_update_player(dt)
			_update_intro(dt)
		"cut":
			_update_cut(dt)
		"menu":
			yaw += dt * 0.05
			pitch = -0.08
	cam.rotation = Vector3(pitch, 0, 0) if phase != "cut" else cam.rotation
	player.rotation.y = yaw
	hurt_f = maxf(0.0, hurt_f - dt * 1.4)
	flash_f = maxf(0.0, flash_f - dt * 3.0)
	shake = maxf(0.0, shake - dt * 2.0)
	cam.h_offset = randf_range(-1, 1) * shake * 0.03
	cam.v_offset = randf_range(-1, 1) * shake * 0.03
	pick_glow = maxf(0.0, pick_glow - dt * 1.5)
	sway *= maxf(0.0, 1.0 - dt * 8.0)
	mouse_vx *= maxf(0.0, 1.0 - dt * 10.0)
	_update_visuals(dt)


func _update_player(dt: float) -> void:
	var inp := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		inp.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		inp.y += 1
	if Input.is_physical_key_pressed(KEY_A):
		inp.x -= 1
	if Input.is_physical_key_pressed(KEY_D):
		inp.x += 1
	if Input.is_physical_key_pressed(KEY_LEFT):
		yaw += 2.2 * dt
	if Input.is_physical_key_pressed(KEY_RIGHT):
		yaw -= 2.2 * dt
	var run := Input.is_physical_key_pressed(KEY_SHIFT) and inp.length() > 0.0
	sprint = lerpf(sprint, 1.0 if run else 0.0, minf(1.0, dt * 6.0))
	var speed := 5.0 if run else 2.7
	for sp in slime_pools:   # la melma di Mattew rallenta
		if Vector2(player.global_position.x - sp["pos"].x, player.global_position.z - sp["pos"].z).length() < 2.6:
			speed *= 0.7
			break
	var dir := (Basis(Vector3.UP, yaw) * Vector3(inp.x, 0, inp.y)).normalized() * speed
	var v := player.velocity
	v.x = lerpf(v.x, dir.x, minf(1.0, dt * 12.0))
	v.z = lerpf(v.z, dir.z, minf(1.0, dt * 12.0))
	var floor_now := player.is_on_floor()
	v.y = 0.0 if floor_now else v.y - 20.0 * dt
	if jump_req and floor_now:
		v.y = 6.2   # salto: supera ostacoli bassi, non muri
	jump_req = false
	if floor_now and was_air:
		sfx.play("step_hard", -3.0, 0.8)
	was_air = not floor_now
	player.velocity = v
	player.move_and_slide()
	var hv := Vector2(v.x, v.z).length()
	if hv > 0.3:
		bob_t += dt * hv * 2.6
		move_amt = minf(1.0, move_amt + dt * 5.0)
		var s := signf(sin(bob_t))
		if s != step_sign:
			step_sign = s
			var p := player.global_position
			var gc: Color = world.ground_img.get_pixelv(_img_px(p))
			var road: bool = gc.b > 0.5 or (gc.r + gc.g + gc.b) < 0.3
			var casa := in_casa
			sfx.play("step_wood" if casa and not zone.begins_with("conad") else ("step_hard" if road else "step"), -8.0, randf_range(0.9, 1.1))
	else:
		move_amt = maxf(0.0, move_amt - dt * 4.0)
	cam.position.y = EYE + sin(bob_t * 2.0) * 0.025 * move_amt


func _img_px(p: Vector3) -> Vector2i:
	var N: int = world.ground_img.get_width()
	var h: float = world.half
	return Vector2i(clampi(int((p.x + h) / (2.0 * h) * N), 0, N - 1), clampi(int((p.z + h) / (2.0 * h) * N), 0, N - 1))


func _update_intro(dt: float) -> void:
	punch_t += dt
	fire_t += dt
	fire_cd -= dt
	inspect_t += dt
	play_time += dt
	_update_projs(dt)
	if beach_on:
		_update_beach(dt)
		return
	sfx.set_place(false, INF, zone, dt)
	autosave_t -= dt
	if autosave_t <= 0.0:
		autosave_t = 60.0
		save_game(false)
	var p := Vector2(player.global_position.x, player.global_position.z)
	_objective("Segui il bagliore verde", Vector3(world.lake_c.x, 0, world.lake_c.y))
	_intro_scares(dt, 1.0 - p.distance_to(world.lake_c) / intro_d0)
	if p.distance_to(world.lake_c) < world.lake_r + 1.6:
		start_cut()


## Prologo: tre momenti di tensione sulla strada per il lago (figura nella nebbia, radio, respiro alle spalle).
func _intro_scares(dt: float, f: float) -> void:
	scare_t += dt
	var b := Basis(Vector3.UP, yaw)
	var pp := player.global_position
	if scare == 0 and f > 0.2:
		scare = 1
		scare_t = 0.0
		_ghost(pp - b.z * 22.0 + b.x * 9.0, yaw - PI / 2)
		ui.caption("C'è qualcuno nella nebbia.")
	elif scare == 2 and f > 0.4:
		scare = 3
		scare_t = 0.0
		sfx.set_radio(0.9)
		ui.caption("Una radiolina nel fango gracchia: «...non bevete l'acqua... il lago... chiudete le...»")
	elif (scare == 3 and scare_t > 4.0 or scare == 4) and f > 0.6:
		sfx.set_radio(0.0)
		scare = 5
		scare_t = 0.0
		_ghost(pp + b.z * 7.0, yaw)
		shake = 0.7
		sfx.set_heart(0.8)
		ui.caption("Qualcosa respira alle tue spalle.")
	if not ghost.is_empty():
		var g: Node3D = ghost["node"]
		var to_p := pp - g.global_position
		to_p.y = 0
		if scare == 1:
			g.global_position += -g.global_transform.basis.z * 1.1 * dt
			Creatures.animate_zombie(ghost, 1.0, 0.0, 0.0, 0.0, dt, false)
			if to_p.length() < 11.0 or scare_t > 6.0:
				g.queue_free()
				ghost = {}
				ui.caption("")
				scare = 2
		elif scare == 5:
			g.look_at(Vector3(pp.x, g.global_position.y, pp.z), Vector3.UP, true)
			Creatures.animate_zombie(ghost, 0.0, 0.0, 0.0, 0.0, dt, false)
			var looking_at := (-cam.global_transform.basis.z).dot(-to_p.normalized()) > 0.6
			if looking_at or scare_t > 7.0:
				g.queue_free()
				ghost = {}
				flash_f = 0.4
				sfx.play("hit", -4.0, 0.6)
				sfx.set_heart(0.0)
				ui.caption("")
				scare = 6
	if scare == 3 and scare_t > 4.0:
		sfx.set_radio(0.0)
		ui.caption("")
		scare = 4


func _ghost(pos: Vector3, rot: float) -> void:
	var g := Node3D.new()
	var rig: Dictionary = Creatures.build_zombie("contadino", 4242 + scare)
	g.add_child(rig["root"])
	var a := AudioStreamPlayer3D.new()
	a.stream = sfx.streams["groan1"]
	a.unit_size = 6.0
	a.pitch_scale = 0.85
	a.position.y = 1.6
	g.add_child(a)
	world.add_child(g)
	g.global_position = Vector3(pos.x, 0.0, pos.z)
	g.rotation.y = rot
	a.play()
	ghost = {"node": g, "rig": rig}


func _objective(text: String, target: Vector3) -> void:
	var pp := player.global_position
	var p2 := Vector2(pp.x, pp.z)
	var t2 := Vector2(target.x, target.z)
	var dist := p2.distance_to(t2)
	# lontano: segui le strade invece della linea d'aria (che passa nei muri)
	obj_route_t -= get_physics_process_delta_time()
	if obj_route_t <= 0.0 or target.distance_to(obj_route_to) > 10.0:
		obj_route_t = 0.5
		obj_route_to = target
		obj_way = target
		obj_dist = dist
		var r: PackedVector2Array = world.route(p2, t2) if dist > 35.0 else PackedVector2Array()
		if r.size() > 1:
			var bi := 0
			for i in r.size():
				if p2.distance_squared_to(r[i]) < p2.distance_squared_to(r[bi]):
					bi = i
			# il punto più avanti sul percorso che si vede davvero (entro 45 m)
			var eye := pp + Vector3.UP * 1.2
			var best := bi
			for i in range(bi, r.size()):
				if p2.distance_to(r[i]) > 45.0:
					break
				if _ray(eye, Vector3(r[i].x, 1.2, r[i].y), 1).is_empty():
					best = i
			# dritti solo se l'obiettivo è vicino e si vede; altrimenti strada (anche se il primo tratto torna indietro)
			var direct_ok := dist < 60.0 and _ray(eye, Vector3(t2.x, 1.2, t2.y), 1).is_empty()
			if not direct_ok:
				obj_way = Vector3(r[best].x, 0, r[best].y)
				obj_dist = p2.distance_to(r[best])
				for i in range(best, r.size() - 1):
					obj_dist += r[i].distance_to(r[i + 1])
				obj_dist += r[r.size() - 1].distance_to(t2)
	var way := Vector2(obj_way.x, obj_way.z)
	if obj_way == target:
		obj_dist = dist
	dist = obj_dist
	var d := Vector3(way.x - pp.x, 0, way.y - pp.z)
	var fwd := -player.global_transform.basis.z
	var ang := atan2(fwd.cross(d).y, fwd.dot(d))
	var arrows := ["↑", "↖", "←", "↙", "↓", "↘", "→", "↗"]
	var i := int(round(ang / (PI / 4.0))) % 8
	if i < 0:
		i += 8
	ui.obj_l.text = "%s · %d m %s" % [text, int(dist), arrows[i]]
	obj_target = target


func _update_play(dt: float) -> void:
	play_time += dt
	if finale == 3:
		finale_t -= dt
		if finale_t <= 0.0:
			win()
			return
	fire_t += dt
	punch_t += dt
	fire_cd -= dt
	inspect_t += dt
	if mouse_l and fire_cd <= 0.0 and inspect_t > 2.6 and not cards_out:
		fire()
	cast_t += dt
	bottle_t += dt
	_update_molotov(dt)
	_update_claw(dt)
	_update_magic(dt)
	_update_super(dt)
	urlo_cd -= dt
	scream_t += dt
	if zone == "circeo":
		amb_t -= dt
		if amb_t <= 0.0:
			amb_t = randf_range(7.0, 18.0)
			sfx.play(["howl", "crack", "growl", "crack"][randi() % 4], randf_range(-14.0, -6.0), randf_range(0.85, 1.15))
	# registrazioni dell'autore (audio/ambiente) a caso in tutti i livelli; al Circeo forest1 5 s dopo l'arrivo
	forest_t -= dt
	if forest_t <= 0.0:
		if zone == "circeo" and not forest_first:
			sfx.play_forest("forest1")
		else:
			sfx.play_ambient(-2.0 if zone == "circeo" else -7.0)   # fuori dal bosco più lontani
		forest_first = true
		forest_t = randf_range(12.0, 28.0) if zone == "circeo" else randf_range(25.0, 55.0)
	autosave_t -= dt
	if autosave_t <= 0.0:
		autosave_t = 60.0
		save_game(false)
	_update_projs(dt)
	# zombie
	var nearest := 999.0
	var pp := player.global_position
	for z in zombies:
		var body: CharacterBody3D = z["body"]
		# scaraventato dall'urlo del diavolo: vola in parabola (anche se è morto a mezz'aria) e ricade
		if z.has("fly_v"):
			var fv: Vector3 = z["fly_v"]
			fv.y -= 20.0 * dt
			var step := fv * dt
			if not _ray(body.global_position + Vector3(0, 1.0, 0), body.global_position + Vector3(0, 1.0, 0) + Vector3(step.x, 0, step.z) * 3.0, L_WORLD).is_empty():
				fv.x = 0.0   # sbatte contro un muro
				fv.z = 0.0
				step = fv * dt
			body.global_position += step
			if body.global_position.y <= float(z["ground_y"]) and fv.y < 0.0:
				body.global_position.y = float(z["ground_y"])
				z.erase("fly_v")
				body.velocity = Vector3.ZERO
				_burst(body.global_position + Vector3(0, 0.15, 0), 10, Color(0.35, 0.3, 0.25), 2.0, 6.0, 0.5, 1)
				if not z["dead"]:
					z["hurt_t"] = 1.2   # a terra, intontito
			else:
				z["fly_v"] = fv
				if not z["dead"]:
					z["hurt_t"] = maxf(z["hurt_t"], 0.5)
					Creatures.animate_zombie(z, 0.0, 0.0, 1.0, 0.0, dt, false)
					continue
		if z.get("weak_t", 0.0) > 0.0:
			z["weak_t"] -= dt
		if z["dead"]:
			z["dead_t"] += dt
			Creatures.animate_zombie(z, 0.0, 0.0, 0.0, z["dead_t"], dt, false)
			if z.has("pool"):
				(z["pool"] as Node3D).scale = Vector3.ONE * minf(1.0, 0.05 + z["dead_t"] * 0.4)
			continue
		var t: Dictionary = Creatures.TYPES[z["kind"]]
		var to_p := pp - body.global_position
		to_p.y = 0
		var dist := to_p.length()
		# oltre la nebbia uno zombie fermo dorme: niente disegno, animazione né IA
		var asleep: bool = dist > 60.0 and z["state"] == "idle"
		body.visible = not asleep
		if asleep:
			continue
		nearest = minf(nearest, dist)
		z["hurt_t"] = maxf(0.0, z["hurt_t"] - dt)
		z["cd"] -= dt
		z["atk_t"] += dt
		z["groan_t"] -= dt
		if z["groan_t"] <= 0.0:
			z["groan_t"] = randf_range(3.0, 9.0)
			if dist < 32.0:
				(z["audio"] as AudioStreamPlayer3D).play()
		if z["state"] == "idle":
			if dist < 7.0 or (dist < 24.0 and _sees(body)):
				z["state"] = "chase"
				(z["audio"] as AudioStreamPlayer3D).play()
		if z["boss"] and z["state"] == "chase" and not z["seen"]:
			z["seen"] = true
			sfx.play("roar")
			shake = 0.8
			ui.area(String(t["name"]), "")   # titolo d'ingresso del boss
		var vel := Vector3.ZERO
		var run: bool = z["kind"] == "corridore"
		if z["boss"] and z["state"] == "chase" and _boss_special(z, to_p, dist, dt):
			vel = body.velocity
		elif z["hurt_t"] > 0.0 and not z["boss"]:
			vel = body.velocity * maxf(0.0, 1.0 - dt * 4.0)   # lo slancio dei colpi si smorza in ~1/4 di secondo
		elif z["state"] == "chase":
			var atk_running: bool = z["atk_t"] < 0.7
			if dist < float(t["reach"]) and z["cd"] <= 0.0 and not atk_running:
				z["atk_t"] = 0.0
				z["cd"] = 1.5
				z["bit"] = false
			if z["atk_t"] < 0.7:
				if z["atk_t"] > 0.35 and not z.get("bit", true):
					z["bit"] = true
					if dist < float(t["reach"]) + 0.35 and _morso_libero(body):
						_hurt(float(t["dmg"]) * (0.6 if z.get("weak_t", 0.0) > 0.0 else 1.0))
			else:
				var dir := to_p.normalized()
				z["side_t"] -= dt
				if z["side_t"] > 0.0:
					dir = dir.rotated(Vector3.UP, 1.2 * z["side_dir"])
				var sp: float = t["speed"] * (0.75 + 0.25 * sin(anim * 1.3 + z["idx"])) * (0.6 if z.get("marked_t", 0.0) > 0.0 else 1.0) * (0.55 if z.get("weak_t", 0.0) > 0.0 else 1.0)
				if not run and randf() < dt * 0.25:
					sp *= 2.2
				vel = dir * sp if dist > 1.05 else Vector3.ZERO
				var moved: float = body.global_position.distance_to(z["last_pos"])
				if moved < sp * dt * 0.3 and dist > 1.5:
					z["stuck_t"] += dt
					if z["stuck_t"] > 0.6:
						z["stuck_t"] = 0.0
						z["side_t"] = 1.2
						z["side_dir"] = 1.0 if randf() < 0.5 else -1.0
				else:
					z["stuck_t"] = 0.0
		else:
			z["wander_t"] -= dt
			if z["wander_t"] <= 0.0:
				z["wander_t"] = randf_range(3.0, 7.0)
				z["wander"] = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * (0.35 if randf() < 0.6 else 0.0)
			vel = z["wander"]
		z["last_pos"] = body.global_position
		if not world.muri_celle.is_empty():   # scavalca i muretti dei lotti
			var rr: Node3D = z["rig"]["root"]
			rr.position.y = move_toward(rr.position.y, 0.75 if world.muri_celle.has(Vector2i(floori(body.global_position.x), floori(body.global_position.z))) else 0.0, dt * 3.5)
		vel.y = -2.0
		body.velocity = vel
		body.move_and_slide()
		var hv := Vector2(vel.x, vel.z)
		var look := to_p if z["state"] == "chase" else Vector3(vel.x, 0, vel.z)
		if look.length() > 0.05:
			var target_yaw := atan2(-look.x, -look.z)
			body.rotation.y = lerp_angle(body.rotation.y, target_yaw, minf(1.0, dt * 4.0))
		var atk := sin(clampf(z["atk_t"] / 0.7, 0.0, 1.0) * PI) if z["atk_t"] < 0.7 else 0.0
		Creatures.animate_zombie(z, hv.length(), atk, z["hurt_t"] / 0.35, 0.0, dt, run)
	sfx.set_radio(maxf(esplora.radio_lv, clampf(1.0 - (nearest - 4.0) / 22.0, 0.0, 1.0) if nearest < 26.0 else 0.0))
	sfx.set_heart(clampf((35.0 - hp) / 35.0, 0.0, 1.0))
	ui.radio_l.visible = nearest < 26.0 and fmod(anim, 0.6) < 0.4
	# oggetti
	for pk in pickups:
		var n: Node3D = pk["node"]
		if n == null or not is_instance_valid(n):
			continue
		n.rotation.y = anim * 1.5
		if Vector2(n.global_position.x - pp.x, n.global_position.z - pp.z).length() < 1.3:
			var used := true
			match pk["kind"]:
				"kit":
					if hp >= hp_max():
						used = false
					else:
						hp = minf(hp_max(), hp + 40.0)
						ui.toast("Kit di pronto soccorso: +40 salute")
				"finocchietto":
					if hp >= hp_max():
						used = false
					else:
						hp = minf(hp_max(), hp + 20.0)
						ui.toast("Finocchietto selvatico: +20 salute")
				"conchiglia":
					_add_super(SUPER_SHELL)
					ui.toast("Conchiglia: la chela vibra (+%d%% supercarica)" % int(SUPER_SHELL))
				"asso":
					has_ace = true
					ui.toast("L'Asso di Picche: nuovo trucco, Il mazzo che vola (R per sceglierlo)")
				"fucile":
					_unlock_claw(4)
				"proiettili":
					bullets = mini(30, bullets + 5)
					ui.toast("Proiettili: +5" + ("" if 4 in claw_unlocked else " (per il cecchino)"))
				"cartucce":
					shells = mini(24, shells + 4)
					ui.toast("Cartucce d'argento: +4" + ("" if 2 in claw_unlocked else " (per la doppietta)"))
				"bottiglia":
					bottles += 1
					ui.toast("Bottiglia vuota" + _craft_hint())
				"benzina":
					fuel += 1
					ui.toast("Tanica di benzina" + _craft_hint())
				_:
					var add := 3 if pk["idx"] >= 100 and pk["idx"] < 1000 else 5
					energy = mini(60, energy + add)
					pick_glow = 1.0
					ui.toast("Cella radioattiva: +%d bolle" % add)
			if used:
				sfx.play("pick")
				if pk["idx"] < 100 or pk["idx"] >= 1000:
					taken.append(pk["idx"])
				n.queue_free()
				pk["node"] = null
	pickups = pickups.filter(func(pk): return pk["node"] != null)
	# boss: barra della vita
	var boss := {}
	for q in zombies:
		if q["boss"] and not q["dead"]:
			boss = q
	ui.boss_box.visible = not boss.is_empty() and boss["seen"]
	if not boss.is_empty():
		ui.boss_name.text = String(Creatures.TYPES[boss["kind"]]["name"]).to_upper()
		ui.boss_bar.max_value = float(Creatures.TYPES[boss["kind"]]["hp"])
		ui.boss_bar.value = boss["hp"]
	# musica: suspense negli interni, boss quando combatte
	var inside := false
	for room in world.inter.get("rooms", []):
		if Geometry2D.is_point_in_polygon(Vector2(pp.x, pp.z), PackedVector2Array(room)):
			inside = true
	in_casa = inside
	sun.shadow_opacity = 1.0 if inside else _ombra_fuori()   # al chiuso il sole non passa dai muri
	sfx.set_place(inside, nearest, zone, dt)
	sfx.set_music(1.0 if inside else 0.0, 1.0 if ui.boss_box.visible else 0.0, dt)
	# obiettivi
	var explore_obj: bool = esplora.update(dt)
	if store.update(dt):
		pass
	elif explore_obj:
		pass   # Bosco del Circeo di notte: la missione dei fuochi tiene chiusa l'uscita
	elif world.has_exit:
		var exit2 := Vector2(world.exit_pos.x, world.exit_pos.z)
		var near_exit := Vector2(pp.x, pp.z).distance_to(exit2) < 90.0
		var clue_first: Array = esplora.clue_objective()
		if not clue_first.is_empty() and String(clue_first[0]).begins_with("Indizi"):
			_objective(String(clue_first[0]), clue_first[1])   # gli indizi del sigillo vengono prima del guardiano
		elif not boss.is_empty() and near_exit:
			if boss["kind"] == "signora":
				_objective("La strada è sbarrata. Cerca nella villa", Vector3(boss["body"].global_position))
			else:
				_objective("Abbatti " + String(Creatures.TYPES[boss["kind"]]["short"]), boss["body"].global_position)
		else:
			var clue: Array = esplora.clue_objective()   # Bella Farnia: prima gli indizi del primo sigillo
			if clue.is_empty():
				_objective("Strada per " + world.exit_label, world.exit_pos)
			else:
				_objective(String(clue[0]), clue[1])
		if Vector2(pp.x, pp.z).distance_to(exit2) < 5.0:
			if boss.is_empty():
				next_zone()
			elif lock_toast_t <= 0.0:
				lock_toast_t = 3.0
				ui.toast("Qualcosa sbarra la strada. Non puoi andartene finché è vivo.")
		lock_toast_t -= dt
	elif zone == "sabaudia":
		if finale == 0:
			var clue: Array = esplora.clue_objective()   # prima gli indizi del terzo sigillo
			if clue.is_empty():
				_objective("Raggiungi la Torre Civica", world.landmark_pos)
			else:
				_objective(String(clue[0]), clue[1])
			if Vector2(pp.x, pp.z).distance_to(Vector2(world.landmark_pos.x, world.landmark_pos.z)) < 22.0:
				_start_horde()
		elif finale == 1:
			var alive := 0
			for q in zombies:
				if not q["dead"] and q.get("horde", false):
					alive += 1
			ui.obj_l.text = "Sopravvivi all'orda nella piazza · ne restano %d" % alive
			obj_target = world.landmark_pos
			obj_way = obj_target
		elif finale == 2:
			ui.obj_l.text = "Abbatti Lino"
			obj_target = world.landmark_pos
			obj_way = obj_target


func _update_projs(dt: float) -> void:
	for pr in projs:
		pr["life"] -= dt
		var n: Node3D = pr["node"]
		var from := n.global_position
		var to: Vector3 = from + pr["vel"] * dt
		var hit := _ray(from, to, L_WORLD | L_ZOMBIE)
		if hit:
			pr["life"] = 0.0
			var col: Object = hit["collider"]
			if col.has_meta("relitto"):
				_break_relitto()
			elif col.has_meta("z"):
				var z: Dictionary = zombies[col.get_meta("z")]
				var w := _weak_hit(z, hit["position"])
				var head: bool = w > 0
				_damage(z, 62.0 if head else 25.0, head, w == 1)
			else:
				_burst(hit["position"] + hit["normal"] * 0.05, 14, Color(0.5, 1.4, 1.6), 3.0, 6.0, 0.4, 1)
				_burst(hit["position"] + hit["normal"] * 0.05, 18, Color(0.75, 0.85, 0.9), 4.5, 12.0, 0.6, 1)   # spruzzo d'acqua
		else:
			n.global_position = to
	for pr in projs:
		if pr["life"] <= 0.0:
			pr["node"].queue_free()
	projs = projs.filter(func(pr): return pr["life"] > 0.0)


## Attacchi speciali dei boss. true = il boss sta facendo una mossa speciale (non usare l'IA normale).
func _boss_special(z: Dictionary, to_p: Vector3, dist: float, dt: float) -> bool:
	var body: CharacterBody3D = z["body"]
	z["boss_t"] -= dt
	if z["special_t"] > 0.0:
		z["special_t"] -= dt
		match z["kind"]:
			"bufalaro":
				var mv: String = z.get("move", "")
				if mv == "wind":
					# scalpita prima della carica: si vede arrivare
					body.velocity = Vector3.ZERO
					if z["special_t"] <= 0.0:
						z["move"] = "charge"
						z["special_t"] = 1.3
						z["chg_hit"] = false
						body.velocity = to_p.normalized() * 10.0
						sfx.play("roar", -3.0, 1.2)
				elif mv == "charge":
					# carica a testa bassa: corregge un po' la mira all'inizio, poi va dritto
					if z["special_t"] > 0.95:
						body.velocity = body.velocity.lerp(to_p.normalized() * 10.0, minf(1.0, dt * 3.0))
					if dist < 2.4 and not z["chg_hit"]:
						z["chg_hit"] = true   # un controllo solo per carica: se un muro la ferma, la carica è spesa
						if _morso_libero(body):
							_hurt(22.0)
							player.velocity += to_p.normalized() * 9.0
				elif mv == "slam_wind":
					body.velocity = Vector3.ZERO
					if z["special_t"] <= 0.0:
						# colpo a terra: onda d'urto che non si schiva restando vicino
						z["move"] = ""
						sfx.play("explode", -4.0, 0.6)
						shake = maxf(shake, 0.7)
						_burst(body.global_position + Vector3(0, 0.2, 0), 40, Color(0.35, 0.3, 0.22), 6.0, 9.0, 0.8, 1)
						if dist < 7.0:
							_hurt(12.0)
							player.velocity += to_p.normalized() * 6.0
				return true
			"signora":
				# sparita nel buio: riappare alle spalle
				if z["special_t"] <= 0.0:
					_slime_pool(body.global_position)
					var behind := player.global_position + Basis(Vector3.UP, yaw).z * 3.0
					body.global_position = behind
					(z["rig"]["root"] as Node3D).visible = true
					sfx.play("roar", -6.0, 1.4)
					if randf() < 0.5:
						# lo sciame di mosche gli copre la faccia e spegne la torcia
						if flies_t <= 0.0:
							torch_was_on = flashlight.visible
						flies_t = 3.0
						flashlight.visible = false
						ui.toast("Le mosche ti coprono la torcia")
				body.velocity = Vector3.ZERO
				return true
		return false
	if z["boss_t"] > 0.0:
		return false
	z["boss_t"] = randf_range(4.0, 6.5)
	match z["kind"]:
		"bufalaro":
			# danni più piccoli ma regolari, annunciati; sotto metà vita attacca più spesso
			var rage: bool = z["hp"] < float(Creatures.TYPES["bufalaro"]["hp"]) * 0.5
			z["boss_t"] = randf_range(2.8, 4.0) if rage else randf_range(3.8, 5.2)
			if dist < 8.0:
				z["move"] = "slam_wind"
				z["special_t"] = 0.7
				sfx.play("hit", -2.0, 0.5)
				_burst(body.global_position + Vector3(0, 0.1, 0), 12, Color(0.35, 0.3, 0.22), 2.0, 6.0, 0.6, 1)
				return true
			elif dist < 24.0:
				z["move"] = "wind"
				z["special_t"] = 0.5
				sfx.play("roar", -8.0, 0.7)
				return true
		"signora":
			z["special_t"] = 1.6
			(z["rig"]["root"] as Node3D).visible = false
			sfx.play("snap", -4.0, 0.5)
			return true
		"campanaro":
			# rintocco: richiama altri morti
			sfx.play("big_snap", -2.0, 0.4)
			shake = 0.9
			var hungry: bool = z["hp"] < float(Creatures.TYPES["campanaro"]["hp"]) * 0.5
			if hungry:
				# il Divoratore di Mondi: la bocca della campana aspira Aniele e divora un morto vicino per curarsi
				if dist < 16.0:
					player.velocity -= to_p.normalized() * 4.0   # aspira, ma lascia il tempo di scappare
					if dist < 9.0:
						_hurt(6.0)
				z["feed"] = not z.get("feed", false)   # mangia solo a un rintocco su due
				for q in (zombies if z["feed"] else []):
					if not q["dead"] and not q["boss"] and (q["body"] as Node3D).global_position.distance_to(body.global_position) < 7.0:
						_burst((q["body"] as Node3D).global_position + Vector3(0, 1.0, 0), 30, Color(0.45, 0.02, 0.02), 4.0, 6.0, 0.7, 1)
						_kill(q, false, true)
						z["hp"] = minf(float(Creatures.TYPES["campanaro"]["hp"]), z["hp"] + 40.0)
						ui.toast("Lino divora un morto")
						break
			elif dist < 9.0:
				# l'onda del rintocco ferisce e spinge via chi è vicino
				_hurt(10.0)
				player.velocity += to_p.normalized() * 7.0
			var alive := 0
			for q in zombies:
				if not q["dead"]:
					alive += 1
			if alive < 12:
				for k in 2:
					var a := randf() * TAU
					var q := _make_zombie(["contadino", "corridore"][k], body.global_position + Vector3(cos(a), 0, sin(a)) * 12.0, 600 + zombies.size())
					q["state"] = "chase"
	return false


func _sees(body: Node3D) -> bool:
	var hit := _ray(body.global_position + Vector3(0, 1.6, 0), cam.global_position, L_WORLD)
	return hit.is_empty()


## Il morso e la carica non passano muri, porte chiuse (L_WORLD) e muretti dei lotti (16, che altrimenti
## fermano solo chi cammina). Raggio fra i petti a 1 m da terra, sotto il colmo dei muretti (1,3 m);
## si lancia solo nel fotogramma del colpo.
func _morso_libero(body: Node3D) -> bool:
	var h := Vector3(0, 1.0, 0)
	return _ray(body.global_position + h, player.global_position + h, L_WORLD | 16).is_empty()


func _start_horde() -> void:
	finale = 1
	ui.area("Piazza del Comune", "Sono troppi")
	sfx.play("big_snap", -10.0)
	var kinds := ["contadino", "contadino", "corridore", "annegato", "contadino", "corridore", "contadino", "annegato", "contadino", "corridore"]
	for i in kinds.size():
		var a := TAU * i / kinds.size() + randf() * 0.3
		var p: Vector3 = _free_around(world.landmark_pos, a, 22.0, 34.0)
		var z := _make_zombie(kinds[i], p, 500 + i)
		z["state"] = "chase"
		z["horde"] = true
	save_game(false)


func _update_visuals(dt: float) -> void:
	_update_interact(dt)
	var lit := []
	for pr in projs:
		lit.append(pr["node"].global_position)
	for i in proj_lights.size():
		var l: OmniLight3D = proj_lights[i]
		if i < lit.size():
			l.global_position = lit[i]
			l.light_energy = 2.0
		else:
			l.light_energy = 0.0
	claw_light.light_energy = ((0.5 if energy > 0 else 0.1) + flash_f * 4.0) if has_claw and phase != "cut" else 0.0
	vm.animate(dt, {"syr_t": super_t, "cards": cards_out, "cast_t": cast_t, "bottle_t": bottle_t, "anim": anim, "bob_t": bob_t, "move_amt": move_amt, "sway": sway, "sprint": sprint, "punch_t": punch_t, "fire_t": fire_t, "inspect_t": inspect_t,
		"has_claw": has_claw, "claw_in": claw_in, "right_on": right_on, "energy": float(energy), "pick_glow": pick_glow, "mouse_vx": mouse_vx, "kick": kick, "bolt_t": bolt_t, "scope": scope_a, "scream_t": scream_t, "reload_t": reload_t if claw_mode == 2 else 0.0,
		"dim": 0.6 if phase == "cut" and cut_t > CUT_UNDER else 1.0, "playing": phase == "play"})
	kick = false
	if vm.twitching():
		sfx.play("click", -14.0)
	ui.hp_bar.max_value = hp_max()
	ui.set_status(hp)
	ui.magic_l.visible = magic_on and phase == "play"
	ui.magic_bar.visible = magic_on and phase == "play"
	if magic_on:
		ui.magic_l.text = ("%s   [clic · rotella cambia · Z via]" % TRICKS[trick][0]) if cards_out else "Carte in tasca   [Z]"
		ui.magic_bar.value = focus
	ui.super_bar.value = supercharge
	var full := supercharge >= 100.0
	ui.super_l.text = ("SUPERCARICA PRONTA · R" if full else "SUPERCARICA %d%%" % int(supercharge))
	ui.super_l.modulate.a = (0.55 + 0.45 * sin(anim * 8.0)) if full else 0.8
	ui.ammo_title.text = CLAW_NAMES[claw_mode]
	match claw_mode:
		2: ui.ammo_l.text = "%d · %d" % [in_barrel if reload_t <= 0.0 else 0, shells]
		3: ui.ammo_l.text = "%d" % (fuel + (1 if flame_left > 0.0 else 0))
		4: ui.ammo_l.text = str(bullets)
		_: ui.ammo_l.text = str(energy)
	ui.molo_l.text = ("MOLOTOV %d" % molotovs if molotovs > 0 else "") + ("   [G]" if molotovs > 0 else "") + ("\nbottiglie %d · benzina %d" % [bottles, fuel] if bottles + fuel > 0 else "")
	ui.tick(dt, phase == "play")
	ui.post.set_shader_parameter("hurt", maxf(hurt_f, clampf((30.0 - hp) / 30.0, 0.0, 1.0) * (0.35 + 0.15 * sin(anim * 6.0)) if phase == "play" else 0.0))
	ui.post.set_shader_parameter("flash", flash_f * (1.0 if phase == "cut" else 0.06))
	if phase == "menu" or phase == "intro":
		ui.obj_l.visible = phase == "intro"
	else:
		ui.obj_l.visible = phase == "play"


# ================================================================== filmato

func start_cut() -> void:
	phase = "cut"
	if not ghost.is_empty():
		ghost["node"].queue_free()
		ghost = {}
	sfx.set_radio(0.0)
	sfx.set_heart(0.0)
	ui.caption("")
	cut_t = 0.0
	cut_stage = 0
	ui.cinema(true)
	ui.caption("")
	ui.hud.visible = false
	sfx.play("splash")
	save_game(false)


## Filmato del lago (storia.md NAR-03), circa 55 s. Tempi in secondi dall'ingresso in acqua (u).
## [u, chi parla ("" = didascalia), battuta, furia del gambero 0..1]
const CUT_UNDER := 2.6
const CUT_LINES := [   # il lago è un FALSO RICORDO (storia.md NAR-03): Aniele ha la chela da prima, qui riceve la sua storia
	[0.4, "", "Aniele scivola nel lago. Sott'acqua, il lago gli mostra un ricordo che non ha mai vissuto.", 0.0],
	[4.4, "", "Nel ricordo ha ancora due mani. Sul fondo: un trattore rovesciato, una bicicletta, ossa.", 0.0],
	[8.2, "", "Nel buio, qualcosa ticchetta. Tic. Tac. Sempre più veloce.", 0.2],
	[11.4, "", "Due occhi rossi. Poi altri tre, gialli, in mezzo alla fronte.", 0.5],
	[14.6, "GAMBERO", "«Tic-tic-TAC! Il pescatore! Sei tornato!»", 0.9],
	[17.6, "ANIELE", "«Io qui non ci sono mai stato.»", 0.3],
	[19.8, "GAMBERO", "«Ma certo che ci sei stato! È qui che ti ho preso la mano. Non te lo ricordi? Te lo faccio ricordare IO!»", 0.9],
	[24.4, "ANIELE", "«Che cosa sei?»", 0.3],
	[26.4, "GAMBERO", "«Il cane da guardia del lago! Quello che sta SOTTO! E tu sei quello che ha toccato il papiro. Ih-ih-ih!»", 1.0],
	[30.8, "GAMBERO", "«Una mano per un papiro, Aniele. È il prezzo. Lo paghi adesso, o lo paghi PRIMA!»", 1.0],
	[34.8, "ANIELE", "«Vieni a prendertela.»", 0.6],
	[36.6, "GAMBERO", "«CON PIACEEEERE!»", 1.0],
	[37.8, "", "La bolla di cavitazione esplode. Gli porta via la mano destra.", 1.0],
	[39.6, "", "Il sangue sale verso la luce. Il gambero ride, e si avvicina per finirlo.", 0.7],
	[41.6, "", "Ma Aniele non ci sta.", 0.7],
	[42.6, "", "Con la sinistra gli strappa la chela. Il gambero si spezza, e la testa ride ancora mentre affonda.", 0.0],
	[45.6, "", "La chela del gambero cerca il moncherino e ci si innesta. Beve la luce verde, e diventa sua.", 0.0],
	[48.4, "", "Una voce distorta, da nessuna parte: «Ti ho dato una storia per la tua ferita.»", 0.0],
	[51.2, "", "Il lago lo risputa sulla riva. La chela c'è, come c'era già prima. Ma adesso ha un'origine.", 0.0],
]
const CUT_ATTACK := 37.6   # lo sparo del gambero
const CUT_HEAD := 42.4     # la testa staccata
const CUT_ABSORB := 45.8   # la chela vola verso Aniele
const CUT_ATTACH := 47.0   # la chela di Aniele la beve
const CUT_VOICE := 48.4
const CUT_TITLE := 55.0
const CUT_END := 58.5


func _enter_under() -> void:
	if shrimp.has("g") and is_instance_valid(shrimp["g"]):
		shrimp["g"].queue_free()
	shrimp = Creatures.build_shrimp()
	Creatures.set_layers(shrimp["g"], 2)
	under.add_child(shrimp["g"])
	shrimp["g"].position = Vector3(-0.05, 0.12, -16.0)
	shrimp["g"].scale = Vector3.ONE * 1.25
	var key := OmniLight3D.new()   # luce verde-oro sul muso, per leggere corazza e occhi
	key.light_cull_mask = 2
	key.light_color = Color(0.9, 1.0, 0.7)
	key.light_energy = 1.6
	key.omni_range = 4.0
	key.position = Vector3(0.6, 1.2, 1.4)
	shrimp["g"].add_child(key)
	ucam.position = Vector3(0, 2.2, 0)
	ucam.rotation = Vector3(-0.5, 0, 0)
	ucam.current = true
	ui.post.set_shader_parameter("under", 1.0)
	cut_said = []


func _skip_cut() -> void:
	if cut_t < CUT_UNDER + CUT_TITLE:
		if cut_stage < 2:
			_enter_under()
		cut_t = CUT_UNDER + CUT_TITLE
		cut_stage = 10
		right_on = false
		has_claw = true
		claw_in = 1.0
		if mouth_bub:
			mouth_bub.emitting = false
		ui.caption("")
		ui.show_title(true)
		sfx.play("attach")
	else:
		_end_cut()


func _end_cut() -> void:
	if shrimp.has("g") and is_instance_valid(shrimp["g"]):
		shrimp["g"].queue_free()
	if shrimp.has("head") and is_instance_valid(shrimp["head"]):
		shrimp["head"].queue_free()
	if shrimp.has("big") and is_instance_valid(shrimp["big"]["g"]):
		shrimp["big"]["g"].queue_free()
	if bubble and is_instance_valid(bubble):
		bubble.queue_free()
	if mouth_bub:
		mouth_bub.emitting = false
	shrimp = {}
	ui.post.set_shader_parameter("under", 0.0)
	ui.show_title(false)
	ui.cinema(false)
	ui.caption("")
	cam.rotation = Vector3.ZERO
	cam.position.y = EYE
	start_zone("bella_farnia", true)


func _update_cut(dt: float) -> void:
	cut_t += dt
	punch_t += dt
	var t := cut_t
	# --- la caduta: si sporge, scivola, l'acqua verde arriva in faccia
	if t < CUT_UNDER:
		var slip := clampf((t - 0.5) / 1.2, 0.0, 1.0)
		pitch = lerpf(-0.3, -1.25, slip * slip)
		cam.position.y = EYE - slip * 1.5
		cam.rotation = Vector3(pitch, 0, sin(t * 2.0) * 0.08 + slip * 0.45)
		if t > 1.25 and cut_stage == 0:
			cut_stage = 1
			flash_f = 0.8
			sfx.play("splash")
			shake = 0.5
		ui.post.set_shader_parameter("under", clampf((t - 1.3) / 1.0, 0.0, 1.0))
		return
	if cut_stage < 2:
		cut_stage = 2
		_enter_under()
		flash_f = 0.9
		has_claw = false   # nel ricordo ha ancora due mani
		right_on = true
		claw_in = 0.0
	var u := t - CUT_UNDER
	# --- didascalie e dialogo
	var fury := 0.2
	var talking := false
	var speaker := ""
	for i in CUT_LINES.size():
		var ln: Array = CUT_LINES[i]
		if u >= float(ln[0]):
			fury = float(ln[3])
			speaker = String(ln[1])
			if not (i in cut_said):
				cut_said.append(i)
				var txt := String(ln[2]) if String(ln[1]) == "" else "%s:  %s" % [ln[1], ln[2]]
				ui.caption(txt)
				if speaker == "GAMBERO":
					sfx.play("growl", -4.0, randf_range(1.5, 1.8))   # voce stridula e gorgogliante
					for k in 4:
						get_tree().create_timer(0.15 * k + 0.1).timeout.connect(func(): sfx.play("snap", -10.0, randf_range(1.6, 2.2)))
				elif speaker == "ANIELE":
					sfx.play("bolla", -10.0, 0.6)
	talking = speaker == "GAMBERO" and u < CUT_ATTACK
	if mouth_bub:
		mouth_bub.emitting = u < 6.0 or (speaker == "ANIELE" and u < CUT_ATTACK)
	# --- il ticchettio nel buio, sempre più fitto
	if u > 8.0 and u < 14.5:
		var rate := lerpf(0.6, 0.12, clampf((u - 8.0) / 6.0, 0.0, 1.0))
		if fmod(u, rate) < dt:
			sfx.play("snap", -14.0 + (u - 8.0), randf_range(1.8, 2.4))
	# --- luci: si abbassano quando arrivano gli occhi, risalgono quando il gambero è davanti
	var dim := 1.0
	if u > 7.0 and u < 11.0:
		dim = lerpf(1.0, 0.25, (u - 7.0) / 4.0)
	elif u >= 11.0 and u < 14.0:
		dim = lerpf(0.25, 0.8, (u - 11.0) / 3.0)
	elif u >= 14.0:
		dim = 0.8
	ucam.environment.fog_density = lerpf(0.18, 0.1, clampf((u - 11.0) / 3.0, 0.0, 1.0))
	if under_lights.size() >= 2:
		(under_lights[0] as DirectionalLight3D).light_energy = 0.9 * dim
		(under_lights[1] as OmniLight3D).light_energy = 2.0 * dim
	for k in under_weeds.size():
		(under_weeds[k] as Node3D).rotation.z = sin(u * 0.9 + k * 0.7) * 0.18
	# --- camera: scende guardando il fondo, poi davanti; piccole spinte sulle battute del gambero
	var sink := clampf(u / 7.0, 0.0, 1.0)
	var se := sink * sink * (3.0 - 2.0 * sink)
	ucam.position = Vector3(sin(u * 0.7) * 0.05, lerpf(2.2, 0.0, se) + sin(u * 1.1) * 0.04, 0)
	ucam.rotation = Vector3(lerpf(-0.5, 0.0, se) + sin(u * 0.5) * 0.03, sin(u * 0.4) * 0.05, sin(u * 0.6) * 0.03 + (1.0 - se) * 0.15)
	ucam.fov = 70.0 - (6.0 if talking else 0.0) * clampf(fmod(u, 4.0) / 2.0, 0.0, 1.0)
	# --- il gambero
	var sh := shrimp
	if sh.has("g") and is_instance_valid(sh["g"]):
		var g: Node3D = sh["g"]
		if not sh.get("dead", false):
			Creatures.animate_shrimp(sh, u, fury, talking)
		var appr := clampf((u - 11.0) / 3.0, 0.0, 1.0)
		var ez := appr * appr * (3.0 - 2.0 * appr)
		if not sh.get("flying", false) and u < CUT_HEAD:
			var jit := Vector3(sin(u * 13.0), sin(u * 11.0), 0) * 0.03 * fury
			g.position = Vector3(0.35 + sin(u * 0.6) * 0.12, 0.42 + sin(u * 2.0) * 0.06, lerpf(-16.0, -3.3, ez)) + jit
			g.rotation.y = PI - 0.75 + sin(u * 0.5) * 0.1   # di tre quarti: si vedono corazza, zampe e coda
			if u > CUT_ATTACK - 1.0 and u < CUT_ATTACK:
				g.position.z = lerpf(-3.8, -2.6, (u - CUT_ATTACK + 1.0))   # carica
		# la chela grande schiocca mentre urla
		var big_d: Node3D = sh["big"]["dactyl"]
		if talking:
			big_d.rotation.x = maxf(0.0, sin(u * 7.0)) * 0.6
		else:
			big_d.rotation.x = 0.0
		var op := sin((u - CUT_ATTACK) / 0.45 * PI) if u > CUT_ATTACK and u < CUT_ATTACK + 0.45 else 0.0
		if op > 0.0:
			big_d.rotation.x = op * 0.8
		(sh["big"]["carpus"] as Node3D).rotation.y = sin(u * 1.5) * 0.15
	# --- lo sparo
	if u > CUT_ATTACK + 0.3 and cut_stage < 3:
		cut_stage = 3
		flash_f = 1.2
		sfx.play("big_snap")
		bubble = MeshInstance3D.new()
		var sm := SphereMesh.new()
		bubble.mesh = sm
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.albedo_color = Color(0.85, 1.0, 0.95, 0.7)
		bubble.material_override = bm
		bubble.layers = 2
		under.add_child(bubble)
		bubble.position = Vector3(0.35, -0.25, -1.4)
		_burst(under.global_position + Vector3(0.3, -0.1, -1.6), 35, Color(0.6, 0.02, 0.02), 1.6, 1.0, 0.9, 2)
		hurt_f = 1.0
		right_on = false   # la mano destra non c'è più
	if bubble and is_instance_valid(bubble):
		var k := u - CUT_ATTACK - 0.3
		bubble.scale = Vector3.ONE * (0.05 + k * 1.6)
		(bubble.material_override as StandardMaterial3D).albedo_color.a = maxf(0.0, 0.7 - k * 0.7)
	var shk := (CUT_ATTACK + 1.8 - u) * 0.04 if u > CUT_ATTACK + 0.3 and u < CUT_ATTACK + 1.8 else 0.0
	ucam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shk
	# la chela sanguina (la chela resta: il sogno non gliela toglie mai)
	if u > 39.6 and cut_stage < 4:
		cut_stage = 4
		flash_f = 0.6
		hurt_f = 0.8
		_burst(under.global_position + Vector3(0.3, -0.2, -1.2), 25, Color(0.7, 0.02, 0.02), 0.8, 0.3, 1.4, 2)
	if u > 41.9 and cut_stage < 5:
		cut_stage = 5
		punch_t = 0.0
		sfx.play("punch")
	if u > CUT_HEAD and cut_stage < 6 and sh.has("head"):
		cut_stage = 6
		sh["dead"] = true
		sfx.play("headshot")
		sfx.play("growl", -6.0, 2.2)   # la testa ride ancora
		var hd: Node3D = sh["head"]
		var wp := hd.global_position
		hd.get_parent().remove_child(hd)
		under.add_child(hd)
		hd.global_position = wp
		head_vel = Vector3(-1.2, 1.4, -1.5)
		_burst(wp, 90, Color(0.5, 1.2, 0.3), 2.2, 0.6, 1.4, 2)
	if head_vel != Vector3.ZERO and sh.has("head") and is_instance_valid(sh["head"]):
		var hd2: Node3D = sh["head"]
		hd2.global_position += head_vel * dt
		head_vel.y -= dt * 0.8
		hd2.rotation += Vector3(4, 0, 3) * dt
		for mj in sh["mouth"]:   # le mandibole continuano a masticare
			(mj as Node3D).rotation.z = sin(u * 20.0) * 0.4
	if sh.get("dead", false) and sh.has("g") and is_instance_valid(sh["g"]):
		(sh["g"] as Node3D).position.y -= dt * 0.25
		(sh["g"] as Node3D).rotation.z += dt * 0.3
	# --- la chela del gambero vola verso Aniele e lui la beve
	if u > CUT_ABSORB and cut_stage < 8 and sh.has("big"):
		cut_stage = 7
		var k2 := clampf((u - CUT_ABSORB) / (CUT_ATTACH - CUT_ABSORB), 0.0, 1.0)
		var bg: Node3D = sh["big"]["g"]
		if not sh.get("flying", false):
			sh["flying"] = true
			var wp2 := bg.global_position
			bg.get_parent().remove_child(bg)
			under.add_child(bg)
			bg.global_position = wp2
			bg.rotation.y = PI
			sh["from"] = bg.position
		bg.position = (sh["from"] as Vector3).lerp(Vector3(0.35, -0.4, -0.25), k2 * k2)
		bg.scale = Vector3.ONE * 2.6 * (1.0 - k2 * 0.75)
	if u > CUT_ATTACH and cut_stage < 8:
		cut_stage = 8
		has_claw = true
		sfx.play("attach")
		if sh.has("big") and is_instance_valid(sh["big"]["g"]):
			sh["big"]["g"].visible = false
		_burst(under.global_position + Vector3(0.3, -0.3, -0.5), 60, Color(0.6, 1.4, 0.4), 1.5, -0.5, 1.0, 2)
	if has_claw:
		claw_in = minf(1.0, claw_in + dt * 1.6)
	if u > CUT_VOICE and cut_stage < 9:
		cut_stage = 9
		flash_f = 1.4
		sfx.play("big_snap")
	if u > CUT_TITLE and cut_stage < 10:
		cut_stage = 10
		ui.caption("")
		ui.show_title(true)
	if u > CUT_END:
		_end_cut()


# ================================================================== interazione con l'ambiente

func _update_interact(dt: float) -> void:
	# lampade degli interni che sfarfallano
	for l in world.inter.get("lights", []):
		var base: float = l.get_meta("base")
		l.light_energy = base * (0.15 if randf() < 0.03 else 1.0) * (0.9 + 0.1 * sin(anim * 13.0 + l.position.x))
	looking = {}
	ui.prompt_l.text = ""
	if phase != "play" and phase != "intro":
		return
	var from := cam.global_position
	var hit := _ray(from, from - cam.global_transform.basis.z * 2.4, L_WORLD | L_INTERACT)
	if hit.is_empty() or not hit["collider"].has_meta("inter"):
		return
	looking = hit["collider"].get_meta("inter")
	match looking["kind"]:
		"door":
			ui.prompt_l.text = "E — " + ("Chiudi la porta" if looking["open"] else "Apri la porta")
		"container":
			ui.prompt_l.text = "%s — vuoto" % looking["name"] if looking["done"] else "E — Cerca: %s" % looking["name"]
		"note":
			ui.prompt_l.text = "E — Leggi: " + String(looking["title"])
		"fire":
			ui.prompt_l.text = esplora.prompt(looking)
		"npc", "pick":
			ui.prompt_l.text = store.prompt(looking)


func _interact() -> void:
	if looking.is_empty():
		return
	var it := looking
	match it["kind"]:
		"npc", "pick":
			store.interact(it)
		"door":
			if not it["open"] and it["key"] != "" and not (it["key"] in keys_held):
				sfx.play("locked")
				ui.toast(it["locked_msg"])
				return
			if it["key"] != "" and not it["open"] and not (it["id"] in done):
				ui.toast("Hai usato la chiave della villa")
			_set_door(it, not it["open"], true)
		"container":
			if it["done"]:
				return
			it["done"] = true
			done.append(it["id"])
			sfx.play("search")
			var found := []
			for item in it["loot"]:
				var s := String(item)
				if s.ends_with("chiave_villa"):
					keys_held.append(s)
					found.append("la chiave della villa")
				elif s == "cella":
					energy = mini(60, energy + 5)
					pick_glow = 1.0
					found.append("una cella (+5 bolle)")
				elif s == "kit":
					hp = minf(hp_max(), hp + 40.0)
					found.append("un kit di pronto soccorso (+40)")
				elif s == "finocchietto":
					hp = minf(hp_max(), hp + 20.0)
					found.append("del finocchietto selvatico (+20)")
				elif s == "bottiglia":
					bottles += 1
					found.append("una bottiglia vuota")
				elif s == "cartucce":
					shells = mini(24, shells + 4)
					found.append("4 cartucce d'argento")
				elif s == "benzina":
					fuel += 1
					found.append("un po' di benzina")
			ui.toast(("Hai trovato " + ", ".join(found) + _craft_hint()) if found.size() > 0 else "Niente di utile")
		"note":
			it["done"] = true
			resume_to = phase
			phase = "read"
			_capture(false)
			sfx.play("search", -6.0)
			ui.show_menu({"eyebrow": String(World.ZONES[zone]["name"]) + " · appunto", "title": String(it["title"]), "text": String(it["text"]), "buttons": [["Chiudi", true, _close_note]]})
			if not (String(it["id"]) in done):
				done.append(String(it["id"]))
			if it.has("on_read"):
				(it["on_read"] as Callable).call()
		"fire":
			esplora.interact(it)


func _close_note() -> void:
	if phase != "read":
		return
	phase = resume_to
	ui.hide_menu()
	_capture(true)


func _set_door(it: Dictionary, open: bool, sound: bool) -> void:
	it["open"] = open
	var hinge: Node3D = it["hinge"]
	var base: float = it.get("yaw0", hinge.rotation.y)
	it["yaw0"] = base
	var tw := create_tween()
	tw.tween_property(hinge, "rotation:y", base - (1.65 if open else 0.0), 0.6 if sound else 0.0)
	(it["body"] as StaticBody3D).collision_layer = L_INTERACT if open else (L_WORLD | L_INTERACT)
	if open and not (it["id"] in done):
		done.append(it["id"])
	elif not open:
		done.erase(it["id"])
	if sound:
		sfx.play("door", -4.0, randf_range(0.9, 1.1))


# ================================================================== mappa (pausa)

func _draw_map() -> void:
	var c: Control = ui.map_ctrl
	var S: float = c.size.x
	var h: float = world.half
	var to := func(x: float, z: float) -> Vector2: return Vector2((x + h) / (2.0 * h) * S, (z + h) / (2.0 * h) * S)
	c.draw_rect(Rect2(Vector2.ZERO, Vector2(S, S)), Color(0.09, 0.11, 0.09, 0.95))
	for wp in world.data["water"]:
		var poly := PackedVector2Array()
		for p in wp:
			poly.append(to.call(p[0], p[1]))
		if poly.size() >= 3:
			_poly(c, poly, Color(0.15, 0.35, 0.3))
	if world.lake_r > 0.0:
		c.draw_circle(to.call(world.lake_c.x, world.lake_c.y), world.lake_r / (2.0 * h) * S, Color(0.2, 0.6, 0.3))
	for r in world.data["roads"]:
		var line := PackedVector2Array()
		for p in r["p"]:
			line.append(to.call(p[0], p[1]))
		c.draw_polyline(line, Color(0.42, 0.42, 0.38) if r["paved"] else Color(0.3, 0.3, 0.26), maxf(1.0, float(r["w"]) / (2.0 * h) * S))
	for b in world.data["buildings"]:
		var poly := PackedVector2Array()
		for p in b["p"]:
			poly.append(to.call(p[0], p[1]))
		if poly.size() >= 3 and Geometry2D.triangulate_polygon(poly).size() > 0:
			_poly(c, poly, Color(0.3, 0.29, 0.26))
	for room in world.inter.get("rooms", []):
		var poly := PackedVector2Array()
		for p in room:
			poly.append(to.call(p.x, p.y))
		_poly(c, poly, Color(0.75, 0.55, 0.2))
	var f: Font = ui.f_mono
	if world.has_exit:
		var e: Vector2 = to.call(world.exit_pos.x, world.exit_pos.z)
		c.draw_circle(e, 7.0, Color(0.5, 0.95, 0.4))
		c.draw_string(f, e + Vector2(10, 5), world.exit_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.7, 1, 0.6))
	if world.landmark_name != "":
		var lm: Vector2 = to.call(world.landmark_pos.x, world.landmark_pos.z)
		c.draw_circle(lm, 7.0, Color(0.95, 0.6, 0.3))
		c.draw_string(f, lm + Vector2(10, 5), world.landmark_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.8, 0.6))
	for z in zombies:
		if z["boss"] and not z["dead"] and z["seen"]:
			var bp: Vector2 = to.call(z["body"].global_position.x, z["body"].global_position.z)
			c.draw_circle(bp, 6.0, Color(0.9, 0.15, 0.1))
	var pp: Vector2 = to.call(player.global_position.x, player.global_position.z)
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var side := Vector2(-fwd.y, fwd.x)
	c.draw_colored_polygon(PackedVector2Array([pp + fwd * 11.0, pp - fwd * 6.0 + side * 6.0, pp - fwd * 6.0 - side * 6.0]), Color(1, 1, 1))
	c.draw_string(f, Vector2(10, 20), "%s — sei qui ▲" % String(World.ZONES[zone]["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.9, 0.9, 0.85))
	c.draw_string(f, Vector2(10, S - 10), "■ case visitabili   ● uscita   ● boss", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.7, 0.7, 0.65))


## Punto davanti alla Torre Civica, dal lato del giocatore (fuori dall'edificio).
## Disegna un poligono della mappa; salta quelli degeneri (OSM ne ha qualcuno che non si triangola).
func _poly(c: Control, poly: PackedVector2Array, col: Color) -> void:
	if Geometry2D.triangulate_polygon(poly).size() > 0:
		c.draw_colored_polygon(poly, col)


func _tower_front() -> Vector3:
	var d: Vector3 = player.global_position - world.landmark_pos
	d.y = 0.0
	return _free_around(world.landmark_pos, atan2(d.z, d.x) if d.length() > 0.1 else -PI / 2.0, 14.0, 14.0)


## Un punto a r0..r1 metri da c, il più vicino possibile all'angolo a, fuori dagli edifici (l'orda e Lino non nascono nei muri).
func _free_around(c: Vector3, a: float, r0: float, r1: float) -> Vector3:
	var p := c
	for k in 48:
		var b := a + float((k + 1) / 2) * (0.262 if k % 2 == 0 else -0.262)
		p = c + Vector3(cos(b), 0, sin(b)) * (randf_range(r0, r1) + float(k / 24) * 6.0)
		if not world.in_building(Vector2(p.x, p.z), 0.9):
			return p
	return p

# ================================================================== molotov

func _craft_hint() -> String:
	return " · premi C per una molotov" if bottles > 0 and fuel > 0 and molotovs < 3 else ""


func craft_molotov() -> void:
	if molotovs >= 3:
		ui.toast("Porti già 3 molotov")
	elif bottles <= 0 or fuel <= 0:
		ui.toast("Per una molotov servono una bottiglia e della benzina")
	else:
		bottles -= 1
		fuel -= 1
		molotovs += 1
		sfx.play("search", -4.0, 1.3)
		ui.toast("Molotov pronta (%d) · G per lanciarla" % molotovs)


func _bottle_mesh() -> CylinderMesh:
	var b := CylinderMesh.new()
	b.top_radius = 0.025
	b.bottom_radius = 0.05
	b.height = 0.3
	b.radial_segments = 8
	b.rings = 1
	return b


func _can_mesh() -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(0.22, 0.3, 0.12)
	return b


func throw_molotov() -> void:
	if throw_cd > 0.0:
		return
	if molotovs <= 0:
		ui.toast("Nessuna molotov" + (_craft_hint() if _craft_hint() != "" else " · servono bottiglia e benzina"))
		return
	molotovs -= 1
	throw_cd = 0.8
	punch_t = 0.0   # gesto del braccio
	sfx.play("punch", -6.0, 1.4)
	var b := cam.global_transform.basis
	var n := Node3D.new()
	_mesh(n, _bottle_mesh(), Gen.mat(Color(0.25, 0.42, 0.3), 0.15, 0.1), Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
	var rag := SphereMesh.new()
	rag.radius = 0.05
	rag.height = 0.1
	_mesh(n, rag, Gen.glow(Color(1.0, 0.5, 0.1), 3.0), Vector3(0, 0, -0.18))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 1.2
	l.omni_range = 4.0
	n.add_child(l)
	add_child(n)
	n.global_position = cam.global_position - b.z * 0.6 + b.x * 0.2
	n.global_basis = b
	flying.append({"node": n, "vel": -b.z * 15.0 + Vector3.UP * 4.0 + player.velocity * 0.5})


func _ignite(pos: Vector3) -> void:
	sfx.play("molotov", 0.0 if pos.distance_to(player.global_position) < 25.0 else -10.0, randf_range(0.9, 1.1))
	_burst(pos + Vector3(0, 0.3, 0), 30, Color(0.4, 0.6, 0.5), 4.0, 9.0, 0.5, 1)   # vetri
	shake = maxf(shake, 0.25 if pos.distance_to(player.global_position) < 15.0 else 0.0)
	var n := Node3D.new()
	add_child(n)
	n.global_position = Vector3(pos.x, maxf(pos.y - 0.2, 0.0), pos.z)
	_ensure_fire_mesh()
	n.add_child(_flames(2.6, 70))
	var scorch := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 2.8
	sm.bottom_radius = 2.8
	sm.height = 0.01
	scorch.mesh = sm
	scorch.material_override = Gen.mat(Color(0.04, 0.03, 0.02), 0.95)
	scorch.position.y = 0.02
	n.add_child(scorch)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.15)
	l.light_energy = 3.0
	l.omni_range = 11.0
	l.position.y = 1.2
	n.add_child(l)
	var a := AudioStreamPlayer3D.new()
	a.stream = sfx.streams["fire"]
	a.unit_size = 5.0
	a.volume_db = -2.0
	n.add_child(a)
	a.play()
	fires.append({"node": n, "pos": n.global_position, "t": 8.0, "light": l})


func _ensure_fire_mesh() -> void:
	if fire_mesh != null:
		return
	fire_mesh = QuadMesh.new()
	fire_mesh.size = Vector2(0.9, 1.2)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.disable_fog = true
	m.vertex_color_use_as_albedo = true
	# macchia morbida calcolata subito (una GradientTexture2D si genera in differita
	# e nei primi fotogrammi le fiamme uscivano nere)
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0)))
	m.albedo_texture = ImageTexture.create_from_image(img)
	fire_mesh.material = m


func _flames(radius: float, amount: int) -> CPUParticles3D:
	_ensure_fire_mesh()
	var p := CPUParticles3D.new()
	p.mesh = fire_mesh
	p.amount = maxi(10, amount / 2) if quality == 0 else amount
	p.lifetime = 0.8
	p.preprocess = 0.8   # si mostrano già "accese": nei primi istanti comparivano con un alone nero
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(radius, 0.1 if radius > 1.0 else radius, radius)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, 2.5, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.8
	var g := Gradient.new()
	g.set_color(0, Color(1.6, 0.9, 0.3, 0.9))
	g.add_point(0.3, Color(1.4, 0.38, 0.04, 0.8))
	g.add_point(0.7, Color(0.5, 0.08, 0.02, 0.5))
	g.set_color(g.get_point_count() - 1, Color(0.08, 0.06, 0.05, 0.0))
	p.color_ramp = g
	p.position.y = 0.3
	return p


## Colori del fuoco vivo: sempre accesi, svaniscono senza diventare fumo scuro.
func _jet_ramp() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.62, 0.16, 0.85))
	g.set_color(1, Color(0.7, 0.12, 0.02, 0.0))
	g.add_point(0.45, Color(0.95, 0.32, 0.04, 0.6))
	return g


func _set_burning(z: Dictionary) -> void:
	if z["dead"]:
		return
	z["burn_t"] = 5.0
	if not z.has("flame") or not is_instance_valid(z["flame"]):
		# nel mondo, non figlie del corpo (lì venivano nere): seguono lo zombie in _update_molotov
		var f := _flames(0.35, 24)
		f.gravity = Vector3(0, 4.0, 0)
		f.local_coords = false
		f.color_ramp = _jet_ramp()
		add_child(f)
		f.global_position = (z["body"] as Node3D).global_position + Vector3(0, 1.0 * float(z["scale"]), 0)
		z["flame"] = f


func _slime_pool(pos: Vector3) -> void:
	var n := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.6
	cm.bottom_radius = 2.6
	cm.height = 0.02
	n.mesh = cm
	n.material_override = Gen.mat(Color(0.12, 0.15, 0.05), 0.05, 0.1)
	add_child(n)
	n.global_position = Vector3(pos.x, 0.015, pos.z)
	slime_pools.append({"node": n, "pos": n.global_position, "t": 10.0})
	var crawl := 0
	for q in zombies:
		crawl += 1 if q["kind"] == "strisciante" and not q["dead"] and q.get("slime", false) else 0
	if crawl < 1:   # dalla melma esce uno strisciante (uno alla volta)
		var q := _make_zombie("strisciante", n.global_position + Vector3(0.8, 0, 0.5), 700 + zombies.size())
		q["state"] = "chase"
		q["slime"] = true


func _update_molotov(dt: float) -> void:
	for sp in slime_pools:
		sp["t"] -= dt
		if sp["t"] <= 0.0:
			sp["node"].queue_free()
	slime_pools = slime_pools.filter(func(sp): return sp["t"] > 0.0)
	if flies_t > 0.0:
		flies_t -= dt
		if flies_t <= 0.0:
			flashlight.visible = torch_was_on
	throw_cd -= dt
	for f in flying:
		var n: Node3D = f["node"]
		f["vel"] += Vector3(0, -14.0, 0) * dt
		var from := n.global_position
		var to: Vector3 = from + f["vel"] * dt
		var hit := _ray(from, to, L_WORLD | L_ZOMBIE)
		n.rotate_object_local(Vector3.RIGHT, -dt * 12.0)
		if hit:
			_ignite(hit["position"])
			f["done"] = true
		elif to.y <= 0.05:
			_ignite(Vector3(to.x, 0.0, to.z))
			f["done"] = true
		else:
			n.global_position = to
		if f.get("done", false):
			n.queue_free()
	flying = flying.filter(func(f): return not f.get("done", false))
	fire_hurt_t -= dt
	for f in fires:
		f["t"] -= dt
		var fp: Vector3 = f["pos"]
		(f["light"] as OmniLight3D).light_energy = (2.4 + randf() * 1.4) * clampf(f["t"] / 1.5, 0.0, 1.0)
		if f["t"] > 0.5:
			for z in zombies:
				if not z["dead"] and Vector2(z["body"].global_position.x - fp.x, z["body"].global_position.z - fp.z).length() < 3.4:
					_set_burning(z)
			var pp := player.global_position
			if Vector2(pp.x - fp.x, pp.z - fp.z).length() < 3.0 and pp.y < fp.y + 1.5 and fire_hurt_t <= 0.0:
				fire_hurt_t = 0.5
				_hurt(6.0)
		if f["t"] <= 0.0:
			f["node"].queue_free()
	fires = fires.filter(func(f): return f["t"] > 0.0)
	# zombie in fiamme: bruciano, e chi gli sta addosso prende fuoco
	for z in zombies:
		if z.get("burn_t", 0.0) <= 0.0:
			continue
		z["burn_t"] -= dt
		z["burn_tick"] = z.get("burn_tick", 0.0) - dt
		if z["dead"] or z["burn_t"] <= 0.0:
			z["burn_t"] = 0.0
			if z.has("flame") and is_instance_valid(z["flame"]):
				(z["flame"] as CPUParticles3D).emitting = false
				get_tree().create_timer(1.0).timeout.connect(z["flame"].queue_free)
			z.erase("flame")
			continue
		if z.has("flame") and is_instance_valid(z["flame"]):
			(z["flame"] as Node3D).global_position = (z["body"] as Node3D).global_position + Vector3(0, 1.0 * float(z["scale"]), 0)
		if z["burn_tick"] <= 0.0:
			z["burn_tick"] = 0.5
			_damage(z, 9.0, false)
			for q in zombies:
				if q != z and not q["dead"] and q.get("burn_t", 0.0) <= 0.0 and (q["body"] as Node3D).global_position.distance_to(z["body"].global_position) < 1.6:
					_set_burning(q)


# ================================================================== chela a tre forme (storia.md SYS-CLAW-03)

func set_claw_mode(m: int, quiet: bool = false) -> void:
	if not (m in claw_unlocked):
		if not quiet:
			sfx.play("snap", -6.0, 1.4)
			ui.toast("La chela non conosce ancora questa forma")
		m = 1 if not (claw_mode in claw_unlocked) else claw_mode
		if quiet:
			claw_mode = m
			vm.set_mode(m)
		return
	if m == claw_mode and not quiet:
		return
	claw_mode = m
	vm.set_mode(m)
	if not quiet:
		switch_t = 0.4
		sfx.play("claw_switch", -4.0, [1.0, 0.8, 1.2, 0.65][m - 1])
		kick = true
	if flame_fx:
		flame_fx.emitting = false
	scope_on = false


func _unlock_claw(m: int) -> void:
	if m in claw_unlocked:
		return
	claw_unlocked.append(m)
	claw_unlocked.sort()
	if m == 2:
		shells = maxi(shells, 8)
		ui.toast("La chela impara una forma nuova: la doppietta · premi 2")
	elif m == 4:
		bullets = maxi(bullets, 10)
		ui.toast("La chela impara una forma nuova: il cecchino · premi 4, destro per il mirino")
	else:
		fuel = maxi(fuel, 2)
		ui.toast("La chela impara una forma nuova: il lanciafiamme · premi 3")
	set_claw_mode(m)


## Cecchino (forma 4): colpo singolo a lunga gittata, poi l'otturatore va riarmato (bolt_t, animato nel viewmodel).
func _fire_sniper() -> void:
	if bolt_t < 0.9 or switch_t > 0.0:
		return
	fire_t = 0.0
	if bullets <= 0:
		fire_cd = 0.35
		sfx.play("snap")
		ui.toast("Proiettili finiti: cercali nel bosco, o cambia forma (1)")
		return
	bullets -= 1
	mouse_l = false   # colpo singolo: si riarma, non va a raffica
	bolt_t = 0.0
	fire_cd = 0.95
	flash_f = 1.0
	kick = true
	shake = maxf(shake, 0.2 if scope_a > 0.5 else 0.4)
	sfx.play("sniper", 0.0, randf_range(0.95, 1.03))
	sfx.play("growl", -12.0, 0.4)
	var b := cam.global_transform.basis
	var from := cam.global_position
	var spread := 0.0 if scope_a > 0.8 else 0.03   # dal fianco è impreciso
	var dir := (-b.z + b.x * randf_range(-spread, spread) + b.y * randf_range(-spread, spread)).normalized()
	var mz := from - b.z * 1.1 + b.x * 0.2 - b.y * 0.08 if scope_a < 0.5 else from - b.z * 0.8 - b.y * 0.1
	_burst(mz, 18, Color(1.6, 0.95, 0.45), 5.0, 2.0, 0.12, 1)
	_burst(mz, 8, Color(0.4, 0.4, 0.4), 1.0, -0.5, 1.0, 1)
	var end := from + dir * 160.0
	var hit := _ray(from, end, L_WORLD | L_ZOMBIE)
	if not hit.is_empty():
		end = hit["position"]
		var col: Object = hit["collider"]
		if col.has_meta("z"):
			var z: Dictionary = zombies[col.get_meta("z")]
			var w := _weak_hit(z, end)
			var head: bool = w > 0
			var dmg := (400.0 if head else 150.0) if not z["boss"] else (150.0 if head else 70.0)
			_damage(z, dmg, head, w == 1)
			_burst(end, 14, Color(0.5, 0.03, 0.02), 4.0, 9.0, 0.6, 1)
			if not z["boss"] and not z["dead"]:
				z["hurt_t"] = 0.6
		else:
			_burst(end + hit["normal"] * 0.05, 8, Color(0.6, 0.55, 0.5), 3.0, 8.0, 0.4, 1)
	_tracer(mz, end)
	last_sniper_hit = end


var last_sniper_hit := Vector3.ZERO


## Scia luminosa del proiettile, sparisce in un attimo.
func _tracer(a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	if l < 1.0:
		return
	var n := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.012, 0.012, l)
	n.mesh = bm
	n.material_override = Gen.glow(Color(1.0, 0.85, 0.5), 3.0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.global_position = (a + b) * 0.5
	n.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3(0.1, 0.1, 1.0), 0.12)
	tw.tween_callback(n.queue_free)


## Esce subito dal mirino (pausa, morte, filmati).
func _scope_off() -> void:
	scope_on = false
	scope_a = 0.0
	cam.fov = 72.0
	ui.scope(false)


## Otturatore e mirino del cecchino, a ogni frame.
func _update_sniper(dt: float) -> void:
	var prev := bolt_t
	bolt_t += dt
	if claw_mode == 4:
		if prev < 0.3 and bolt_t >= 0.3:
			sfx.play("bolt", -3.0, 1.0)     # leva su e indietro
		if prev < 0.42 and bolt_t >= 0.42:
			sfx.play("casing", -6.0, randf_range(0.9, 1.1))
			var b := cam.global_transform.basis
			_burst(cam.global_position - b.z * 0.45 + b.x * 0.3 - b.y * 0.05, 3, Color(0.9, 0.7, 0.25), 2.0, 9.0, 0.5, 1)   # bossolo
		if prev < 0.66 and bolt_t >= 0.66:
			sfx.play("bolt", -3.0, 1.25)    # avanti e giù
	var want := scope_on and claw_mode == 4 and has_claw and phase == "play" and switch_t <= 0.0 and bolt_t > 0.3 and not cards_out
	scope_a = move_toward(scope_a, 1.0 if want else 0.0, dt * 5.0)
	cam.fov = lerpf(72.0, 18.0, scope_a * scope_a)
	var inside := scope_a > 0.85
	ui.scope(inside)
	if phase == "play":
		vm.visible = not inside


func _fire_shotgun() -> void:
	if reload_t > 0.0:
		return
	fire_t = 0.0
	if shells <= 0:
		fire_cd = 0.35
		sfx.play("snap")
		ui.toast("Cartucce finite: cercale nei casali, o cambia forma (1)")
		return
	shells -= 1
	in_barrel -= 1
	fire_cd = 0.38
	flash_f = 1.0
	kick = true
	shake = maxf(shake, 0.35)
	sfx.play("shotgun", 0.0, randf_range(0.92, 1.05))
	sfx.play("growl", -8.0, randf_range(0.45, 0.55))   # la bestia nella doppietta
	var mz := cam.global_position - cam.global_transform.basis.z * 1.0 + cam.global_transform.basis.x * 0.2 - cam.global_transform.basis.y * 0.12
	_burst(mz, 26, Color(1.6, 0.9, 0.35), 6.0, 2.0, 0.18, 1)    # vampata
	_burst(mz, 14, Color(1.4, 0.6, 0.15), 10.0, 9.0, 0.5, 1)    # scintille
	_burst(mz, 10, Color(0.35, 0.33, 0.32), 1.2, -0.6, 1.2, 1)  # fumo
	var b := cam.global_transform.basis
	var from := cam.global_position
	var hits := {}
	for i in 9:
		var dir := (-b.z + b.x * randf_range(-0.09, 0.09) + b.y * randf_range(-0.07, 0.07)).normalized()
		var hit := _ray(from, from + dir * 28.0, L_WORLD | L_ZOMBIE)
		if hit.is_empty():
			continue
		var col: Object = hit["collider"]
		if col.has_meta("z"):
			var zi: int = col.get_meta("z")
			var z: Dictionary = zombies[zi]
			var head: bool = _weak_hit(z, hit["position"]) > 0
			var near := 1.0 if from.distance_to(hit["position"]) < 10.0 else 0.55   # devastante da vicino
			hits[zi] = hits.get(zi, 0.0) + (30.0 if head else 13.0) * near
		else:
			_burst(hit["position"] + hit["normal"] * 0.05, 5, Color(0.6, 0.55, 0.5), 2.5, 8.0, 0.35, 1)
	for zi in hits:
		var z: Dictionary = zombies[zi]
		_damage(z, hits[zi], hits[zi] > 60.0, not z["boss"])   # sui boss la doppietta non stacca la testa
		if not z["boss"] and not z["dead"]:
			var push: Vector3 = z["body"].global_position - from
			push.y = 0
			z["body"].velocity = push.normalized() * 7.0
			z["hurt_t"] = 0.5
	if in_barrel <= 0:
		reload_t = 1.6
		# la doppietta si apre: due bossoli fumanti volano via
		var eb := cam.global_transform.basis
		_burst(cam.global_position - eb.z * 0.5 + eb.x * 0.25 - eb.y * 0.15, 2, Color(0.75, 0.15, 0.1), 2.0, 9.0, 0.7, 1)
		_burst(cam.global_position - eb.z * 0.5 + eb.x * 0.25 - eb.y * 0.15, 6, Color(0.5, 0.5, 0.5), 0.6, -0.4, 0.8, 1)
		in_barrel = 2


## Spegne getto, luce e rumore del lanciafiamme (pausa, morte, menu: lì _update_claw non gira).
func _flame_off() -> void:
	mouse_l = false
	sfx.set_flame(false)
	if flame_fx == null:
		return
	for fx in [flame_fx, flame_core, flame_smoke]:
		fx.emitting = false
	flame_light.light_energy = 0.0


func _update_claw(dt: float) -> void:
	switch_t -= dt
	_update_sniper(dt)
	if reload_t > 0.0:
		reload_t -= dt
		if reload_t <= 0.0:
			sfx.play("pump", -2.0)
	# lanciafiamme: getto continuo tenendo premuto
	var firing := claw_mode == 3 and mouse_l and switch_t <= 0.0 and inspect_t > 2.6
	if firing and flame_left <= 0.0:
		if fuel > 0:
			fuel -= 1
			flame_left = 4.0
		else:
			firing = false
			if flame_tick <= 0.0:
				flame_tick = 1.0
				sfx.play("snap")
				ui.toast("Benzina finita: cercane nei garage, o cambia forma (1)")
	if flame_fx == null:
		flame_fx = _flames(0.05, 50)
		flame_fx.local_coords = false
		flame_fx.direction = Vector3(0, 0, -1)
		flame_fx.spread = 6.0
		flame_fx.gravity = Vector3(0, 1.5, 0)
		flame_fx.initial_velocity_min = 9.0
		flame_fx.initial_velocity_max = 12.0
		flame_fx.lifetime = 0.6
		flame_fx.scale_amount_min = 0.12   # lingue sottili vicino alla chela, non una palla bianca
		flame_fx.scale_amount_max = 0.3
		var grow := Curve.new()
		grow.add_point(Vector2(0, 0.3))
		grow.add_point(Vector2(1, 1.3))
		flame_fx.scale_amount_curve = grow
		flame_fx.color_ramp = _jet_ramp()
		flame_fx.emitting = false
		add_child(flame_fx)   # nel mondo, non figlio della camera: riposizionato ogni passo
		# nucleo azzurro-bianco caldissimo dentro il getto, fumo nero che sale, luce che tremola
		flame_core = _flames(0.02, 30)
		flame_core.local_coords = false
		flame_core.direction = Vector3(0, 0, -1)
		flame_core.spread = 3.0
		flame_core.gravity = Vector3.ZERO
		flame_core.initial_velocity_min = 13.0
		flame_core.initial_velocity_max = 15.0
		flame_core.lifetime = 0.18
		flame_core.scale_amount_min = 0.08
		flame_core.scale_amount_max = 0.16
		var cg := Gradient.new()
		cg.set_color(0, Color(0.7, 0.85, 1.6, 0.9))
		cg.set_color(1, Color(1.4, 0.9, 0.4, 0.0))
		flame_core.color_ramp = cg
		flame_core.emitting = false
		add_child(flame_core)
		flame_smoke = _flames(0.1, 24)
		flame_smoke.local_coords = false
		flame_smoke.direction = Vector3(0, 0.3, -1)
		flame_smoke.gravity = Vector3(0, 2.0, 0)
		flame_smoke.initial_velocity_min = 4.0
		flame_smoke.initial_velocity_max = 6.0
		flame_smoke.lifetime = 1.4
		flame_smoke.scale_amount_min = 0.5
		flame_smoke.scale_amount_max = 1.4
		var sg := Gradient.new()
		sg.set_color(0, Color(0.1, 0.08, 0.06, 0.0))
		sg.add_point(0.3, Color(0.08, 0.07, 0.06, 0.45))
		sg.set_color(sg.get_point_count() - 1, Color(0.1, 0.1, 0.1, 0.0))
		flame_smoke.color_ramp = sg
		flame_smoke.emitting = false
		add_child(flame_smoke)
		flame_light = OmniLight3D.new()
		flame_light.light_color = Color(1.0, 0.5, 0.15)
		flame_light.omni_range = 9.0
		flame_light.light_energy = 0.0
		add_child(flame_light)
	# bocca del getto: davanti e a destra della vista, orientata dove si guarda
	var cb := cam.global_transform.basis
	flame_fx.global_position = cam.global_position - cb.z * 1.1 + cb.x * 0.22 - cb.y * 0.2
	flame_fx.global_basis = cb
	if firing and not flame_fx.emitting:
		sfx.play("flame_start", -2.0)
	sfx.set_flame(firing)
	flame_fx.emitting = firing
	for fx in [flame_core, flame_smoke]:
		fx.global_position = flame_fx.global_position
		fx.global_basis = cb
		fx.emitting = firing
	flame_light.global_position = flame_fx.global_position - cb.z * 3.0
	flame_light.light_energy = (3.0 + randf() * 1.5) if firing else 0.0
	flame_tick -= dt
	if not firing:
		return
	flame_left -= dt
	if flame_tick > 0.0:
		return
	flame_tick = 0.25
	var from := cam.global_position
	var fwd := -cam.global_transform.basis.z
	for z in zombies:
		if z["dead"]:
			continue
		var zp: Vector3 = (z["body"] as Node3D).global_position + Vector3(0, 1.0, 0)
		var d := zp - from
		if d.length() < 8.0 and fwd.angle_to(d) < 0.32 and _ray(from, zp, L_WORLD).is_empty():
			_set_burning(z)
			_damage(z, 6.0, false)


# ================================================================== prologo 1.2: il falso risveglio (storia.md NAR-02)

## Toglie la spiaggia (prologo o epilogo) senza le didascalie del passaggio al campo.
func _clear_beach() -> void:
	if beach.has("root") and is_instance_valid(beach["root"]):
		beach["root"].queue_free()
		env.fog_density = beach_fog
		cam.far = 160.0
		world.visible = true
	beach = {}
	beach_on = false
	beach_t = -1.0


func _start_beach() -> void:
	_clear_beach()
	beach_on = true
	beach_t = -1.0
	var root := Node3D.new()
	add_child(root)
	root.global_position = BEACH_O
	beach = {"root": root}
	world.visible = false
	beach_fog = env.fog_density
	env.fog_density = 0.0045   # si vede il promontorio
	cam.far = 600.0
	# sabbia (con collisione) e mare
	var body := StaticBody3D.new()
	body.collision_layer = L_WORLD
	root.add_child(body)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(400, 2, 160)
	cs.shape = bx
	cs.position = Vector3(0, -1, 40)
	body.add_child(cs)
	var sand := PlaneMesh.new()
	sand.size = Vector2(400, 160)
	var sm := Gen.mat(Color(0.6, 0.52, 0.41), 0.95)
	_mesh(root, sand, sm, Vector3(0, 0, 40))
	var sea := PlaneMesh.new()
	sea.size = Vector2(2400, 1600)
	_mesh(root, sea, world._water_mat(), Vector3(0, 0.04, -812))
	var wall := StaticBody3D.new()   # il mare non si attraversa
	wall.collision_layer = L_WORLD
	root.add_child(wall)
	var wcs := CollisionShape3D.new()
	var wb := BoxShape3D.new()
	wb.size = Vector3(400, 6, 2)
	wcs.shape = wb
	wcs.position = Vector3(0, 2, -16)
	wall.add_child(wcs)
	# il promontorio del Circeo, sagoma scura all'orizzonte
	var hill := SphereMesh.new()
	hill.radius = 150.0
	hill.height = 300.0
	var dark := Gen.mat(Color(0.2, 0.22, 0.2), 1.0)
	_mesh(root, hill, dark, Vector3(-170, -38, -330), Vector3(1.4, 0.58, 0.7))
	_mesh(root, hill, dark, Vector3(-20, -55, -370), Vector3(0.8, 0.55, 0.6))
	# relitto di legno da distruggere col primo colpo
	var rel := StaticBody3D.new()
	rel.collision_layer = L_WORLD
	rel.set_meta("relitto", true)
	root.add_child(rel)
	rel.position = Vector3(1.5, 0, -9.0)
	rel.rotation.y = 0.5
	var wood := Gen.mat(Color(0.32, 0.22, 0.14), 0.9)
	for i in 7:
		var pl := BoxMesh.new()
		pl.size = Vector3(3.2 - i * 0.15, 0.08, 0.28)
		_mesh(rel, pl, wood, Vector3(0, 0.15 + (i % 3) * 0.32, -0.9 + i * 0.3), Vector3.ONE, Vector3(0.3 * ((i % 2) * 2 - 1), 0, 0.15 * i))
	var keel := BoxMesh.new()
	keel.size = Vector3(0.25, 0.9, 2.6)
	_mesh(rel, keel, wood, Vector3(1.3, 0.45, 0), Vector3.ONE, Vector3(0, 0, 0.4))
	var rcs := CollisionShape3D.new()
	var rbx := BoxShape3D.new()
	rbx.size = Vector3(3.4, 1.4, 2.6)
	rcs.shape = rbx
	rcs.position = Vector3(0, 0.7, 0)
	rel.add_child(rcs)
	beach["relitto"] = rel
	# cilindro e papiro accanto ai piedi
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.07
	cyl.bottom_radius = 0.07
	cyl.height = 0.5
	_mesh(root, cyl, Gen.mat(Color(0.35, 0.33, 0.28), 0.6, 0.3), Vector3(0.6, 0.07, -1.2), Vector3.ONE, Vector3(0, 0.6, PI / 2))
	var pap := PlaneMesh.new()
	pap.size = Vector2(0.45, 0.32)
	_mesh(root, pap, Gen.glow(Color(0.55, 1.0, 0.9), 0.8), Vector3(-0.3, 0.02, -1.4), Vector3.ONE, Vector3(0, 0.3, 0))
	beach["papiri"] = []
	# giocatore: guarda il mare, il relitto davanti
	player.global_position = BEACH_O + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	yaw = 0.0
	pitch = -0.2
	ui.area("Litorale del Circeo", "Il sole non sorge")
	ui.caption("Aniele riapre gli occhi sulla stessa spiaggia. Le onde hanno un ritmo sbagliato. Al posto della mano destra pulsa una chela.")
	beach["t"] = 0.0


func _update_beach(dt: float) -> void:
	beach["t"] += dt
	var rel = beach.get("relitto")
	if beach_t < 0.0:
		if beach["t"] < 5.0:
			ui.obj_l.text = "Che cosa mi è successo?"
			obj_target = player.global_position
		elif rel != null and is_instance_valid(rel):
			_objective("Prova la chela: colpisci il relitto", rel.global_position)
		return
	# frattura del sogno: la sabbia si copre di papiri, poi il campo
	beach_t += dt
	if int(beach_t * 12.0) > beach["papiri"].size() and beach["papiri"].size() < 80:
		var pl := PlaneMesh.new()
		pl.size = Vector2(0.5, 0.35)
		var a := randf() * TAU
		var r := randf_range(1.0, 9.0)
		var n := _mesh(beach["root"], pl, Gen.mat(Color(0.8, 0.72, 0.5), 0.9), Vector3(cos(a) * r, 0.03, sin(a) * r) + (player.global_position - BEACH_O) * Vector3(1, 0, 1), Vector3.ONE, Vector3(0, randf() * TAU, 0))
		beach["papiri"].append(n)
	flash_f = maxf(flash_f, clampf((beach_t - 3.5) / 1.5, 0.0, 1.0) * 1.2)
	if beach_t > 5.2:
		_end_beach()


func _break_relitto() -> void:
	var rel = beach.get("relitto")
	if rel == null or not is_instance_valid(rel) or beach_t >= 0.0:
		return
	sfx.play("explode", -2.0, 1.1)
	shake = maxf(shake, 0.6)
	_burst(rel.global_position + Vector3(0, 0.6, 0), 70, Color(0.32, 0.22, 0.14), 6.0, 9.0, 1.2, 1)
	rel.queue_free()
	beach.erase("relitto")
	beach_t = 0.0
	ui.obj_l.text = ""
	ui.caption("La sabbia si copre di sottili papiri. Il rumore del mare diventa il fruscio di un campo.")


func _end_beach() -> void:
	beach_on = false
	beach_t = -1.0
	if beach.has("root") and is_instance_valid(beach["root"]):
		beach["root"].queue_free()
	beach = {}
	env.fog_density = beach_fog
	cam.far = 160.0
	world.visible = true
	player.global_position = world.start_pos + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	intro_d0 = maxf(1.0, Vector2(player.global_position.x, player.global_position.z).distance_to(world.lake_c))
	pitch = -0.15
	flash_f = 1.4
	ui.area("Papyrus", "La maledizione di Uekenbahr")
	ui.caption("Il campo di cocomeri tra Bella Farnia e Colle Piuccio. Il mare è sparito. La chela no.")
	get_tree().create_timer(6.0).timeout.connect(func(): if phase == "intro" and not beach_on: ui.caption(""))


# ================================================================== magia delle carte (storia.md SYS-MAGIC-01)

func _unlock_magic() -> void:
	magic_on = true
	focus = 100.0
	sfx.play("cards", -4.0)
	ui.toast("Nella tasca della giacca, un mazzo di carte. Z per prenderle, clic per un trucco")


## Il nemico più vicino al mirino, entro distanza e cono (radianti), visibile.
func _magic_target(rng: float, cone: float, bosses: bool) -> Dictionary:
	var from := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var best := {}
	var best_a := cone
	for z in zombies:
		if z["dead"] or (z["boss"] and not bosses):
			continue
		var zp: Vector3 = (z["body"] as Node3D).global_position + Vector3(0, 1.0, 0)
		var d := zp - from
		if d.length() > rng:
			continue
		var a := fwd.angle_to(d)
		if a < best_a and _ray(from, zp, L_WORLD).is_empty():
			best_a = a
			best = z
	return best


func cast_trick() -> void:
	var cost: float = TRICKS[trick][1]
	if focus < cost:
		sfx.play("snap", -6.0, 1.5)
		ui.toast("Serve più concentrazione")
		return
	var from := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var hand := from + fwd * 0.8 - cam.global_transform.basis.x * 0.3 - cam.global_transform.basis.y * 0.2
	var done_any := false
	match trick:
		0:   # la carta scelta: segna un nemico (anche un boss)
			var z := _magic_target(30.0, 0.25, true)
			if not z.is_empty():
				z["marked_t"] = 8.0
				_mark_card(z)
				done_any = true
		1:   # spinta: cono davanti, i comuni volano via
			for z in zombies:
				if z["dead"] or z["boss"]:
					continue
				var d: Vector3 = (z["body"] as Node3D).global_position - player.global_position
				d.y = 0
				if d.length() < 10.0 and fwd.angle_to(d) < 0.65:
					_damage(z, 10.0, false)   # prima il danno: _damage reimposta hurt_t
					z["body"].velocity = d.normalized() * 18.0
					z["hurt_t"] = 0.9
					done_any = true
			shake = maxf(shake, 0.35)
		2:   # presa: uno zombie scagliato lontano
			var z := _magic_target(18.0, 0.3, false)
			if not z.is_empty():
				var dir := fwd
				dir.y = 0
				_damage(z, 40.0, false)
				z["body"].velocity = dir.normalized() * 16.0
				z["hurt_t"] = 1.1
				z["thrown_t"] = 0.6
				done_any = true
		3:   # il mazzo che vola: stordisce tutti i comuni vicini
			for z in zombies:
				if z["dead"] or z["boss"]:
					continue
				if (z["body"] as Node3D).global_position.distance_to(player.global_position) < 7.0:
					_damage(z, 8.0, false)
					z["hurt_t"] = 3.0
					done_any = true
			for k in 3:
				_burst(player.global_position + Vector3(0, 1.2, 0), 30, [Color(0.95, 0.95, 0.9), Color(0.6, 0.08, 0.08), Color(0.95, 0.95, 0.9)][k], 7.0, 0.5, 1.2, 1)
	if not done_any and trick != 1:
		ui.toast("Nessun bersaglio per " + String(TRICKS[trick][0]).to_lower())
		return
	focus -= cost
	cast_t = 0.0   # gesto della mano sinistra con le carte
	sfx.play("cards", -2.0, randf_range(0.9, 1.1))
	_burst(hand, 16, Color(0.95, 0.95, 0.9), 3.0, 1.0, 0.5, 1)
	_burst(hand, 8, Color(0.6, 0.08, 0.08), 3.0, 1.0, 0.5, 1)


func _mark_card(z: Dictionary) -> void:
	for mk in marks:
		if mk["z"] == z:
			return
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.28, 0.4)
	n.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(0.95, 0.9, 0.85)
	m.emission_enabled = true
	m.emission = Color(0.9, 0.2, 0.2)
	m.emission_energy_multiplier = 0.4
	n.material_override = m
	add_child(n)
	marks.append({"z": z, "node": n})


func _update_magic(dt: float) -> void:
	if not magic_on:
		return
	var still := Vector2(player.velocity.x, player.velocity.z).length() < 0.5
	focus = minf(100.0, focus + dt * (12.0 if still else 6.0))
	for z in zombies:
		if z.get("marked_t", 0.0) > 0.0:
			z["marked_t"] -= dt
		if z.get("thrown_t", 0.0) > 0.0:
			z["thrown_t"] -= dt
			if z["thrown_t"] <= 0.0:
				# atterra: travolge chi c'è vicino
				for q in zombies:
					if q != z and not q["dead"] and not q["boss"] and (q["body"] as Node3D).global_position.distance_to((z["body"] as Node3D).global_position) < 2.2:
						_damage(q, 20.0, false)
						q["hurt_t"] = 0.6
	for mk in marks:
		var z: Dictionary = mk["z"]
		var n: Node3D = mk["node"]
		if z["dead"] or z.get("marked_t", 0.0) <= 0.0:
			n.queue_free()
			mk["gone"] = true
			continue
		n.global_position = (z["body"] as Node3D).global_position + Vector3(0, 2.3 * float(z["scale"]) + sin(anim * 3.0) * 0.06, 0)
	marks = marks.filter(func(mk): return not mk.get("gone", false))


## V: colpo corpo a corpo con una bottiglia di birra rotta (sinistra libera, senza carte).
func bottle_attack() -> void:
	if bottle_t < 0.55:
		return
	bottle_t = 0.0
	sfx.play("punch", -4.0, 1.3)
	get_tree().create_timer(0.16).timeout.connect(_bottle_hit)


func _bottle_hit() -> void:
	if phase != "play":
		return
	# fendente ad arco: prende tutti quelli davanti entro 2,4 m dal bordo del corpo (anche i grossi)
	var from := player.global_position
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var hit := 0
	for z in zombies:
		if z["dead"]:
			continue
		var d: Vector3 = (z["body"] as Node3D).global_position - from
		d.y = 0
		var edge := d.length() - 0.3 * float(z["scale"])   # distanza dal bordo, non dal centro
		if edge < 2.4 and (d.length() < 0.6 or fwd.angle_to(d) < 0.95):
			hit += 1
			var dmg := 30.0 if z["boss"] else 48.0
			_damage(z, dmg, false)
			_burst((z["body"] as Node3D).global_position + Vector3(0, 1.2, 0), 28, Color(0.5, 0.02, 0.02), 3.0, 8.0, 0.6, 1)
			_burst((z["body"] as Node3D).global_position + Vector3(0, 1.3, 0), 10, Color(0.55, 0.32, 0.08), 4.0, 9.0, 0.4, 1)   # schegge di vetro ambrato
			if not z["boss"] and not z["dead"]:
				z["body"].velocity = d.normalized() * 6.0
				z["hurt_t"] = 0.7
	if hit == 0:
		sfx.play("snap", -10.0, 1.8)   # fendente a vuoto
		return
	sfx.play("molotov", -8.0, 1.6)   # vetro che lacera
	shake = maxf(shake, 0.25)


func _commands_menu() -> void:
	ui.show_menu({"eyebrow": String(World.ZONES[zone]["name"]) + " · in pausa", "title": "Comandi",
		"text": "La chela ha tre forme: bolle di cavitazione (celle), doppietta (cartucce d'argento) e lanciafiamme (benzina). Le nuove forme si imparano abbattendo i boss. Ogni nemico abbattuto e ogni conchiglia trovata caricano la barra azzurra: piena, premi R e Papyrus si inietta la supercarica nella chela. La bomba di cavitazione abbatte tutto intorno e toglie un terzo della vita ai boss. A Sabaudia trovi un mazzo di carte: Z per tenerle, clic per i trucchi.",
		"keys": true, "buttons": [["Indietro", true, _pause_menu]]})


# ================================================================== supercarica della chela (R)

func _add_super(v: float) -> void:
	var was := supercharge
	supercharge = minf(100.0, supercharge + v)
	if was < 100.0 and supercharge >= 100.0:
		ui.toast("Supercarica pronta: premi R")
		sfx.play("attach", -6.0, 1.4)


func start_super() -> void:
	if super_t >= 0.0:
		return
	if supercharge < 100.0:
		sfx.play("snap", -8.0, 1.5)
		ui.toast("Supercarica al %d%%: abbatti nemici o trova conchiglie" % int(supercharge))
		return
	supercharge = 0.0
	super_t = 0.0
	super_boom = false
	cards_out = false
	vm.set_cards(false)
	set_claw_mode(1, true)   # la bomba esce dalla chela a bolle
	sfx.scharger.play()
	sfx.play("syringe", -2.0)


func _update_super(dt: float) -> void:
	if super_t < 0.0:
		return
	super_t += dt
	pick_glow = maxf(pick_glow, clampf(super_t / 1.4, 0.0, 1.0) * 1.5)   # la chela si accende
	if super_t > 0.9 and super_t < 1.6:
		shake = maxf(shake, (super_t - 0.9) * 0.6)
	if super_t >= 1.6 and not super_boom:
		super_boom = true
		_super_blast()
	if super_t > 3.0:
		super_t = -1.0


func _super_blast() -> void:
	var c := player.global_position
	flash_f = 2.0
	shake = 1.4
	kick = true
	sfx.play("superblast", 2.0)
	# onda: sfera azzurra che si espande e svanisce
	var w := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	w.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.35, 0.85, 1.0, 0.5)
	m.disable_fog = true
	w.material_override = m
	add_child(w)
	w.global_position = c + Vector3(0, 1.0, 0)
	w.scale = Vector3.ONE * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(w, "scale", Vector3.ONE * 16.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.8)
	tw.chain().tween_callback(w.queue_free)
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.9, 1.0)
	l.light_energy = 8.0
	l.omni_range = 22.0
	add_child(l)
	l.global_position = c + Vector3(0, 2.0, 0)
	create_tween().tween_property(l, "light_energy", 0.0, 0.9).finished.connect(l.queue_free)
	for k in 4:
		_burst(c + Vector3(0, 1.0, 0), 50, Color(0.6, 1.3, 1.5), 14.0, 2.0, 1.0, 1)
	var ring := MeshInstance3D.new()   # terreno segnato dall'onda, svanisce in 20 s
	var tm := TorusMesh.new()
	tm.inner_radius = 6.0
	tm.outer_radius = 8.5
	tm.rings = 32
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.05, 0.08, 0.09, 0.75)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rm
	ring.scale = Vector3(1, 0.01, 1)
	add_child(ring)
	ring.global_position = Vector3(c.x, 0.02, c.z)
	var rt := create_tween()
	rt.tween_interval(14.0)
	rt.tween_property(rm, "albedo_color:a", 0.0, 6.0)
	rt.tween_callback(ring.queue_free)
	# danni: i comuni a terra, ai boss un terzo della vita
	for z in zombies:
		if z["dead"]:
			continue
		var zp: Vector3 = (z["body"] as Node3D).global_position
		if zp.distance_to(c) > 16.0:
			continue
		if z["boss"]:
			z["hp"] -= float(Creatures.TYPES[z["kind"]]["hp"]) / 3.0
			z["hurt_t"] = 0.6
			z["state"] = "chase"
			_burst(zp + Vector3(0, 1.5, 0), 40, Color(0.45, 0.02, 0.02), 4.0, 8.0, 0.8, 1)
			if z["hp"] <= 0.0:
				_kill(z, false, false)
		else:
			_damage(z, 99999.0, false)
			var push := zp - c
			push.y = 0
			z["body"].velocity = push.normalized() * 9.0


func hp_max() -> float:
	return 100.0 + (store.hp_bonus if store else 0.0)


## U: l'urlo del diavolo. Stordisce bestie e morti entro 14 m per 4 s (i boss solo un istante).
func devil_scream() -> void:
	if urlo_cd > 0.0:
		ui.toast("La gola brucia ancora (%d s)" % ceili(urlo_cd))
		return
	urlo_cd = 12.0
	scream_t = 0.0   # le braccia spingono (viewmodel)
	sfx.play("urlo", 4.0, 1.0)   # media/originali/urlo.opus
	shake = maxf(shake, 0.9)
	hurt_f = maxf(hurt_f, 0.5)
	get_tree().create_timer(0.3).timeout.connect(_scream_blast)   # l'onda parte quando le braccia si aprono


## L'onda dell'urlo: i nemici comuni perdono vita e volano via; i boss restano in piedi ma si indeboliscono.
func _scream_blast() -> void:
	if phase != "play":
		return
	var c := player.global_position
	var fwd := -cam.global_transform.basis.z
	for k in 3:
		_burst(c + Vector3(0, 1.4, 0) + fwd * 1.0, 40, Color(0.35, 0.02, 0.02), 11.0, 0.0, 0.7, 1)
	var n := 0
	var bosses := []
	for z in zombies:
		if z["dead"]:
			continue
		var body: Node3D = z["body"]
		var d: Vector3 = body.global_position - c
		d.y = 0
		var dist := d.length()
		if dist > 14.0:
			continue
		var k := 1.0 - dist / 14.0   # più vicino, più forte
		if z["boss"]:
			z["weak_t"] = 8.0          # più lento, colpisce più piano, prende il 40% di danni in più
			z["boss_t"] = maxf(z["boss_t"], 2.0)
			z["hurt_t"] = 0.35
			bosses.append(String(Creatures.TYPES[z["kind"]].get("short", "il boss")))
			continue
		n += 1
		var dir := d.normalized() if dist > 0.1 else fwd
		z["fly_v"] = dir * (7.0 + 9.0 * k) + Vector3.UP * (5.0 + 5.0 * k)
		z["ground_y"] = body.global_position.y
		z["state"] = "chase"
		_damage(z, 35.0 + 50.0 * k, false)
	var msg := ""
	if n > 0:
		msg = "L'urlo del diavolo: %d scaraventati" % n
	if not bosses.is_empty():
		msg += ("" if msg == "" else " · ") + "%s indebolito" % ", ".join(bosses)
	if msg != "":
		ui.toast(msg)


## Logo durante i caricamenti: si mostra, si aspettano due fotogrammi (così compare davvero), si carica, sfuma.
func _loading(f: Callable) -> void:
	if loading:
		return   # l'uscita richiama next_zone a ogni fotogramma finché non si è caricato
	loading = true
	ui.logo(true, "Caricamento…")
	await get_tree().process_frame
	await get_tree().process_frame
	f.call()
	loading = false
	ui.logo(false)
