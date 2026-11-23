extends Node
## Giocatore automatico per i test (--auto=monkey). Usa gli stessi input di tastiera e mouse
## di un umano (Input.parse_input_event): insegue l'obiettivo, spara agli zombie, entra nelle
## case, fruga nei mobili, legge gli appunti e ogni tanto preme tasti a caso.
## Scrive un diario su stdout e salva foto in shot_dir.

var m: Node            # main
var shot_dir := ""
var time_limit := 600.0
var t := 0.0
var log_t := 0.0
var shot_t := 20.0
var monkey_t := 6.0
var monkey := true       # false: niente tasti a caso (prove con esito)
var quit_on_end := true  # false: a fine tempo non chiude il gioco (lo fa la suite)
var molo_given := false
var molo_cd := 0.0
var phase_t := 0.0
var last_phase := ""
var last_zone := ""
var held := {}
var stuck_t := 0.0
var last_pos := Vector3.ZERO
var dodge_t := 0.0
var dodge_dir := 1.0
var detour_yaw := 0.0
var stucks := 0
var visited := []      # stanze (indice) già visitate
var target_room := -1
var room_t := 0.0
var near_t := 0.0
var read_done := []
var last_cap := ""
var pick_t := 0.0
var fps_log := {}      # zona -> [somma, campioni, min]
var events := []
var boss_seen := false
var deaths := 0
var reads := 0


func _ready() -> void:
	m = get_parent()


func _key(k: int, down: bool) -> void:
	if held.get(k, false) == down:
		return
	held[k] = down
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func _tap(k: int) -> void:
	_key(k, true)
	await get_tree().create_timer(0.05).timeout
	_key(k, false)


func _click(button: int) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)


var look_frame := -1


func _look(rx: float, ry: float) -> void:
	# una correzione per fotogramma disegnato: il gioco applica il mouse una volta per fotogramma,
	# e a FPS bassi (schermo intero) più correzioni per passo di fisica sommavano e la mira oscillava
	var f := Engine.get_process_frames()
	if f == look_frame:
		return
	look_frame = f
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(rx, ry)
	Input.parse_input_event(e)


func _release_all() -> void:
	for k in held.keys():
		_key(k, false)


## Gira la visuale verso un punto; true se ci stiamo già guardando.
func _aim(p: Vector3, max_px := 40.0) -> bool:
	max_px *= clampf(60.0 / maxf(Engine.get_frames_per_second(), 1.0), 1.0, 4.0)   # meno fotogrammi, passi più lunghi
	var d: Vector3 = p - m.cam.global_position
	var want_yaw := atan2(-d.x, -d.z)
	var want_pitch := atan2(d.y, Vector2(d.x, d.z).length())
	var dy := wrapf(want_yaw - m.yaw, -PI, PI)
	var dp: float = want_pitch - m.pitch
	_look(clampf(-dy / 0.0022, -max_px, max_px), clampf(-dp / 0.0022, -max_px, max_px))
	return absf(dy) < 0.06 and absf(dp) < 0.08


func _walk_to(p: Vector3, run := false) -> float:
	var pp: Vector3 = m.player.global_position
	var flat := Vector3(p.x, pp.y + 1.6, p.z)
	var dist := Vector2(p.x - pp.x, p.z - pp.z).length()
	if dodge_t > 0.0:
		# deviazione: cammina lungo la direzione libera scelta quando si è incastrato
		_key(KEY_A, false)
		_key(KEY_D, false)
		_aim(pp + Vector3(-sin(detour_yaw) * 5.0, 1.6, -cos(detour_yaw) * 5.0), 40.0)
		_key(KEY_W, true)
		return dist
	_key(KEY_A, false)
	_key(KEY_D, false)
	_aim(flat, 25.0)
	_key(KEY_W, dist > 0.8)
	_key(KEY_SHIFT, run and dist > 6.0)
	return dist


func _shot(tag: String) -> void:
	if shot_dir == "":
		return
	var path := "%s/%03d_%s_%s.png" % [shot_dir, int(t), m.zone, tag]
	m.get_viewport().get_texture().get_image().save_png(path)
	print("BOT foto ", path)


func _ev(s: String) -> void:
	var line := "[%4ds] %s" % [int(t), s]
	events.append(line)
	print("BOT ", line)


