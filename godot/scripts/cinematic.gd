extends Node
## Cinematica d'apertura stile trailer: sorvolo delle mappe vere dove si giocherà, con musica sinistra,
## gemiti, ululati e urla. Dopo l'ultima scena parte lo splash della spiaggia (splash.gd).
## Un tasto qualsiasi salta tutto e porta al menu.

signal finished   # finita da sola: segue la spiaggia
signal skipped    # saltata: dritti al menu

## [zona, durata, titolo, sottotitolo, didascalia, suoni a tempo [[s, nome, db, pitch], ...]]
const SHOTS := [
	["sabaudia", 7.5, "Sabaudia", "La città di fondazione", "Una torre. Una campana. Nessuno a suonarla.",
		[[1.0, "big_snap", -6.0, 0.35], [3.5, "groan1", -4.0, 0.8], [5.5, "scream", -6.0, 1.0]]],
	["bella_farnia", 6.5, "Bella Farnia", "La campagna della bonifica", "Il lago brilla di un verde che non è normale.",
		[[0.8, "groan2", -4.0, 0.7], [3.0, "radio_burst", -8.0, 1.0], [5.0, "roar", -6.0, 0.8]]],
	["colle_piuccio", 5.5, "Colle Piuccio", "Le vie dello zodiaco", "Le case sono chiuse. Da dentro.",
		[[1.2, "door", -4.0, 0.6], [3.5, "scream", -8.0, 0.8]]],
	["circeo", 6.0, "Il Bosco del Circeo", "Dentro il Parco", "Qualcosa cammina tra i lecci. Su due zampe.",
		[[0.6, "crack", -2.0, 1.0], [2.0, "howl", -2.0, 1.0], [4.5, "growl", -2.0, 0.9]]],
	["conad_notte", 5.0, "Conad Superstore", "Aperto fino alle 21", "Alle casse non c'è nessuno. Il bip continua.",
		[[1.0, "pick", -10.0, 0.5], [2.6, "scream", -4.0, 1.2], [4.0, "big_snap", -6.0, 0.5]]],
]
const FADE := 0.7

var m: Node
var cam: Camera3D
var black: ColorRect
var i := -1
var t := 0.0
var dur := 1.0
var done := false
var fired := []
var fog0 := 0.0
var a := {}   # dati della scena: centro, direzione, ecc.


func _ready() -> void:
	m = get_parent()
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	black = ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	cam = Camera3D.new()
	cam.far = 900.0
	cam.fov = 62.0
	m.add_child(cam)
	m.vm.visible = false
	m.ui.hide_menu()
	m.ui.cinema(true)
	m.ui.hud.visible = false
	m.sfx.suspense.volume_db = -3.0   # musica sinistra
	m.sfx.boss_music.volume_db = -14.0
	m.sfx.wind.volume_db = -8.0
	_next()


func _next() -> void:
	i += 1
	if i >= SHOTS.size():
		_end(false)
		return
	var sh: Array = SHOTS[i]
	m.load_zone(sh[0], null)
	m._zone_light(sh[0])
	m.env.fog_density = 0.008 if sh[0] != "circeo" else 0.02   # dall'alto la città si deve vedere
	m.world.set_grass_quality(60)
	cam.current = true
	t = 0.0
	dur = sh[1]
	fired = []
	m.ui.area(sh[2], sh[3])
	m.ui.caption("")
	var w = m.world
	match sh[0]:
		"sabaudia":
			a = {"c": w.landmark_pos}
		"bella_farnia":
			var lc := Vector3(w.lake_c.x, 0, w.lake_c.y)
			a = {"from": w.start_pos + (w.start_pos - lc).normalized() * 30.0, "to": lc}
		"colle_piuccio":
			a = {"from": Vector3(-w.half * 0.6, 0, -w.half * 0.2), "to": Vector3(w.half * 0.4, 0, w.half * 0.2)}
		"circeo":
			var r: Array = w.data["roads"][0]["p"] if w.data["roads"].size() > 0 else [[0, 0], [60, 0]]
			var p0 := Vector3(float(r[0][0]), 0, float(r[0][1]))
			var p1 := Vector3(float(r[r.size() - 1][0]), 0, float(r[r.size() - 1][1]))
			a = {"from": p0, "to": p0 + (p1 - p0).normalized() * 45.0}
		"conad_notte":
			a = {"c": w.market.get("center", Vector3.ZERO), "e": w.market.get("entrance", Vector3.ZERO)}


