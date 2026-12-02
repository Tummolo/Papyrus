extends Node
## Suoni sintetizzati all'avvio (nessun file audio): colpi, gemiti degli zombie, radio, battito.

const SR := 22050
var streams := {}
var players := []
var idx := 0
var radio: AudioStreamPlayer
var heart: AudioStreamPlayer
var wind: AudioStreamPlayer
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 99
	_build()
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	radio = _loop_player("radio", -80.0)
	heart = _loop_player("heart", -80.0)
	wind = _loop_player("wind", -16.0)
	grilli = _loop_player("grilli", -80.0)
	# gli effetti passano da un bus con un riverbero corto, acceso solo negli interni
	if AudioServer.get_bus_index("Effetti") < 0:
		AudioServer.add_bus()
		var bi := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bi, "Effetti")
		var rv := AudioEffectReverb.new()
		rv.room_size = 0.32
		rv.damping = 0.6
		rv.wet = 0.0
		rv.dry = 1.0
		AudioServer.add_bus_effect(bi, rv)
	for p in players:
		(p as AudioStreamPlayer).bus = "Effetti"
	suspense = _loop_player("suspense", -80.0)
	boss_music = _loop_player("boss", -80.0)
	mauro = AudioStreamPlayer.new()
	mauro.stream = load("res://audio/voci/mauro.wav")
	add_child(mauro)
	scharger = AudioStreamPlayer.new()
	scharger.stream = load("res://audio/voci/scharger.wav")
	add_child(scharger)
	flame = _loop_player("flame", -80.0)
	forest = AudioStreamPlayer.new()
	add_child(forest)
	# tutti i suoni d'ambiente dell'autore: ogni .wav in audio/ambiente (forest*, animal*, ...)
	var dir := DirAccess.open("res://audio/ambiente")
	if dir:
		for f in dir.get_files():
			var f2 := f.trim_suffix(".import").trim_suffix(".remap")
			if f2.ends_with(".wav") and not forest_clips.has(f2.get_basename()):
				forest_clips[f2.get_basename()] = load("res://audio/ambiente/" + f2)


var forest: AudioStreamPlayer     # suoni registrati del Bosco del Circeo (audio/ambiente)
var forest_clips := {}


func play_forest(n: String, db: float = -2.0) -> void:
	if forest_clips.has(n) and not forest.playing:
		forest.stream = forest_clips[n]
		forest.volume_db = db
		forest.pitch_scale = randf_range(0.92, 1.05)
		forest.play()


## Un suono d'ambiente a caso tra tutti quelli dell'autore.
func play_ambient(db: float) -> void:
	if forest_clips.is_empty():
		return
	play_forest(forest_clips.keys()[randi() % forest_clips.size()], db)


var scharger: AudioStreamPlayer   # la supercarica (file dell'autore)
var flame: AudioStreamPlayer      # ruggito continuo del lanciafiamme


func set_flame(on: bool) -> void:
	flame.volume_db = -3.0 if on else -80.0


var suspense: AudioStreamPlayer
var boss_music: AudioStreamPlayer
var mauro: AudioStreamPlayer
var sus_lvl := 0.0
var boss_lvl := 0.0


## La voce di Mauro: all'avvio e quando si muore.
func play_mauro() -> void:
	mauro.play()


## Musica: dissolvenza verso i livelli richiesti (0..1).
func set_music(sus: float, boss: float, dt: float) -> void:
	sus_lvl = move_toward(sus_lvl, sus, dt * 0.5)
	boss_lvl = move_toward(boss_lvl, boss, dt * 0.8)
	suspense.volume_db = linear_to_db(maxf(sus_lvl * 0.55, 0.0001))
	boss_music.volume_db = linear_to_db(maxf(boss_lvl * 0.7, 0.0001))
	wind.volume_db = -16.0 - sus_lvl * 10.0