func _physics_process(dt: float) -> void:
	if not molo_given and m.phase == "play" and "--molo" in OS.get_cmdline_user_args():
		molo_given = true
		m.molotovs = 3   # prova: parte con 3 molotov
		get_tree().create_timer(5.0).timeout.connect(func(): m._ignite(m.player.global_position - m.cam.global_transform.basis.z * 7.0 * Vector3(1, 0, 1)))
		get_tree().create_timer(6.5).timeout.connect(func(): _shot("fuoco"))
	t += dt
	phase_t += dt
	var fps := Engine.get_frames_per_second()
	if m.phase != last_phase:
		_ev("fase %s -> %s" % [last_phase, m.phase])
		last_phase = m.phase
		phase_t = 0.0
		_release_all()
	if m.zone != last_zone and (m.phase == "play" or m.phase == "intro"):
		last_zone = m.zone
		visited = []
		target_room = -1
		boss_seen = false
		_ev("zona %s" % m.zone)
		await get_tree().create_timer(2.0).timeout
		_shot("arrivo")
	if m.phase == "play" or m.phase == "intro":
		var f: Array = fps_log.get(m.zone, [0.0, 0, 999.0])
		if t > 5.0:
			fps_log[m.zone] = [f[0] + fps, f[1] + 1, minf(f[2], fps)]
	log_t -= dt
	if log_t <= 0.0:
		log_t = 3.0
		var pp: Vector3 = m.player.global_position
		var alive := 0
		for z in m.zombies:
			alive += 0 if z["dead"] else 1
		print("BOT [%4ds] %s %s pos=(%d,%d) hp=%d bolle=%d fps=%d kills=%d vivi=%d obj=%s prompt=%s" % [int(t), m.phase, m.zone, pp.x, pp.z, m.hp, m.energy, fps, m.kills, alive, m.ui.obj_l.text, m.ui.prompt_l.text])
		if m.ui.boss_box.visible:
			print("BOT     boss %s hp=%d/%d" % [m.ui.boss_name.text, m.ui.boss_bar.value, m.ui.boss_bar.max_value])
	if t > time_limit:
		_finish()
		return
	match m.phase:
		"menu":
			if phase_t > 2.0:
				m.new_game()
		"cut":
			if phase_t > 4.0 and int(phase_t * 10) % 40 == 0:
				_shot("filmato")
		"read":
			if phase_t > 1.0 and phase_t - dt <= 1.0:
				reads += 1
				_shot("appunto")
			if phase_t > 2.5:
				_tap(KEY_E)
		"paused":
			if phase_t > 1.0 and phase_t - dt <= 1.0 and randf() < 0.5:
				_shot("pausa_mappa")
			if phase_t > 2.0:
				_tap(KEY_ESCAPE)
		"dead":
			if phase_t > 1.0 and phase_t - dt <= 1.0:
				deaths += 1
				_shot("morto")
			if phase_t > 4.0:
				if m.save_cache.is_empty():
					m._restart_zone()
				else:
					m.continue_game()
		"won":
			if phase_t > 1.0 and phase_t - dt <= 1.0:
				_shot("fine")
				_ev("PARTITA FINITA")
			if phase_t > 3.0:
				_finish()
		"play", "intro":
			_play(dt)