func _process(dt: float) -> void:
	if done or i < 0 or i >= SHOTS.size():
		return
	t += dt
	var k := clampf(t / dur, 0.0, 1.0)
	var sm := k * k * (3.0 - 2.0 * k)
	var sh: Array = SHOTS[i]
	match sh[0]:
		"sabaudia":   # giro lento intorno alla Torre, scendendo
			var ang := 0.6 + sm * 1.4
			var pos: Vector3 = a["c"] + Vector3(cos(ang) * 80.0, lerpf(70.0, 38.0, sm), sin(ang) * 80.0)
			cam.look_at_from_position(pos, a["c"] + Vector3(0, 18.0, 0))
		"bella_farnia":   # volo radente sul campo verso il lago
			var pos: Vector3 = (a["from"] as Vector3).lerp(a["to"], sm * 0.85) + Vector3(0, lerpf(40.0, 22.0, sm), 0)
			cam.look_at_from_position(pos, (a["to"] as Vector3) + Vector3(0, 0.5, 0))
		"colle_piuccio":   # dall'alto sui tetti delle ville
			var pos: Vector3 = (a["from"] as Vector3).lerp(a["to"], sm) + Vector3(0, 42.0, 0)
			cam.look_at_from_position(pos, pos + ((a["to"] as Vector3) - (a["from"] as Vector3)).normalized() * 30.0 - Vector3(0, 30.0, 0))
		"circeo":   # a passo d'uomo nel sentiero, la camera ondeggia
			var pos: Vector3 = (a["from"] as Vector3).lerp(a["to"], sm) + Vector3(sin(t * 1.7) * 0.15, 1.7 + sin(t * 3.1) * 0.05, 0)
			var dir: Vector3 = ((a["to"] as Vector3) - (a["from"] as Vector3)).normalized()
			cam.look_at_from_position(pos, pos + dir * 10.0 + Vector3(sin(t * 0.8) * 2.0, -0.3, 0))
		"conad_notte":   # davanti all'ingresso, avvicinandosi all'insegna
			var e: Vector3 = a["e"]
			var out: Vector3 = (e - (a["c"] as Vector3)).normalized()
			var pos := e + out * lerpf(45.0, 14.0, sm) + Vector3(0, lerpf(14.0, 3.0, sm), 0)
			cam.look_at_from_position(pos, e + Vector3(0, 3.5, 0))
	# didascalia a metà scena
	if t > dur * 0.35 and t < dur - FADE:
		m.ui.caption(sh[4])
	# suoni a tempo
	for j in sh[5].size():
		var ev: Array = sh[5][j]
		if t >= ev[0] and not (j in fired):
			fired.append(j)
			if ev[1] == "radio_burst":
				m.sfx.set_radio(0.9)
				get_tree().create_timer(1.6).timeout.connect(func(): m.sfx.set_radio(0.0))
			else:
				m.sfx.play(ev[1], ev[2], ev[3])
	# dissolvenze
	black.color.a = clampf(maxf(1.0 - t / FADE, (t - (dur - FADE)) / FADE), 0.0, 1.0)
	if t >= dur:
		m.ui.caption("")
		_next()


func _input(event: InputEvent) -> void:
	if done:
		return
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
		get_viewport().set_input_as_handled()
		_end(true)


func _end(skip: bool) -> void:
	if done:
		return
	done = true
	m.vm.visible = true
	m.ui.cinema(false)
	m.ui.caption("")
	m.sfx.suspense.volume_db = -80.0
	m.sfx.boss_music.volume_db = -80.0
	m.sfx.wind.volume_db = -16.0
	m.sfx.set_radio(0.0)
	m.cam.current = true
	cam.queue_free()
	if m.zone != "bella_farnia":
		m.load_zone("bella_farnia", null)
	m._zone_light("bella_farnia")
	if skip:
		skipped.emit()
	else:
		finished.emit()
	queue_free()