func _loop_player(name: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = streams[name]
	p.volume_db = db
	add_child(p)
	p.play()
	return p


var grilli: AudioStreamPlayer
var grilli_lvl := 0.0
var quiete := 0.0      # secondi da quando l'ultimo nemico era vicino


## Dove siamo: riverbero negli interni; fuori i grilli, che tacciono quando un nemico è vicino
## e ricominciano solo dopo 5 s di quiete (il silenzio avverte prima della radio).
func set_place(interno: bool, nearest: float, zona: String, dt: float) -> void:
	quiete = 0.0 if nearest < 20.0 else quiete + dt
	var want := 1.0 if not interno and quiete > 5.0 and zona in ["bella_farnia", "colle_piuccio", "circeo"] else 0.0
	grilli_lvl = move_toward(grilli_lvl, want, dt * (0.25 if want > 0.0 else 1.6))
	grilli.volume_db = linear_to_db(maxf(grilli_lvl * 0.32, 0.0001))
	var bi := AudioServer.get_bus_index("Effetti")
	var rv: AudioEffectReverb = AudioServer.get_bus_effect(bi, 0)
	rv.wet = move_toward(rv.wet, 0.22 if interno else 0.0, dt * 0.6)


## Niente resti di una partita nella schermata dopo: grilli, riverbero, battito, radio e musica a zero.
func quiet() -> void:
	grilli_lvl = 0.0
	quiete = 0.0
	grilli.volume_db = -80.0
	(AudioServer.get_bus_effect(AudioServer.get_bus_index("Effetti"), 0) as AudioEffectReverb).wet = 0.0
	set_heart(0.0)
	set_radio(0.0)
	set_music(0.0, 0.0, 10.0)


func play(name: String, db: float = 0.0, pitch: float = 1.0) -> void:
	if not streams.has(name):
		return
	var p: AudioStreamPlayer = players[idx]
	idx = (idx + 1) % players.size()
	p.stream = streams[name]
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


func set_radio(level: float) -> void:
	radio.volume_db = lerpf(-60.0, -9.0, clampf(level, 0.0, 1.0)) if level > 0.01 else -80.0


func set_heart(level: float) -> void:
	heart.volume_db = lerpf(-40.0, -4.0, clampf(level, 0.0, 1.0)) if level > 0.01 else -80.0
	heart.pitch_scale = 1.0 + level * 0.4


# ------------------------------------------------------------------ sintesi

func _buf(dur: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(dur * SR))
	return b


func _tone(b: PackedFloat32Array, kind: String, f0: float, f1: float, dur: float, vol: float, delay: float = 0.0, vib: float = 0.0) -> void:
	var ph := 0.0
	var n := int(dur * SR)
	var off := int(delay * SR)
	for i in n:
		if off + i >= b.size():
			break
		var t := float(i) / n
		var f := f0 * pow(f1 / f0, t) * (1.0 + sin(i * 0.0016) * vib)
		ph += f / SR
		var s := 0.0
		match kind:
			"sine":
				s = sin(ph * TAU)
			"square":
				s = 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
			"saw":
				s = fmod(ph, 1.0) * 2.0 - 1.0
		b[off + i] += s * vol * exp(-t * 5.0)


func _noise(b: PackedFloat32Array, dur: float, vol: float, lp: float, hp: float = 0.0, delay: float = 0.0, attack: float = 0.0) -> void:
	var n := int(dur * SR)
	var off := int(delay * SR)
	var a := 1.0 - exp(-TAU * lp / SR)
	var ah := 1.0 - exp(-TAU * maxf(hp, 1.0) / SR)
	var y := 0.0
	var yh := 0.0
	for i in n:
		if off + i >= b.size():
			break
		var t := float(i) / n
		y += a * (rng.randf_range(-1.0, 1.0) - y)
		yh += ah * (y - yh)
		var s := y - yh if hp > 0.0 else y
		var env := exp(-t * 5.0)
		if attack > 0.0:
			env *= minf(1.0, t / attack)
		b[off + i] += s * vol * env * 2.0


func _wav(b: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(b.size() * 2)
	for i in b.size():
		data.encode_s16(i * 2, int(clampf(b[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = b.size()
	return w


func _build() -> void:
	var b := _buf(0.45)
	_noise(b, 0.05, 0.5, 9000.0, 2200.0, 0.045)
	_tone(b, "sine", 95.0, 40.0, 0.2, 0.45, 0.045)
	_tone(b, "sine", 280.0, 1500.0, 0.14, 0.08, 0.07)
	streams["shot"] = _wav(b)
	b = _buf(0.1)
	_noise(b, 0.06, 0.3, 5000.0, 1800.0)
	_tone(b, "square", 320.0, 120.0, 0.04, 0.08)
	streams["snap"] = _wav(b)
	b = _buf(0.06)
	_noise(b, 0.03, 0.12, 8000.0, 3000.0)
	streams["click"] = _wav(b)
	b = _buf(0.9)
	_noise(b, 0.15, 0.9, 9000.0, 1500.0)
	_tone(b, "sine", 70.0, 30.0, 0.6, 0.7)
	_noise(b, 0.7, 0.35, 900.0, 0.0, 0.05)
	streams["big_snap"] = _wav(b)
	b = _buf(0.2)
	_noise(b, 0.12, 0.35, 700.0)
	_tone(b, "sine", 150.0, 60.0, 0.14, 0.3)
	streams["punch"] = _wav(b)
	b = _buf(0.25)
	_noise(b, 0.18, 0.4, 1200.0, 200.0)
	_tone(b, "sine", 110.0, 70.0, 0.12, 0.2)
	streams["hit"] = _wav(b)
	b = _buf(0.35)
	_noise(b, 0.25, 0.6, 2500.0, 300.0)
	_tone(b, "sine", 90.0, 40.0, 0.3, 0.3)
	streams["headshot"] = _wav(b)
	b = _buf(0.6)
	_noise(b, 0.5, 0.4, 600.0, 0.0, 0.0, 0.1)
	_tone(b, "saw", 120.0, 70.0, 0.5, 0.15)
	streams["fall"] = _wav(b)
	b = _buf(0.35)
	_tone(b, "square", 160.0, 80.0, 0.2, 0.15)
	_noise(b, 0.2, 0.35, 600.0)
	streams["hurt"] = _wav(b)
	b = _buf(0.4)
	_tone(b, "sine", 600.0, 1300.0, 0.15, 0.15)
	_tone(b, "sine", 900.0, 1800.0, 0.15, 0.08, 0.06)
	streams["pick"] = _wav(b)
	b = _buf(0.3)
	_tone(b, "sine", 880.0, 1320.0, 0.15, 0.08)
	streams["saved"] = _wav(b)
	b = _buf(1.4)
	_noise(b, 1.3, 0.55, 3000.0, 150.0)
	_tone(b, "sine", 200.0, 60.0, 0.7, 0.2)
	streams["splash"] = _wav(b)
	b = _buf(1.2)
	_tone(b, "saw", 520.0, 1200.0, 0.7, 0.08)
	_noise(b, 0.4, 0.2, 1500.0, 400.0)
	_tone(b, "sine", 700.0, 1400.0, 0.35, 0.08, 0.45)
	streams["attach"] = _wav(b)
	b = _buf(0.1)
	_noise(b, 0.08, 0.12, 900.0)
	streams["step"] = _wav(b)
	b = _buf(0.1)
	_noise(b, 0.08, 0.16, 2000.0, 400.0)
	streams["step_hard"] = _wav(b)
	b = _buf(0.16)   # passo su un pavimento di casa: tonfo sordo e scricchiolio
	_tone(b, "sine", 110.0, 70.0, 0.09, 0.22)
	_noise(b, 0.05, 0.1, 1200.0, 200.0)
	streams["step_wood"] = _wav(b)
	b = _buf(4.0)    # grilli (SYS-ATM-01): tre, ognuno col suo ritmo, e pause vere
	for g in 3:
		var tq := rng.randf() * 0.4
		while tq < 3.8:
			for s in 3:
				_tone(b, "sine", 4100.0 + g * 310.0, 4050.0 + g * 310.0, 0.018, 0.035, tq + s * 0.03)
			tq += 0.36 + g * 0.11 + rng.randf() * 0.08
	streams["grilli"] = _wav(b, true)
	# gemiti: dente di sega basso con vibrato, filtrato, che cresce e cala
	for k in 3:
		b = _buf(1.5)
		var f := 70.0 + k * 18.0
		var ph := 0.0
		var y := 0.0
		for i in b.size():
			var t := float(i) / b.size()
			ph += f * (1.0 + sin(i * 0.0009 * (k + 1)) * 0.08 - t * 0.2) / SR
			var s := fmod(ph, 1.0) * 2.0 - 1.0 + rng.randf_range(-0.6, 0.6)
			y += 0.12 * (s - y)
			b[i] = y * sin(t * PI) * 0.9
		streams["groan%d" % k] = _wav(b)
	b = _buf(0.7)
	_noise(b, 0.6, 0.5, 1400.0, 250.0, 0.0, 0.15)
	_tone(b, "saw", 140.0, 90.0, 0.5, 0.25)
	streams["bite"] = _wav(b)
	# radio: fruscio con scariche, in loop
	b = _buf(1.6)
	var y2 := 0.0
	for i in b.size():
		y2 += 0.5 * (rng.randf_range(-1.0, 1.0) - y2)
		var crack := 1.0 if rng.randf() < 0.002 else 0.0
		b[i] = y2 * (0.35 + 0.25 * sin(i * 0.0021)) + crack * rng.randf_range(-0.9, 0.9)
	streams["radio"] = _wav(b, true)
	# battito cardiaco in loop
	b = _buf(0.9)
	_tone(b, "sine", 60.0, 40.0, 0.12, 0.7)
	_tone(b, "sine", 55.0, 38.0, 0.12, 0.55, 0.22)
	streams["heart"] = _wav(b, true)
	# porte, mobili, ruggito, scoppio
	b = _buf(0.9)
	_tone(b, "saw", 180.0, 140.0, 0.8, 0.05, 0.0, 0.4)
	_noise(b, 0.3, 0.2, 900.0, 0.0, 0.5)
	streams["door"] = _wav(b)
	b = _buf(0.5)
	for k in 4:
		_noise(b, 0.08, 0.25, 2500.0, 500.0, k * 0.1)
	streams["search"] = _wav(b)
	b = _buf(0.3)
	_tone(b, "square", 900.0, 600.0, 0.05, 0.08)
	_noise(b, 0.1, 0.2, 3000.0, 1000.0, 0.05)
	streams["locked"] = _wav(b)
	b = _buf(2.2)
	_tone(b, "saw", 60.0, 38.0, 2.0, 0.6, 0.0, 0.3)
	_noise(b, 1.8, 0.5, 700.0, 80.0, 0.0, 0.2)
	streams["roar"] = _wav(b)
	b = _buf(1.0)
	_noise(b, 0.9, 0.9, 1800.0, 60.0)
	_tone(b, "sine", 80.0, 30.0, 0.7, 0.6)
	streams["explode"] = _wav(b)
	# ---- suoni propri delle tre forme della chela
	b = _buf(0.35)   # bolla: schiocco liquido che sale e scoppia
	_tone(b, "sine", 260.0, 1400.0, 0.09, 0.35)
	_noise(b, 0.08, 0.5, 9000.0, 3000.0, 0.08)
	_tone(b, "sine", 120.0, 50.0, 0.2, 0.3, 0.08)
	streams["bolla"] = _wav(b)
	b = _buf(2.2)    # doppietta satanica: boato, poi un accordo di tritono che scende e un ringhio sotto
	_tone(b, "sine", 75.0, 28.0, 0.9, 0.9)
	_noise(b, 0.18, 1.0, 7000.0, 200.0)
	_noise(b, 1.1, 0.35, 900.0, 40.0, 0.05)
	_noise(b, 0.4, 0.15, 1500.0, 200.0, 0.55)
	_tone(b, "saw", 110.0, 55.0, 1.6, 0.16, 0.08, 0.04)          # la
	_tone(b, "saw", 155.56, 77.78, 1.6, 0.13, 0.08, 0.04)        # re diesis: il tritono, «diabolus in musica»
	_tone(b, "square", 55.0, 27.5, 1.8, 0.12, 0.1, 0.08)         # ringhio cupo
	_noise(b, 1.2, 0.12, 400.0, 60.0, 0.6, 0.3)                  # rantolo che si spegne
	streams["shotgun"] = _wav(b)
	b = _buf(0.5)    # pompa e chela che "mastica" le cartucce
	_noise(b, 0.05, 0.6, 5000.0, 1200.0)
	_tone(b, "square", 400.0, 250.0, 0.04, 0.12)
	_noise(b, 0.06, 0.7, 4000.0, 900.0, 0.22)
	_tone(b, "square", 300.0, 180.0, 0.05, 0.12, 0.22)
	streams["pump"] = _wav(b)
	b = _buf(1.0)    # accensione del lanciafiamme: soffio e una risata d'inferno che sale
	_noise(b, 0.6, 0.6, 2500.0, 150.0, 0.0, 0.4)
	_tone(b, "sine", 90.0, 160.0, 0.5, 0.2)
	for k in 5:
		_tone(b, "saw", 180.0 - k * 12.0, 260.0 - k * 15.0, 0.1, 0.1, 0.35 + k * 0.11, 0.1)   # «ah-ah-ah» demoniaco
	streams["flame_start"] = _wav(b)
	b = _buf(2.0)    # ruggito del getto (loop) con un bordone di tritono e un respiro che sussurra
	_noise(b, 2.0, 0.35, 1200.0, 90.0)
	for k in 30:
		_noise(b, 0.03, rng.randf_range(0.15, 0.35), 3500.0, 800.0, rng.randf() * 1.95)
	_tone(b, "saw", 73.42, 73.42, 2.0, 0.07, 0.0, 0.02)     # re
	_tone(b, "saw", 103.83, 103.83, 2.0, 0.06, 0.0, 0.02)   # sol diesis: tritono
	_noise(b, 2.0, 0.08, 2200.0, 1200.0, 0.0, 0.8)          # sussurro
	streams["flame"] = _wav(b, true)
	b = _buf(2.4)    # cecchino satanico: schiocco supersonico, eco, poi una campana stonata in tritono
	_noise(b, 0.03, 1.0, 12000.0, 1500.0)
	_tone(b, "sine", 140.0, 40.0, 0.35, 0.8)
	_noise(b, 0.25, 0.6, 3000.0, 150.0, 0.01)
	_noise(b, 1.4, 0.22, 700.0, 60.0, 0.25, 0.1)
	_noise(b, 0.6, 0.1, 1200.0, 100.0, 0.9, 0.05)
	_tone(b, "sine", 440.0, 436.0, 2.0, 0.12, 0.05, 0.01)    # la
	_tone(b, "sine", 622.25, 616.0, 2.0, 0.1, 0.05, 0.01)    # re diesis
	_tone(b, "saw", 55.0, 41.0, 1.5, 0.08, 0.2, 0.06)        # ringhio lontano
	streams["sniper"] = _wav(b)
	b = _buf(0.22)   # otturatore: clac metallico doppio
	_noise(b, 0.025, 0.8, 7000.0, 1800.0)
	_tone(b, "square", 900.0, 600.0, 0.02, 0.12)
	_noise(b, 0.04, 0.6, 5000.0, 1200.0, 0.08)
	_tone(b, "square", 700.0, 420.0, 0.03, 0.1, 0.08)
	streams["bolt"] = _wav(b)
	b = _buf(0.7)    # bossolo d'ottone che rimbalza a terra
	for k in 4:
		_tone(b, "sine", 3200.0 - k * 200.0, 3000.0 - k * 200.0, 0.06, 0.25 / (k + 1), 0.12 + k * 0.11 - k * k * 0.01)
		_noise(b, 0.01, 0.2 / (k + 1), 9000.0, 3000.0, 0.12 + k * 0.11 - k * k * 0.01)
	streams["casing"] = _wav(b)
	b = _buf(0.45)   # la chela cambia forma: scricchiolio di guscio
	for k in 6:
		_noise(b, 0.02, 0.6, 6000.0, 1500.0, k * 0.05 + rng.randf() * 0.02)
	_tone(b, "saw", 140.0, 70.0, 0.35, 0.15)
	streams["claw_switch"] = _wav(b)
	b = _buf(0.9)    # siringa: stantuffo che cigola e liquido iniettato
	_tone(b, "sine", 1800.0, 2300.0, 0.25, 0.08, 0.0, 0.02)
	_noise(b, 0.6, 0.25, 3000.0, 600.0, 0.25, 0.3)
	streams["syringe"] = _wav(b)
	# ---- Bosco del Circeo: ululato, rami spezzati, ringhio, e l'urlo del diavolo di Aniele
	b = _buf(3.2)
	_tone(b, "sine", 330.0, 620.0, 1.2, 0.35, 0.0, 0.015)
	_tone(b, "sine", 620.0, 260.0, 1.8, 0.35, 1.2, 0.02)
	_tone(b, "saw", 165.0, 130.0, 3.0, 0.05, 0.0, 0.02)
	streams["howl"] = _wav(b)
	b = _buf(0.5)
	_noise(b, 0.04, 0.9, 5000.0, 700.0)
	_noise(b, 0.03, 0.6, 4000.0, 500.0, 0.12)
	_noise(b, 0.3, 0.15, 800.0, 100.0, 0.15)
	streams["crack"] = _wav(b)
	b = _buf(1.6)
	_tone(b, "saw", 70.0, 55.0, 1.5, 0.45, 0.0, 0.08)
	_noise(b, 1.4, 0.3, 500.0, 40.0)
	streams["growl"] = _wav(b)
	b = _buf(1.8)    # urlo del diavolo: voce distorta, bassa, con armoniche e graffio
	_tone(b, "saw", 140.0, 70.0, 1.7, 0.55, 0.0, 0.05)
	_tone(b, "square", 210.0, 105.0, 1.6, 0.2, 0.02, 0.06)
	_tone(b, "sine", 55.0, 35.0, 1.7, 0.6)
	_noise(b, 1.6, 0.5, 3000.0, 300.0, 0.0, 0.1)
	streams["urlo"] = _wav(b)
	if ResourceLoader.exists("res://audio/urlo_demoniaco.wav"):   # l'urlo vero dell'autore (media/originali/urlo.opus)
		streams["urlo"] = load("res://audio/urlo_demoniaco.wav")
	b = _buf(1.6)    # urlo umano lontano (per il trailer e gli eventi)
	_tone(b, "saw", 620.0, 900.0, 0.5, 0.3, 0.0, 0.04)
	_tone(b, "saw", 900.0, 380.0, 1.0, 0.3, 0.5, 0.06)
	_noise(b, 1.4, 0.25, 4500.0, 900.0, 0.0, 0.05)
	streams["scream"] = _wav(b)
	b = _buf(2.4)    # bomba di cavitazione
	_tone(b, "sine", 55.0, 20.0, 2.0, 1.0)
	_noise(b, 0.25, 1.0, 9000.0, 300.0)
	_noise(b, 2.2, 0.5, 700.0, 25.0, 0.05)
	_tone(b, "sine", 2200.0, 600.0, 1.2, 0.12, 0.05)
	streams["superblast"] = _wav(b)
	b = _buf(0.5)   # mazzo di carte che frulla
	for k in 14:
		_noise(b, 0.012, 0.5, 9000.0, 2500.0, k * 0.03)
	_tone(b, "sine", 900.0, 1600.0, 0.25, 0.06, 0.2)
	streams["cards"] = _wav(b)
	b = _buf(0.7)   # bottiglia che si rompe + vampata
	_noise(b, 0.12, 0.6, 12000.0, 4000.0)
	_tone(b, "sine", 2400.0, 1800.0, 0.08, 0.12, 0.01)
	_tone(b, "sine", 3100.0, 2600.0, 0.06, 0.08, 0.04)
	_noise(b, 0.6, 0.5, 900.0, 60.0, 0.08, 0.05)
	streams["molotov"] = _wav(b)
	b = _buf(2.0)   # crepitio del fuoco (loop)
	_noise(b, 2.0, 0.25, 700.0, 80.0)
	for k in 40:
		_noise(b, 0.015, rng.randf_range(0.2, 0.5), 6000.0, 1500.0, rng.randf() * 1.98)
	streams["fire"] = _wav(b, true)
	# musica di suspense: bordone basso, cluster dissonante, note di pianoforte isolate (loop 8 s)
	b = _buf(8.0)
	var n := b.size()
	var ph1 := 0.0
	var ph2 := 0.0
	var yl := 0.0
	for i in n:
		var t := float(i) / SR
		ph1 += 55.0 / SR
		ph2 += 58.3 / SR
		var saw := (fmod(ph1, 1.0) + fmod(ph2, 1.0)) - 1.0
		yl += 0.02 * (saw - yl)
		var sw := 0.5 + 0.5 * sin(TAU * t / 8.0)
		var cl := (sin(TAU * 1046.5 * t) + sin(TAU * 1108.7 * t)) * 0.02 * sw
		b[i] = yl * 0.55 + cl
	for k in 6:
		var f: float = [233.1, 246.9, 220.0, 311.1, 207.7, 233.1][k]
		_tone(b, "sine", f, f, 1.3, 0.22, 0.4 + k * 1.27)
		_tone(b, "sine", f * 2.0, f * 2.0, 0.8, 0.06, 0.4 + k * 1.27)
	streams["suspense"] = _wav(b, true)
	# musica dei boss: pulsazione bassa e colpi (loop 4 s)
	b = _buf(4.0)
	n = b.size()
	ph1 = 0.0
	yl = 0.0
	for i in n:
		var t := float(i) / SR
		ph1 += 46.0 / SR
		var pulse := 1.0 if fmod(t, 0.25) < 0.16 else 0.25
		yl += 0.05 * ((fmod(ph1, 1.0) * 2.0 - 1.0) - yl)
		b[i] = yl * 0.6 * pulse
	for k in 4:
		_noise(b, 0.35, 0.6, 500.0, 40.0, k * 1.0)
		_tone(b, "square", 110.0, 104.0, 0.4, 0.12, k * 1.0 + 0.5)
		_tone(b, "square", 116.5, 110.0, 0.4, 0.1, k * 1.0 + 0.5)
	streams["boss"] = _wav(b, true)
	# vento nella nebbia
	b = _buf(4.0)
	var y3 := 0.0
	for i in b.size():
		y3 += 0.02 * (rng.randf_range(-1.0, 1.0) - y3)
		var t := float(i) / b.size()
		b[i] = y3 * (2.2 + 1.4 * sin(t * TAU)) * 1.2
	streams["wind"] = _wav(b, true)