func _play(dt: float) -> void:
	# prologo 1.2: sulla spiaggia si prova la chela sul relitto
	if m.beach_on:
		var rel = m.beach.get("relitto")
		if rel != null and is_instance_valid(rel) and m.beach["t"] > 5.0:
			if _aim(rel.global_position + Vector3(0, 0.6, 0), 60.0):
				_click(MOUSE_BUTTON_LEFT)
		return
	var pp: Vector3 = m.player.global_position
	# bloccato?
	if pp.distance_to(last_pos) < 0.02 and held.get(KEY_W, false):
		stuck_t += dt
	else:
		stuck_t = maxf(0.0, stuck_t - dt * 0.5)
	last_pos = pp
	dodge_t -= dt
	if stuck_t > 1.0:
		stuck_t = 0.0
		stucks += 1
		if stucks % 4 == 0:
			dodge_dir = -dodge_dir   # costeggiare da un lato non funziona: prova l'altro
		var tgt: Vector3 = m.obj_way
		var base := atan2(-(tgt.x - pp.x), -(tgt.z - pp.z))
		detour_yaw = base + PI
		for off in [0.5, 1.0, 1.4, 1.9, 2.4]:
			var found := false
			for side in [dodge_dir, -dodge_dir]:
				var a: float = base + off * side
				var from := pp + Vector3(0, 1.0, 0)
				var to := from + Vector3(-sin(a), 0, -cos(a)) * 9.0
				if m._ray(from, to, 1).is_empty():
					detour_yaw = a
					found = true
					break
			if found:
				break
		dodge_t = 3.0
	if m.ui.boss_box.visible and not boss_seen:
		boss_seen = true
		_ev("boss: " + m.ui.boss_name.text)
		await get_tree().create_timer(3.0).timeout
		_shot("boss")
	var cap: String = m.ui.cap_l.text
	if cap != last_cap:
		last_cap = cap
		if cap != "":
			_ev("didascalia: " + cap)
			await get_tree().create_timer(0.6).timeout
			_shot("didascalia")
	shot_t -= dt
	if shot_t <= 0.0:
		shot_t = 45.0
		_shot("giro")
	# scimmia: tasti a caso
	monkey_t -= dt
	if monkey and monkey_t <= 0.0:
		monkey_t = randf_range(5.0, 14.0)
		var r := randi() % 7
		match r:
			0: _tap(KEY_ESCAPE)
			1: _tap(KEY_F)
			2: _tap(KEY_T)
			3: _click(MOUSE_BUTTON_RIGHT)
			4: _look(randf_range(-900, 900), randf_range(-300, 300))
			5: _tap(KEY_E)
			6: _tap(KEY_SPACE)
	# 1) zombie vicino e visibile: mira e spara
	var best: Dictionary = {}
	var bd := 18.0
	for z in m.zombies:
		if z["dead"]:
			continue
		var d: float = z["body"].global_position.distance_to(pp)
		if d < bd and m._sees(z["body"]):
			bd = d
			best = z
	if not best.is_empty() and m.phase == "play":
		var zp: Vector3 = best["body"].global_position
		var s: float = best["scale"]
		var aim_h := 0.35 if best["kind"] == "strisciante" else (1.55 if randf() < 0.5 else 1.1) * s
		var dry: bool = m.energy <= 0   # senza bolle: avvicinati e prendilo a pugni
		_key(KEY_W, dry and bd > 1.6)
		_key(KEY_S, not dry and bd < 3.5)
		_key(KEY_A, not dry and bd < 6.0 and int(t) % 4 < 2)
		_key(KEY_D, not dry and bd < 6.0 and int(t) % 4 >= 2)
		if m.molotovs == 0 and m.bottles > 0 and m.fuel > 0:
			_tap(KEY_C)
		# molotov: gruppo o boss a media distanza
		var near := 0
		for q in m.zombies:
			if not q["dead"] and q["body"].global_position.distance_to(zp) < 4.0:
				near += 1
		if m.molotovs > 0 and bd > 6.5 and bd < 14.0 and (near >= 2 or best["boss"]):
			molo_cd -= get_physics_process_delta_time()
			if _aim(zp + Vector3(0, 0.2, 0), 60.0) and molo_cd <= 0.0:
				molo_cd = 2.0
				_tap(KEY_G)
				_ev("molotov su %s (%d vicini) a %d m" % [best["kind"], near, int(bd)])
				get_tree().create_timer(1.3).timeout.connect(func(): _shot("molotov"))
			return
		if _aim(zp + Vector3(0, aim_h, 0), 60.0):
			if m.energy > 0:
				_click(MOUSE_BUTTON_LEFT)
			elif bd < 2.2:
				_click(MOUSE_BUTTON_RIGHT)
		return
	_key(KEY_S, false)
	# 2) prompt di interazione: premi E
	var pr: String = m.ui.prompt_l.text
	if pr.begins_with("E —") and not pr.contains("Chiudi") and not (pr in read_done):
		if pr.contains("Leggi"):
			read_done.append(pr)
		_tap(KEY_E)
		_ev("interagisco: " + m.ui.prompt_l.text)
		return
	# 3) case: vai alla porta, entra, perquisisci
	var rooms: Array = m.world.inter.get("rooms", [])
	if target_room < 0 and m.phase == "play":
		for i in rooms.size():
			if i in visited:
				continue
			var c := _room_c(rooms[i])
			if Vector2(pp.x, pp.z).distance_to(c) < 70.0:
				target_room = i
				room_t = 0.0
				_ev("vado nella stanza %d" % i)
				break
	if target_room >= 0:
		room_t += dt
		if room_t > 35.0:
			_ev("stanza %d irraggiungibile, rinuncio" % target_room)
			visited.append(target_room)
			target_room = -1
			return
		var poly := PackedVector2Array(rooms[target_room])
		var inside := Geometry2D.is_point_in_polygon(Vector2(pp.x, pp.z), poly)
		var gl := _room_goal(poly, inside)
		var goal: Vector3 = gl[0]
		if goal == Vector3.INF:
			_ev("stanza %d finita" % target_room)
			visited.append(target_room)
			target_room = -1
			return
		var d := _walk_to(goal)
		if d < 0.85:
			_key(KEY_W, false)
			_aim(gl[1], 30.0)
			near_t += dt
			if near_t > 3.0:
				near_t = 0.0
				var from: Vector3 = m.cam.global_position
				var hit: Dictionary = m._ray(from, from - m.cam.global_transform.basis.z * 2.4, 1 | 8)
				_ev("BUG? niente prompt davanti a %s (dist %.2f): il raggio colpisce %s a %s, porta/oggetto in %s, io in %s" % [str(goal), from.distance_to(goal), str(hit.get("collider")), str(hit.get("position")), str(gl[1]), str(m.player.global_position)])
				_shot("bloccato")
				visited.append(target_room)
				target_room = -1
		else:
			near_t = 0.0
		return
	# 4) oggetti vicini se servono (bolle basse o ferito)
	if m.energy < 12 or m.hp < 60:
		var near := Vector3.INF
		for pk in m.pickups:
			var n: Node3D = pk["node"]
			if n != null and is_instance_valid(n) and n.global_position.distance_to(pp) < 25.0:
				if near == Vector3.INF or n.global_position.distance_to(pp) < near.distance_to(pp):
					near = n.global_position
		if near != Vector3.INF and pick_t < 20.0:
			pick_t += dt
			_walk_to(near)
			return
	else:
		pick_t = 0.0
	# 5) obiettivo
	var obj: Vector3 = m.obj_way
	_walk_to(obj, true)


func _room_c(r: Array) -> Vector2:
	var c := Vector2.ZERO
	for p in r:
		c += p
	return c / r.size()


## Prossimo punto da raggiungere per la stanza: porta (da fuori), poi mobili e appunti non fatti.
func _room_goal(poly: PackedVector2Array, inside: bool) -> Array:
	var pp: Vector3 = m.player.global_position
	var best := Vector3.INF
	var look := Vector3.INF
	var bd := 1e9
	for it in m.world.inter.get("inter", []):
		var b: Node3D = it["body"]
		var bp := b.global_position
		var in_room := Geometry2D.is_point_in_polygon(Vector2(bp.x, bp.z), poly)
		if it["kind"] == "door":
			if inside != (it["key"] != "") or it["key"] != "" and (it["open"] or not (it["key"] in m.keys_held)):
				continue
			# porta sul bordo di questa stanza?
			var near := false
			for i in poly.size():
				var cp := Geometry2D.get_closest_point_to_segment(Vector2(bp.x, bp.z), poly[i], poly[(i + 1) % poly.size()])
				if cp.distance_to(Vector2(bp.x, bp.z)) < 1.2:
					near = true
			if not near:
				continue
		elif it["done"] or not in_room or not inside:
			continue
		var stand := bp
		if it["kind"] == "door":
			# davanti alla porta, dalla parte di fuori
			var n: Vector3 = b.global_transform.basis.z
			n.y = 0
			var c := _room_c(Array(poly))
			if n.dot(Vector3(c.x, 0, c.y) - bp) > 0:
				n = -n
			stand = bp + n.normalized() * 1.5
			if it["open"]:
				stand = bp - n.normalized() * 1.8   # già aperta: entra
				bp = stand
		else:
			var dir := Vector3(pp.x - bp.x, 0, pp.z - bp.z).normalized()
			stand = bp + dir * 1.1
		var d := stand.distance_to(pp)
		if d < bd:
			bd = d
			best = stand
			look = bp
	if best == Vector3.INF and not inside:
		var c := _room_c(Array(poly))
		var cpos := Vector3(c.x, 1.0, c.y)
		if cpos.distance_to(pp) > 2.0:
			return [cpos, cpos]
	return [best, look]


func _finish() -> void:
	_release_all()
	print("BOT ==== RIEPILOGO ====")
	for z in fps_log:
		var f: Array = fps_log[z]
		print("BOT fps %s: media %.1f  minimo %.0f  (%d campioni)" % [z, f[0] / maxf(1, f[1]), f[2], f[1]])
	print("BOT morti=%d appunti=%d kills=%d chiavi=%s fatti=%d tempo=%ds" % [deaths, reads, m.kills, str(m.keys_held), m.done.size(), int(t)])
	for e in events:
		print("BOT ev ", e)
	if quit_on_end:
		m.get_tree().quit()
	else:
		set_physics_process(false)
