extends Node
## Prove automatiche con esito (--auto=suite --test=NOME --dir=CARTELLA).
## Ogni prova usa gli input del giocatore (tasti, clic) dove conta, controlla lo stato del gioco
## e stampa "PROVA nome: ok/NO ..." per ogni controllo e alla fine "ESITO nome: OK" o "FALLITO".
## Le lancia tutte godot/tools/prova_tutto.sh, una per processo.

const Bot = preload("res://scripts/bot.gd")
const World = preload("res://scripts/world.gd")
const Creatures = preload("res://scripts/creatures.gd")

var m: Node
var test := ""
var shot_dir := ""
var fails := []
var t0 := 0
var held := {}


func _ready() -> void:
	m = get_parent()
	_run.call_deferred()


func _run() -> void:
	await _wait(1.0)
	t0 = Time.get_ticks_msec()
	print("PROVA %s: inizio" % test)
	if test.begins_with("zona_"):
		await t_zona(test.substr(5))
	elif test.begins_with("boss_"):
		await t_boss(test.substr(5))
	elif test.begins_with("libero_"):
		await t_libero(test.substr(7))
	elif test.begins_with("osserva_"):
		await t_osserva(test.substr(8))
	elif has_method("t_" + test):
		await call("t_" + test)
	else:
		_check(false, "prova sconosciuta")
	_finish()


# ------------------------------------------------------------------ strumenti

func _check(ok: bool, what: String) -> bool:
	print("PROVA %s: %s %s" % [test, "ok" if ok else "NO", what])
	if not ok:
		fails.append(what)
	return ok


func _info(what: String) -> void:
	print("PROVA %s: -- %s" % [test, what])


func _finish() -> void:
	_release_all()
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	if fails.is_empty():
		print("ESITO %s: OK (%.0f s)" % [test, secs])
	else:
		print("ESITO %s: FALLITO (%.0f s) — %s" % [test, secs, "; ".join(fails)])
	await _wait(0.3)
	m.get_tree().quit(0 if fails.is_empty() else 1)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Aspetta finché cond è vera o scade il tempo. Ritorna cond.
func _until(cond: Callable, timeout: float, each_frame: Callable = Callable()) -> bool:
	var t := 0.0
	while t < timeout:
		if cond.call():
			return true
		if each_frame.is_valid():
			each_frame.call()
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return cond.call()


func _shot(tag: String) -> void:
	if shot_dir == "":
		return
	# si aspetta un fotogramma disegnato, ma al massimo 2 s: se la finestra non si vede
	# (schermo intero coperto) macOS smette di disegnarla e l'attesa non finirebbe mai
	var st := {"drawn": false}
	var cb := func(): st["drawn"] = true
	RenderingServer.frame_post_draw.connect(cb, CONNECT_ONE_SHOT)
	var t := 0.0
	while not st["drawn"] and t < 2.0:
		await get_tree().create_timer(0.05, true, false, true).timeout
		t += 0.05
	if not st["drawn"]:
		RenderingServer.frame_post_draw.disconnect(cb)
		print("PROVA %s: -- foto %s saltata (finestra non disegnata)" % [test, tag])
		return
	var path := "%s/%s_%s.png" % [shot_dir, test, tag]
	m.get_viewport().get_texture().get_image().save_png(path)
	print("PROVA %s: foto %s" % [test, path])


func _key(k: int, down: bool) -> void:
	held[k] = down
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func _press(k: int) -> void:
	# si aspettano fotogrammi disegnati: gli input arrivano al gioco una volta per fotogramma
	_key(k, true)
	await _render_frames(2)
	_key(k, false)
	await _render_frames(2)


func _render_frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _click(b: int) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = true
	Input.parse_input_event(e)
	await _render_frames(2)
	var u := InputEventMouseButton.new()
	u.button_index = b
	u.pressed = false
	Input.parse_input_event(u)
	await _frames(1)


func _release_all() -> void:
	for k in held.keys():
		if held[k]:
			_key(k, false)


func _look_at(p: Vector3) -> void:
	var d: Vector3 = p - m.cam.global_position
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.3, 1.3)


func _teleport(p: Vector3) -> void:
	m.player.global_position = Vector3(p.x, 0.05, p.z)
	m.player.velocity = Vector3.ZERO


func _god() -> void:
	m.hp = 100.0


## Mette il giocatore davanti a un oggetto interattivo finché il mirino lo inquadra davvero.
func _face(it: Dictionary) -> bool:
	var body: Node3D = it["body"]
	var c := body.global_position
	for ch in body.get_children():
		if ch is CollisionShape3D:
			c = (ch as CollisionShape3D).global_position
			break
	for dist in [1.2, 1.7, 0.9]:
		for k in 8:
			var a := TAU * k / 8.0
			_teleport(c + Vector3(cos(a), 0, sin(a)) * dist)
			await _frames(2)
			_look_at(c)
			await _frames(3)
			_god()
			if not m.looking.is_empty() and m.looking.get("id", "") == it["id"]:
				return true
	return false


func _find(kind: String, pred: Callable = Callable()) -> Dictionary:
	for it in m.world.inter.get("inter", []):
		if it["kind"] == kind and (not pred.is_valid() or pred.call(it)):
			return it
	return {}


func _boss() -> Dictionary:
	for z in m.zombies:
		if z["boss"] and not z["dead"]:
			return z
	return {}


func _avg_fps(secs: float) -> Vector2:
	var s := 0.0
	var n := 0
	var lo := 999.0
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		var f := Engine.get_frames_per_second()
		s += f
		n += 1
		lo = minf(lo, f)
		t += get_process_delta_time()
	return Vector2(s / maxf(1, n), lo)


# ------------------------------------------------------------------ prove

## Splash all'avvio, un tasto lo salta, si arriva al menu con la voce di Mauro.
func t_avvio() -> void:
	m._splash()
	await _wait(2.0)
	_check(m.splash_node != null and is_instance_valid(m.splash_node), "lo splash compare")
	_check(m.sfx.mauro.stream != null and m.sfx.mauro.stream.get_length() > 0.5, "la voce di Mauro è caricata (%.1f s)" % m.sfx.mauro.stream.get_length())
	_check(m.sfx.forest_clips.size() >= 7, "suoni d'ambiente dell'autore caricati (%d): %s" % [m.sfx.forest_clips.size(), ", ".join(m.sfx.forest_clips.keys())])
	await _wait(9.0)
	await _shot("splash")
	await _press(KEY_SPACE)
	await _wait(0.6)
	_check(m.splash_node == null or not is_instance_valid(m.splash_node), "un tasto salta lo splash")
	_check(m.phase == "menu" and m.ui.menu.visible, "si arriva al menu")
	await _shot("menu")


## Prologo 1.2: spiaggia con la chela, colpo al relitto, frattura verso il campo, spaventi, lago,
## filmato (la chela torna mano per un istante, poi la voce), si gioca a Bella Farnia.
func t_prologo() -> void:
	m.new_game()
	await _wait(1.0)
	_check(m.phase == "intro" and m.beach_on, "si parte sulla spiaggia del falso risveglio")
	_check(m.has_claw, "la chela c'è già, prima del lago")
	await _wait(5.5)
	_check(m.ui.obj_l.text.contains("relitto"), "obiettivo: prova la chela sul relitto")
	await _shot("spiaggia")
	var rel = m.beach["relitto"]
	var e0: int = m.energy
	var broke := false
	for tries in 3:
		_look_at(rel.global_position + Vector3(0, 0.6, 0))
		await _render_frames(3)
		await _click(MOUSE_BUTTON_LEFT)
		broke = await _until(func(): return m.beach_t >= 0.0, 1.5)
		if broke:
			break
	_info("bolle sparate: %d" % (e0 - m.energy))
	_check(broke, "la bolla distrugge il relitto")
	await _wait(2.5)
	await _shot("frattura")
	var field := await _until(func(): return not m.beach_on, 6.0)
	_check(field and m.world.visible, "la spiaggia diventa il campo di cocomeri")
	await _wait(1.0)
	await _shot("campo")
	var st := {"scare": 0, "hand": false}   # le lambda non modificano le variabili locali: si usa un dizionario
	var walk := func() -> void:
		_god()
		var lc: Vector2 = m.world.lake_c
		_look_at(Vector3(lc.x, m.cam.global_position.y, lc.y))
		if not held.get(KEY_W, false):
			_key(KEY_W, true)
			_key(KEY_SHIFT, true)
		st["scare"] = maxi(st["scare"], m.scare)
	var reached := await _until(func(): return m.phase == "cut", 240.0, walk)
	_release_all()
	_check(reached, "si arriva al lago e parte il filmato")
	_check(st["scare"] >= 3, "scattano gli spaventi del prologo (fase %d)" % st["scare"])
	var st2 := {"lost": false}
	await _wait(4.0)
	_check(not m.has_claw and m.right_on, "nel ricordo del lago Aniele ha ancora due mani")
	await _shot("filmato_discesa")
	await _until(func(): return m.cut_said.size() >= 5, 30.0, func(): pass)
	_check(String(m.ui.cap_l.text).contains("GAMBERO"), "il gambero parla con Aniele (%s)" % m.ui.cap_l.text)
	await _shot("filmato_gambero")
	await _until(func(): return m.cut_stage >= 3, 25.0, func(): pass)
	await _wait(0.3)
	await _shot("filmato_sparo")
	await _until(func(): return m.cut_stage >= 6, 12.0, func(): pass)
	await _wait(0.4)
	await _shot("filmato_testa")
	await _until(func(): return m.cut_stage >= 8, 12.0, func(): pass)
	_check(m.cut_t > 40.0, "il filmato del lago dura (%d s fino alla chela)" % int(m.cut_t))
	_check(m.has_claw, "nel ricordo la chela del gambero si innesta sul moncherino")
	await _shot("filmato_chela")
	await _until(func(): return m.cut_stage >= 9, 12.0)
	_check(m.ui.cap_l.text.contains("storia per la tua ferita"), "la voce: «Ti ho dato una storia per la tua ferita»")
	await _shot("filmato_voce")
	await _press(KEY_SPACE)
	await _press(KEY_SPACE)
	var played := await _until(func(): return m.phase == "play", 15.0)
	_check(played and m.zone == "bella_farnia", "dopo il filmato si gioca a Bella Farnia")
	_check(m.has_claw, "Aniele ha la chela")


## Una zona: contenuti presenti, freccia sulle strade, porte, mobili, appunti, chiave della villa.
func t_zona_nuova(id: String) -> void:
	m.start_zone(id, false)
	await _wait(3.0)
	_check(m.phase == "play" and m.zone == id, "la zona %s si carica" % id)
	await _shot("arrivo")


func t_zona(id: String) -> void:
	if id in ["conad", "conad_notte", "circeo"]:
		await t_zona_nuova(id)
		return
	m.start_zone(id, false)
	await _wait(2.5)
	_god()
	var alive := 0
	for z in m.zombies:
		alive += 0 if z["dead"] else 1
	_check(alive > 5, "ci sono zombie (%d)" % alive)
	_check(m.pickups.size() > 0, "ci sono oggetti da raccogliere (%d)" % m.pickups.size())
	var inter: Array = m.world.inter.get("inter", [])
	_check(inter.size() > 3, "ci sono interni visitabili (%d oggetti interattivi)" % inter.size())
	_check(m.ui.obj_l.text != "", "c'è un obiettivo: %s" % m.ui.obj_l.text)
	var far: bool = m.player.global_position.distance_to(m.obj_target) > 40.0
	if far:
		var pp: Vector3 = m.player.global_position
		var r: PackedVector2Array = m.world.route(Vector2(pp.x, pp.z), Vector2(m.obj_target.x, m.obj_target.z))
		var rl := 0.0
		for i in r.size() - 1:
			rl += r[i].distance_to(r[i + 1])
		_info("giocatore (%d,%d) obiettivo (%d,%d) linea d'aria %d m, strada %d m (%d nodi), primo nodo a %d m" % [pp.x, pp.z, m.obj_target.x, m.obj_target.z, pp.distance_to(m.obj_target), rl, r.size(), Vector2(pp.x, pp.z).distance_to(r[0]) if r.size() > 0 else -1])
		_check(m.obj_way.distance_to(m.obj_target) > 1.0, "la freccia segue le strade (punto intermedio)")
	await _shot("arrivo")
	# porta
	var door := _find("door", func(it): return it["key"] == "" and not it["open"])
	if _check(not door.is_empty(), "c'è una porta d'ingresso"):
		if _check(await _face(door), "si inquadra la porta"):
			await _press(KEY_E)
			await _wait(0.8)
			_check(door["open"], "E apre la porta")
			await _shot("porta")
	# mobile
	var cont := _find("container", func(it): return not it["done"] and not str(it["loot"]).contains("chiave"))
	if _check(not cont.is_empty(), "c'è un mobile da perquisire"):
		if _check(await _face(cont), "si inquadra il mobile"):
			var before: float = m.energy + m.hp + m.bottles + m.fuel
			m.hp = 50.0
			before = m.energy + m.hp + m.bottles + m.fuel
			await _press(KEY_E)
			await _wait(0.5)
			_check(cont["done"], "E perquisisce il mobile")
			_check(m.energy + m.hp + m.bottles + m.fuel > before, "il mobile dà qualcosa (%s)" % str(cont["loot"]))
			await _shot("mobile")
			_god()
	# appunto
	var note := _find("note")
	if _check(not note.is_empty(), "c'è un appunto"):
		if _check(await _face(note), "si inquadra l'appunto"):
			await _press(KEY_E)
			await _wait(0.6)
			_check(m.phase == "read", "E apre l'appunto: %s" % str(note.get("title", "")))
			await _shot("appunto")
			await _press(KEY_E)
			await _wait(0.4)
			_check(m.phase == "play", "E chiude l'appunto")
	# chiave della villa e porta chiusa
	var keyc := _find("container", func(it): return str(it["loot"]).contains("chiave_villa"))
	var locked := _find("door", func(it): return it["key"] != "")
	if not locked.is_empty():
		if _check(await _face(locked), "si inquadra la porta chiusa a chiave"):
			await _press(KEY_E)
			await _wait(0.5)
			_check(not locked["open"], "senza chiave la porta resta chiusa")
		if _check(not keyc.is_empty(), "la chiave della villa è in un mobile"):
			if _check(await _face(keyc), "si inquadra il mobile con la chiave"):
				await _press(KEY_E)
				await _wait(0.4)
				_check(String(locked["key"]) in m.keys_held, "si prende la chiave")
		if await _face(locked):
			await _press(KEY_E)
			await _wait(0.8)
			_check(locked["open"], "con la chiave la porta si apre")
			await _shot("villa")
	else:
		_info("nessuna porta chiusa a chiave in questa zona")


## Un boss intero giocato dal bot (senza tasti a caso): deve vincere, poi l'uscita si apre o arriva la fine.
func t_boss(id: String) -> void:
	# boss_<zona>_solo: gli altri morti della zona sono tolti, per separare la difficoltà del boss da quella della folla
	var solo := id.ends_with("_solo")
	if solo:
		id = id.trim_suffix("_solo")
	m.zone = id
	m.start_zone(id, false)
	m._test_boss()
	await _wait(1.0)
	var b := _boss()
	if not _check(not b.is_empty(), "il boss c'è"):
		return
	if solo:
		for z in m.zombies:
			if not z["boss"]:
				z["dead"] = true
				(z["body"] as Node3D).global_position.y = -80.0
	# diagnosi: ogni calo di salute con la distanza del boss e del morto più vicino
	var danni := {"boss_vicino": 0.0, "morto_vicino": 0.0, "altro": 0.0, "hp": float(m.hp)}
	var diag := func():
		var hp_prima: float = danni["hp"]
		if m.hp < hp_prima - 0.01:
			var pp: Vector3 = m.player.global_position
			var db: float = (b["body"] as Node3D).global_position.distance_to(pp)
			var dz := 99.0
			for z in m.zombies:
				if not z["dead"] and not z["boss"]:
					dz = minf(dz, (z["body"] as Node3D).global_position.distance_to(pp))
			var k := "morto_vicino" if dz < 2.2 else ("boss_vicino" if db < 9.5 else "altro")
			danni[k] = float(danni[k]) + (hp_prima - m.hp)
		danni["hp"] = float(m.hp)   # in un Dictionary: la funzione anonima vede le modifiche (una variabile locale no)
	var kind: String = b["kind"]
	var bot: Node = Bot.new()
	bot.monkey = false
	bot.quit_on_end = false
	bot.time_limit = 170.0
	bot.shot_dir = shot_dir
	m.add_child(bot)
	var st := {"bar": false, "name": false}
	await _until(func(): return b["dead"] or m.phase == "dead" or m.phase == "won", 170.0, func():
		diag.call()
		if m.ui.boss_box.visible:
			st["bar"] = true
			st["name"] = m.ui.boss_name.text == String(Creatures.TYPES[kind]["name"]).to_upper()
	)
	_check(st["bar"], "compare la barra del boss")
	_check(st["name"], "la barra mostra il nome del boss")
	_check(b["dead"], "il boss viene abbattuto (tempo %.0f s, salute rimasta %d, bolle %d)" % [(Time.get_ticks_msec() - t0) / 1000.0, m.hp, m.energy])
	_check(m.phase != "dead", "il giocatore sopravvive")
	_info("salute finale %d, bolle %d, tempo %.0f s" % [m.hp, m.energy, (Time.get_ticks_msec() - t0) / 1000.0])
	_info("danni subiti: dal boss %.0f, dai morti a contatto %.0f, altro %.0f%s" % [danni["boss_vicino"], danni["morto_vicino"], danni["altro"], " (solo il boss)" if solo else ""])
	if b["dead"]:
		await _shot("vinto")
		if id == "sabaudia":
			_check(await _until(func(): return m.phase == "won", 8.0), "dopo l'ultimo boss arriva la fine")
			await _shot("fine")
		else:
			bot.set_physics_process(false)
			await _wait(1.0)
			_teleport(m.world.exit_pos)
			await _wait(1.0)
			_check(m.zone == String(World.ZONES[id]["next"]), "con il boss a terra l'uscita porta alla zona dopo")
	bot.set_physics_process(false)
	bot._release_all()


## Raccolta di bottiglia e benzina, C crea la molotov, G la lancia, lo zombie brucia.
func t_molotov() -> void:
	m.start_zone("colle_piuccio", false)
	await _wait(2.0)
	_god()
	var pp: Vector3 = m.player.global_position
	m._make_pickup("bottiglia", pp + Vector3(0.3, 0, 0), 990)
	m._make_pickup("benzina", pp + Vector3(-0.3, 0, 0), 991)
	await _wait(0.6)
	_check(m.bottles == 1 and m.fuel == 1, "si raccolgono bottiglia e benzina passandoci sopra")
	await _press(KEY_C)
	_check(m.molotovs == 1 and m.bottles == 0 and m.fuel == 0, "C crea la molotov")
	var fwd: Vector3 = -m.player.global_transform.basis.z
	fwd.y = 0
	var zp: Vector3 = m.player.global_position + fwd.normalized() * 9.0
	var z: Dictionary = m._make_zombie("contadino", zp, 980)
	await _wait(0.3)
	var hp0: float = z["hp"]
	_look_at(z["body"].global_position + Vector3(0, -0.5, 0))
	await _frames(3)
	await _press(KEY_G)
	_check(m.molotovs == 0, "G lancia la molotov")
	var lit := await _until(func(): return m.fires.size() > 0, 3.0, func(): _god())
	_check(lit, "la molotov si rompe e accende una pozza di fuoco")
	await _wait(0.6)
	await _shot("fuoco")
	var burned := await _until(func(): return z["dead"] or z["hp"] < hp0, 6.0, func(): _god())
	_check(burned, "lo zombie prende fuoco e perde salute (%d -> %d)" % [hp0, z["hp"]])
	_info("fuoco attivi: %d" % m.fires.size())


## Salvataggio e caricamento: zona, salute, bolle, molotov, porte aperte, posizione.
func t_salvataggio() -> void:
	m.start_zone("sabaudia", false)
	await _wait(2.0)
	m.hp = 57.0
	m.energy = 33
	m.bottles = 2
	m.fuel = 1
	m.molotovs = 1
	var door := _find("door", func(it): return it["key"] == "")
	if not door.is_empty():
		m._set_door(door, true, false)
	_teleport(m.player.global_position + Vector3(3, 0, 2))
	await _frames(5)
	var pos: Vector3 = m.player.global_position
	m.save_game(true)
	_check(FileAccess.file_exists(m.TEST_SAVE_PATH), "il salvataggio viene scritto (file di prova)")
	_check(not FileAccess.file_exists(m.SAVE_PATH) or m.save_path != m.SAVE_PATH, "il salvataggio vero non viene toccato")
	m.main_menu()
	await _wait(1.0)
	m.save_cache = m._read_save()
	_check(not m.save_cache.is_empty(), "il menu vede la partita salvata")
	m.continue_game()
	await _wait(2.0)
	_check(m.zone == "sabaudia" and m.phase == "play", "Continua riporta a Sabaudia")
	_check(int(m.hp) == 57 and m.energy == 33, "salute e bolle tornano uguali (%d, %d)" % [m.hp, m.energy])
	_check(m.bottles == 2 and m.fuel == 1 and m.molotovs == 1, "molotov e materiali tornano uguali")
	_check(m.player.global_position.distance_to(pos) < 1.5, "la posizione torna uguale")
	if not door.is_empty():
		var d2 := _find("door", func(it): return it["id"] == door["id"])
		_check(not d2.is_empty() and d2["open"], "la porta aperta resta aperta")
	await _shot("caricata")


## Morte: SEI MORTO, voce di Mauro, Ricomincia la zona.
func t_morte() -> void:
	m.start_zone("bella_farnia", false)
	await _wait(2.0)
	m.vm.visible = false   # come nel mirino del cecchino
	m._hurt(999.0)
	await _wait(0.8)
	_check(m.phase == "dead" and m.vm.visible, "a salute zero si muore")
	_check(m.ui.menu.visible, "compare la schermata SEI MORTO")
	_check(m.sfx.mauro.playing, "parte la voce di Mauro")
	await _shot("morto")
	m._restart_zone()
	await _wait(1.5)
	_check(m.phase == "play" and int(m.hp) == 100, "Ricomincia la zona riporta in gioco con salute piena")


## Pausa con Esc: mappa visibile, Esc riprende.
func t_pausa() -> void:
	m.start_zone("colle_piuccio", false)
	await _wait(2.0)
	await _press(KEY_ESCAPE)
	await _wait(0.5)
	_check(m.phase == "paused", "Esc mette in pausa")
	_check(m.ui.map_ctrl.visible, "la pausa mostra la mappa")
	await _shot("mappa")
	await _press(KEY_ESCAPE)
	await _wait(0.4)
	_check(m.phase == "play", "Esc riprende")
	await _press(KEY_T)
	_check(not m.flashlight.visible, "T spegne la torcia")
	await _wait(0.3)
	await _press(KEY_T)
	_check(m.flashlight.visible, "T riaccende la torcia")
	var e0: int = m.energy
	await _click(MOUSE_BUTTON_LEFT)
	await _wait(0.4)
	_check(m.energy == e0 - 1, "clic sinistro spara una bolla")
	await _click(MOUSE_BUTTON_RIGHT)
	_check(m.punch_t < 0.5, "clic destro dà un pugno")


## Uscite: chiuse con il boss vivo, aperte dopo; Bella Farnia -> Colle Piuccio -> Sabaudia.
func t_uscita() -> void:
	for id in ["bella_farnia", "colle_piuccio"]:
		m.start_zone(id, false)
		await _wait(2.0)
		_teleport(m.world.exit_pos)
		await _wait(1.5)
		_check(m.zone == id, "%s: con il boss vivo non si esce" % id)
		var b := _boss()
		if _check(not b.is_empty(), "%s: il boss c'è" % id):
			m._damage(b, 99999.0, true)
		await _wait(1.0)
		_teleport(m.world.exit_pos + Vector3(0.5, 0, 0))
		var moved := await _until(func(): return m.zone != id, 4.0)
		_check(moved and m.zone == String(World.ZONES[id]["next"]), "%s: con il boss a terra si passa alla zona dopo" % id)
		await _shot(id)


## Finale: alla Torre parte l'orda, a orda finita arriva il boss, abbattuto arriva la fine.
func t_finale() -> void:
	m.start_zone("sabaudia", false)
	await _wait(2.0)
	_teleport(m.world.landmark_pos + Vector3(12, 0, 12))
	var horde := await _until(func(): return m.finale == 1, 4.0, func(): _god())
	_check(horde, "vicino alla Torre parte l'orda")
	var n := 0
	for z in m.zombies:
		n += 1 if z.get("horde", false) else 0
	_check(n >= 8, "l'orda ha %d zombie" % n)
	await _wait(2.0)
	await _shot("orda")
	for z in m.zombies:
		if z.get("horde", false) and not z["dead"]:
			m._damage(z, 99999.0, true)
	var boss := await _until(func(): return m.finale == 2 and not _boss().is_empty(), 4.0, func(): _god())
	_check(boss, "a orda finita arriva il boss della Torre")
	await _wait(3.0)
	await _shot("boss")
	var b := _boss()
	if not b.is_empty():
		m._damage(b, 99999.0, true)
	_check(await _until(func(): return m.phase == "won", 8.0, func(): _god()), "abbattuto il boss arriva la schermata finale")
	await _wait(6.0)
	_check(m.epilogue_on and m.beach.has("root") and not m.has_claw and m.right_on, "epilogo: il vero risveglio sulla spiaggia, con la mano al posto della chela")
	_check(String(m.ui.cap_l.text).length() > 10, "epilogo: le didascalie raccontano il risveglio")
	await _shot("epilogo")
	await _wait(16.0)
	_check(not m.epilogue_on and m.ui.menu.visible and String(m.ui.m_title.text).to_upper() == "FINE", "dopo l'epilogo la schermata di fine")
	await _shot("fine")


## Difetti trovati dalla revisione indipendente del 2/12: qui restano corretti.
func t_regressioni() -> void:
	# il salvataggio in memoria non segue la partita viva (senza rileggere il disco)
	m.start_zone("bella_farnia", false)
	await _wait(1.5)
	m.esplora.clues = ["registro"]
	m.taken = [5, 1250]
	m.save_game(false)
	m.taken.append(1003)
	m.esplora.clues.append("radio")
	m.done.append("finto")
	_check(m.save_cache["taken"] == [5, 1250] and m.save_cache["esplora"]["clues"] == ["registro"] and not ("finto" in m.save_cache["done"]), "il salvataggio in memoria non cambia con la partita")
	m._hurt(999.0)
	await _wait(0.4)
	_check(m.phase == "dead", "si muore")
	m.continue_game()
	await _wait(1.0)
	_check(m.taken == [5, 1250] and m.esplora.clues == ["registro"], "dopo la morte si ricarica lo stato salvato")
	# dal disco gli indici tornano interi
	m.save_game(false)
	m.save_cache = m._read_save()
	m.continue_game()
	await _wait(1.0)
	_check(1250 in m.taken, "gli oggetti presi restano presi dopo un caricamento dal disco")
	# i tre fuochi accesi valgono l'alba
	m.esplora.from_save({"lit": ["a", "b", "c"], "dawn": false})
	_check(m.esplora.dawn, "tre fuochi accesi: alba anche da un salvataggio rotto")
	# fiamme: niente fuochi orfani tornando al menu
	var z := _spawn_ahead("contadino", 5.0, 900)
	m._set_burning(z)
	var fl = z["flame"]
	m.main_menu()
	await _wait(0.5)
	_check(not is_instance_valid(fl), "nel menu non restano fiamme orfane")
	# un solo caricamento anche se l'uscita scatta a ogni fotogramma
	m.start_zone("bella_farnia", false)
	await _wait(1.0)
	var worlds := [0]
	var cnt := func(n): if n is World: worlds[0] += 1
	get_tree().node_added.connect(cnt)
	for i in 3:
		m.next_zone()
	await _wait(3.0)
	get_tree().node_added.disconnect(cnt)
	_check(worlds[0] == 1 and m.zone == "conad", "l'uscita carica la zona una volta sola (%d)" % worlds[0])
	# finale: l'orda e Lino non nascono negli edifici
	m.start_zone("sabaudia", false)
	await _wait(1.5)
	m.cards_out = true
	m.supercharge = 100.0
	m.store.results = {"prova": true}
	m.sun.light_color = Color.RED
	m.sun.shadow_opacity = 0.3
	m.in_casa = true
	m.sfx.grilli_lvl = 1.0
	m._start_horde()
	var bc: Array = m.world.data["buildings"][0]["p"]
	_check(m.world.in_building(m.world._v2(bc[0]), 0.5) and not m.world.in_building(Vector2(m.player.global_position.x, m.player.global_position.z), 0.3), "in_building riconosce il dentro e il fuori")
	var dentro := 0
	for q in m.zombies:
		if q.get("horde", false) and m.world.in_building(Vector2(q["body"].global_position.x, q["body"].global_position.z), 0.3):
			dentro += 1
	_check(dentro == 0, "nessuno zombie dell'orda nasce in un edificio (%d)" % dentro)
	var brutti := 0
	for i in 72:
		var p: Vector3 = m._free_around(m.world.landmark_pos, TAU * i / 72.0, 14.0, 14.0)
		brutti += 1 if m.world.in_building(Vector2(p.x, p.z), 0.3) else 0
	_check(brutti == 0, "Lino non nasce in un edificio, da qualunque lato (%d su 72)" % brutti)
	# partita nuova dopo Sabaudia: niente resti
	m._skip_prologue()
	await _wait(1.0)
	_check(not m.cards_out and m.supercharge == 0.0 and m.store.results.is_empty() and m.sun.light_color.is_equal_approx(Color(0.86, 0.86, 0.9)) and is_equal_approx(m.sun.shadow_opacity, m._ombra_fuori()) and not m.in_casa and m.sfx.grilli_lvl < 0.5, "la partita nuova non eredita carte, supercarica, sfide e luce")
	# Lino battuto, poi si esce e si ricarica: l'epilogo arriva lo stesso e un clic subito non lo salta
	m.start_zone("sabaudia", false)
	await _wait(1.0)
	m.finale = 3
	m.save_game(false)
	m.main_menu()
	await _wait(0.5)
	m.continue_game()
	_check(await _until(func(): return m.phase == "won", 6.0), "ricaricando dopo Lino l'epilogo arriva")
	await _press(KEY_SPACE)
	await _wait(0.2)
	_check(m.epilogue_on, "un tasto premuto subito non salta l'epilogo")
	await _wait(2.2)
	await _press(KEY_SPACE)
	await _wait(0.2)
	_check(not m.epilogue_on, "dopo due secondi un tasto salta l'epilogo")


## Lotti di Bella Farnia: ci sono lungo il tragitto, non chiudono le strade, gli zombie li scavalcano, le bolle li passano.
func t_lotti() -> void:
	m.start_zone("bella_farnia", false)
	await _wait(1.5)
	_check(m.world.lots.size() >= 6, "case con il lotto lungo il tragitto: %d" % m.world.lots.size())
	var rt: PackedVector2Array = m.world.route(Vector2(m.world.start_pos.x, m.world.start_pos.z), Vector2(m.world.exit_pos.x, m.world.exit_pos.z))
	var murati := 0
	for k in rt.size() - 1:
		for i in 10:
			murati += 1 if m.world.muri_celle.has(Vector2i(rt[k].lerp(rt[k + 1], i / 10.0).floor())) else 0
	_check(rt.size() > 2 and murati == 0, "nessun muretto sulla strada dell'obiettivo (%d)" % murati)
	for z in m.zombies:
		(z["body"] as Node3D).global_position.y = -60.0
		z["dead"] = true
	var muro: CollisionShape3D = null
	for cs in m.world.muri_bassi.get_children():
		if (cs.shape as BoxShape3D).size.x > 1.9:
			muro = cs
			break
	var n: Vector3 = muro.global_basis.z
	var base := Vector3(muro.global_position.x, 0, muro.global_position.z)
	_teleport(base + n * 1.6)
	await _wait(0.5)
	var hit: Dictionary = m._ray(base + n * 1.6 + Vector3(0, 0.9, 0), base - n * 1.6 + Vector3(0, 0.9, 0), m.L_WORLD)
	_check(hit.is_empty(), "i colpi passano sopra e fra le sbarre del muretto")
	_look_at(base - n * 3.0 + Vector3(0, 1.2, 0))
	_key(KEY_W, true)
	await _wait(1.2)
	_key(KEY_W, false)
	_check((m.player.global_position - base).dot(n) > 0.2, "il muretto ferma Aniele")
	_teleport(base + n * 2.0)
	var z: Dictionary = m._make_zombie("contadino", base - n * 4.0, 950)
	z["state"] = "chase"
	var top := [0.0]
	var ok := await _until(func(): return ((z["body"] as Node3D).global_position - base).dot(n) > 0.5, 12.0, func():
		_god()
		top[0] = maxf(top[0], (z["rig"]["root"] as Node3D).position.y))
	_check(ok and top[0] > 0.3, "lo zombie scavalca il muretto (alzata %.2f m)" % top[0])
	await _shot("muretto")


## Il morso degli zombie (M5-01): a contatto ferisce, attraverso un muro o un muretto dei lotti no.
func t_morso() -> void:
	m.start_zone("bella_farnia", false)
	await _wait(1.5)
	var muro: CollisionShape3D = null
	for cs in m.world.muri_bassi.get_children():
		if (cs.shape as BoxShape3D).size.x > 1.9:
			muro = cs
			break
	var n: Vector3 = muro.global_basis.z
	n.y = 0.0
	n = n.normalized()
	var base := Vector3(muro.global_position.x, 0, muro.global_position.z)
	# davanti al muretto, verso la strada: lo spazio libero per le prime due prove
	var libero := base + n * 3.0
	var casi := [
		["senza ostacoli", libero, libero + n * 1.0, false, true],
		["muro in mezzo", libero, libero + n * 1.0, true, false],
		["muretto dei lotti in mezzo", base + n * 0.6, base - n * 0.6, false, false],
	]
	var k := 0
	for c in casi:
		for q in m.zombies:
			(q["body"] as Node3D).global_position.y = -60.0
			q["dead"] = true
		var pp: Vector3 = c[1]
		var zp: Vector3 = c[2]
		var muro_vero: StaticBody3D = null
		if c[3]:
			muro_vero = StaticBody3D.new()
			muro_vero.collision_layer = m.L_WORLD
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = Vector3(6.0, 3.0, 0.2)
			cs.shape = bx
			muro_vero.add_child(cs)
			m.add_child(muro_vero)
			muro_vero.global_transform = Transform3D(muro.global_basis.orthonormalized(), (pp + zp) * 0.5 + Vector3(0, 1.5, 0))
		_teleport(pp)
		var z: Dictionary = m._make_zombie("contadino", zp, 960 + k)
		k += 1
		z["state"] = "chase"
		await _wait(0.2)
		m.hp = 100.0
		var zb: Node3D = z["body"]
		var fermo := func():
			# lo zombie resta al suo posto: non scavalca, non gira attorno
			zb.global_position = Vector3(zp.x, zb.global_position.y, zp.z)
			(zb as CharacterBody3D).velocity = Vector3.ZERO
			_teleport(pp)
		var morso := await _until(func(): return m.hp < 100.0, 5.0, fermo)
		var d: float = zb.global_position.distance_to(m.player.global_position)
		if c[4]:
			_check(morso, "%s: lo zombie a %.2f m morde (vita %.0f)" % [c[0], d, m.hp])
		else:
			_check(not morso, "%s: lo zombie a %.2f m non morde in 5 s (vita %.0f)" % [c[0], d, m.hp])
		_info("%s: distanza %.2f m, portata %.2f m" % [c[0], d, float(Creatures.TYPES["contadino"]["reach"])])
		m._damage(z, 9999.0, false)
		if muro_vero != null:
			muro_vero.queue_free()
		await _wait(0.5)


## Le tre qualità: FPS medi e minimi a Sabaudia (la zona più pesante).
func t_qualita() -> void:
	m.start_zone("sabaudia", false)
	await _wait(3.0)
	var q0: int = m.quality
	for q in [0, 1, 2]:
		m.quality = q
		m.apply_quality()
		_god()
		await _wait(3.0)
		var f := await _avg_fps(5.0)
		_info("qualità %s: %.0f FPS medi, minimo %.0f" % [m.Q_NAMES[q], f.x, f.y])
		_check(f.x >= (20.0 if q == 0 else 8.0), "qualità %s giocabile (%.0f FPS)" % [m.Q_NAMES[q], f.x])
		await _shot(m.Q_NAMES[q].to_lower())
	m.quality = q0
	m.apply_quality()


## Gioco libero col bot per 90 s in una zona: nessun errore, FPS registrati.
func t_libero(id: String) -> void:
	m.start_zone(id, false)
	await _wait(1.0)
	var bot: Node = Bot.new()
	bot.monkey = true
	bot.quit_on_end = false
	bot.time_limit = 90.0
	bot.shot_dir = shot_dir
	m.add_child(bot)
	await _wait(92.0)
	_check(m.phase != "menu", "il gioco non è finito nel menu")
	_info("kills %d, salute %d, bolle %d, morti del bot %d" % [m.kills, m.hp, m.energy, bot.deaths])


func _mouse(b: int, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)


func _spawn_ahead(kind: String, dist: float, idx: int) -> Dictionary:
	var fwd: Vector3 = -m.player.global_transform.basis.z
	fwd.y = 0
	var z: Dictionary = m._make_zombie(kind, m.player.global_position + fwd.normalized() * dist, idx)
	return z


## Quarta forma, il cecchino: fucile nel Bosco del Circeo, mirino col destro, colpo lungo, otturatore che si riarma.
func t_cecchino() -> void:
	m.start_zone("circeo", false)
	await _wait(2.5)
	_god()
	_check(not (4 in m.claw_unlocked), "all'inizio la chela non sa fare il cecchino")
	var gun := {}
	for pk in m.pickups:
		if pk["kind"] == "fucile":
			gun = pk
	if _check(not gun.is_empty(), "nel Bosco del Circeo c'è il fucile del guardiaparco"):
		_teleport((gun["node"] as Node3D).global_position)
		await _wait(0.8)
	_check(4 in m.claw_unlocked and m.claw_mode == 4, "preso il fucile la chela diventa cecchino")
	_check(m.bullets >= 10, "con 10 proiettili (%d)" % m.bullets)
	await _wait(0.6)
	await _shot("cecchino_fianco")
	_teleport(m.world.start_pos)   # fuori dal capanno del guardiaparco, dove il fucile si raccoglie
	await _wait(0.3)
	# bersaglio lontano: 40 m
	_god()
	var z := _spawn_ahead("contadino", 40.0, 980)
	await _wait(0.4)
	z["state"] = "idle"
	_look_at(z["body"].global_position + Vector3(0, 1.75 * float(z["scale"]), 0))
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _wait(0.6)
	_check(m.scope_a > 0.9 and m.cam.fov < 25.0, "il destro tenuto entra nel mirino (fov %d)" % int(m.cam.fov))
	_check(not m.vm.visible, "nel mirino le mani spariscono")
	await _wait(2.0)
	_check(Engine.get_frames_per_second() >= 20, "nel mirino il gioco resta fluido (%d FPS)" % Engine.get_frames_per_second())
	await _shot("cecchino_mirino")
	_look_at(z["body"].global_position + Vector3(0, 1.62 * float(z["scale"]), 0))
	await _frames(2)
	var b0: int = m.bullets
	await _click(MOUSE_BUTTON_LEFT)
	await _wait(0.1)
	_check(m.bullets == b0 - 1, "un colpo consuma un proiettile")
	_check(z["dead"], "a 40 m un colpo abbatte il morto (salute %d)" % int(z["hp"]))
	await _wait(0.3)
	var bolt: Node3D = m.vm.extras["bolt"]
	_check(bolt.rotation.z < -0.5 and bolt.position.z > 0.015, "la leva a sinistra si alza e va indietro (rot %.2f, z %.3f)" % [bolt.rotation.z, bolt.position.z])
	var knob: Node3D = m.vm.extras["knob"]
	var hand: Node3D = m.vm.left["g"]
	_check(hand.global_position.distance_to(knob.global_position) < 0.15, "la mano sinistra è sulla leva (%.2f m)" % hand.global_position.distance_to(knob.global_position))
	var gd: float = knob.global_position.distance_to((m.vm.extras["sniper"] as Node3D).to_global(Vector3(0, 0.1, knob.get_parent().position.z)))
	_check(gd < 0.1, "il pomello resta vicino alla guida sulla chela (%.3f m)" % gd)
	var kx: float = m.vm.cam.to_local(knob.global_position).x
	var cx: float = m.vm.cam.to_local((m.vm.claw["g"] as Node3D).global_position).x
	_check(kx < cx - 0.02, "la leva sta a sinistra della chela (leva %.2f, chela %.2f)" % [kx, cx])
	await _click(MOUSE_BUTTON_LEFT)
	await _wait(0.05)
	_check(m.bullets == b0 - 1, "mentre si riarma non spara")
	_mouse(MOUSE_BUTTON_RIGHT, false)
	await _wait(0.4)
	_check(m.scope_a < 0.1 and absf(m.cam.fov - 72.0) < 1.0 and m.vm.visible, "lasciato il destro si esce dal mirino")
	await _wait(0.6)
	_check(absf(bolt.rotation.z) < 0.05 and absf(bolt.position.z) < 0.005, "l'otturatore torna in posizione")
	# un colpo dal fianco, per la foto dell'otturatore aperto
	await _click(MOUSE_BUTTON_LEFT)
	await _wait(0.24)
	Engine.time_scale = 0.0
	m.bolt_t = 0.42
	await _render_frames(4)
	await _shot("cecchino_leva_su")
	Engine.time_scale = 1.0
	await _wait(0.14)
	await _shot("cecchino_otturatore")
	await _wait(1.0)
	await _press(KEY_1)
	_check(m.claw_mode == 1, "col tasto 1 si torna alle bolle")
	await _press(KEY_4)
	_check(m.claw_mode == 4, "col tasto 4 si riprende il cecchino")
	var nb: int = m.bullets
	m.save_game(true)
	var d: Dictionary = m._read_save()
	_check(int(d["claw"]["bullets"]) == nb and 4.0 in d["claw"]["unlocked"], "il salvataggio ricorda cecchino e proiettili")


## Le tre forme della chela: bloccate all'inizio, sbloccate dai boss, doppietta, lanciafiamme, rotella, salvataggio.
func t_chela() -> void:
	m.start_zone("bella_farnia", false)
	await _wait(2.0)
	_god()
	_check(m.claw_mode == 1 and m.claw_unlocked == [1], "si parte con la sola chela a bolle")
	await _press(KEY_2)
	_check(m.claw_mode == 1, "il tasto 2 non funziona finché la forma è bloccata")
	await _shot("bolle")
	var b := _boss()
	if _check(not b.is_empty(), "Maze c'è"):
		m._damage(b, 99999.0, true)
	await _wait(0.6)
	_check(2 in m.claw_unlocked and m.claw_mode == 2, "battuto Maze la chela impara la doppietta e la impugna")
	_check(m.shells >= 8, "arrivano le cartucce (%d)" % m.shells)
	await _wait(0.6)
	_god()
	var z := _spawn_ahead("annegato", 6.0, 970)
	await _wait(0.3)
	var hp0: float = z["hp"]
	_look_at(z["body"].global_position + Vector3(0, 1.2, 0))
	await _frames(3)
	var s0: int = m.shells
	await _click(MOUSE_BUTTON_LEFT)
	await _wait(0.3)
	_check(m.shells == s0 - 1, "un colpo di doppietta consuma una cartuccia")
	_check(z["dead"] or z["hp"] < hp0 - 20.0, "i pallettoni fanno molto danno da vicino (%d -> %d)" % [hp0, z["hp"]])
	await _shot("doppietta")
	await _wait(0.5)
	await _click(MOUSE_BUTTON_LEFT)
	await _wait(0.2)
	_check(m.reload_t > 0.0, "dopo due colpi la doppietta ricarica")
	await _press(KEY_3)
	_check(m.claw_mode == 2, "il lanciafiamme è ancora bloccato")
	m._unlock_claw(3)
	await _wait(0.6)
	_check(m.claw_mode == 3 and m.fuel >= 2, "sbloccato il lanciafiamme la chela lo impugna, con benzina")
	_god()
	var z2 := _spawn_ahead("contadino", 5.0, 971)
	await _wait(0.3)
	var hp2: float = z2["hp"]
	_look_at(z2["body"].global_position + Vector3(0, 1.0, 0))
	await _frames(3)
	var f0: int = m.fuel
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _wait(0.4)
	await _shot("lanciafiamme")
	await _wait(1.0)
	_mouse(MOUSE_BUTTON_LEFT, false)
	_check(m.fuel == f0 - 1, "il getto consuma una tanica di benzina")
	_check(z2.get("burn_t", 0.0) > 0.0 or z2["dead"], "lo zombie davanti prende fuoco")
	_check(z2["dead"] or z2["hp"] < hp2, "e perde salute (%d -> %d)" % [hp2, z2["hp"]])
	await _wait(0.5)
	_mouse(MOUSE_BUTTON_WHEEL_DOWN, true)
	await _render_frames(2)
	_mouse(MOUSE_BUTTON_WHEEL_DOWN, false)
	await _render_frames(2)
	_check(m.claw_mode == 1, "la rotella passa alla forma dopo (3 -> 1, ora %d)" % m.claw_mode)
	await _press(KEY_2)
	_check(m.claw_mode == 2, "il tasto 2 sceglie la doppietta")
	m.save_game(true)
	m.main_menu()
	await _wait(0.8)
	m.save_cache = m._read_save()
	m.continue_game()
	await _wait(1.5)
	_check(m.claw_unlocked == [1, 2, 3] and m.claw_mode == 2, "le forme sbloccate restano dopo il caricamento")


## Salto con Spazio: si stacca da terra, ricade, niente doppio salto.
func t_salto() -> void:
	m.start_zone("colle_piuccio", false)
	await _wait(2.0)
	var y0: float = m.player.global_position.y
	await _press(KEY_SPACE)
	var up := await _until(func(): return m.player.global_position.y > y0 + 0.4, 1.0)
	_check(up, "Spazio fa saltare")
	var top: float = m.player.global_position.y
	await _press(KEY_SPACE)
	await _wait(0.15)
	_check(m.player.global_position.y < top + 0.6, "in aria Spazio non dà un secondo salto")
	var down := await _until(func(): return m.player.is_on_floor(), 2.0)
	_check(down, "si ricade a terra")


## Diagnosi del fuoco: tre foto separate (zombie in fiamme, getto da solo, niente).
func t_diag_fuoco() -> void:
	m.start_zone("bella_farnia", false)
	await _wait(2.0)
	_god()
	await _shot("a_niente")
	var z := _spawn_ahead("contadino", 6.0, 960)
	z["state"] = "idle"
	await _wait(0.3)
	m._set_burning(z)
	await _wait(0.3)
	await _shot("b0_zombie_dopo_03s")
	await _wait(0.7)
	await _shot("b_zombie_in_fiamme")
	z["burn_t"] = 0.0
	m._damage(z, 9999.0, false)
	await _wait(2.0)
	m._unlock_claw(3)
	await _wait(0.6)
	_look_at(m.player.global_position + Vector3(0, 1.5, 0) - m.player.global_transform.basis.z * 10.0)
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _wait(1.0)
	await _shot("c_getto")
	_mouse(MOUSE_BUTTON_LEFT, false)


## Trucco: carte in mano (Z) se non ci sono già, poi clic sinistro.
func _release_q() -> void:
	if not m.cards_out:
		await _press(KEY_Z)
		await _wait(0.3)
	await _click(MOUSE_BUTTON_LEFT)
	await _render_frames(3)


## Magia delle carte: si sblocca a Sabaudia; carta scelta (anche sul boss), spinta, presa,
## concentrazione che cala e si ricarica, Asso di Picche e mazzo che vola, salvataggio.
func t_magia() -> void:
	m.start_zone("colle_piuccio", false)
	await _wait(1.5)
	_check(not m.magic_on, "a Colle Piuccio la magia non c'è ancora")
	m.start_zone("sabaudia", false)
	await _wait(2.0)
	_god()
	_check(m.magic_on and m.ui.magic_bar.visible, "entrando a Sabaudia si trova il mazzo (barra della concentrazione)")
	_check(not m.cards_out, "le carte restano in tasca finché non premi Z")
	await _press(KEY_Z)
	await _wait(0.6)
	_check(m.cards_out, "Z prende le carte in mano")
	await _shot("carte_in_mano")
	var e0: int = m.energy
	await _click(MOUSE_BUTTON_LEFT)
	_check(m.energy == e0, "con le carte in mano il clic non spara bolle")
	# carta scelta
	var z := _spawn_ahead("annegato", 8.0, 950)
	z["state"] = "idle"
	await _wait(0.4)
	_look_at(z["body"].global_position + Vector3(0, 1.0, 0))
	await _render_frames(3)
	var f0: float = m.focus
	await _release_q()
	_check(z.get("marked_t", 0.0) > 0.0, "Q con la carta scelta segna lo zombie")
	_check(m.focus < f0 - 10.0, "il trucco consuma concentrazione (%d -> %d)" % [f0, m.focus])
	await _wait(0.45)
	await _shot("carte_in_orbita")
	var hp0: float = z["hp"]
	m._damage(z, 20.0, false)
	_check(absf((hp0 - z["hp"]) - 30.0) < 0.5, "un nemico segnato prende +50%% di danno (20 -> %d)" % (hp0 - z["hp"]))
	# spinta
	await _wheel()
	_check(m.trick == 1, "con le carte in mano la rotella passa alla spinta")
	m.focus = 100.0
	var z2 := _spawn_ahead("contadino", 4.0, 951)
	await _wait(0.3)
	var d0: float = z2["body"].global_position.distance_to(m.player.global_position)
	_look_at(z2["body"].global_position + Vector3(0, 1.0, 0))
	await _render_frames(3)
	await _release_q()
	await _wait(0.5)
	var d1: float = z2["body"].global_position.distance_to(m.player.global_position)
	_check(d1 > d0 + 1.5 or z2["dead"], "la spinta respinge lo zombie (%.1f -> %.1f m)" % [d0, d1])
	# presa
	await _wait(0.3)
	await _wheel()
	m.focus = 100.0
	var z3 := _spawn_ahead("contadino", 7.0, 952)
	await _wait(0.3)
	var hp3: float = z3["hp"]
	_look_at(z3["body"].global_position + Vector3(0, 1.0, 0))
	await _render_frames(3)
	await _release_q()
	await _wait(0.4)
	_check(z3["dead"] or z3["hp"] <= hp3 - 39.0, "la presa scaglia lo zombie e lo ferisce")
	await _shot("presa")
	# boss: la carta scelta funziona, la spinta no
	await _wait(0.3)
	await _wheel()
	_check(m.trick == 0, "senza Asso i trucchi sono tre (si torna alla carta scelta)")
	m.finale = 2
	var b: Dictionary = m._make_zombie("campanaro", m.player.global_position - m.player.global_transform.basis.z * 12.0, 953)
	await _wait(0.5)
	m.focus = 100.0
	_look_at(b["body"].global_position + Vector3(0, 2.0, 0))
	await _render_frames(3)
	await _release_q()
	_check(b.get("marked_t", 0.0) > 0.0, "la carta scelta segna anche il boss")
	await _wait(0.3)
	await _shot("boss_segnato")
	# a Sabaudia la morte di un boss avvia la vittoria: per la prova lo si allontana e basta
	b["state"] = "idle"
	b["body"].global_position += Vector3(0, 0, 400)
	await _wait(0.5)
	# concentrazione che si ricarica
	m.focus = 10.0
	await _wait(2.0)
	_check(m.focus > 25.0, "la concentrazione si ricarica (10 -> %d in 2 s)" % m.focus)
	# Asso di Picche
	m._make_pickup("asso", m.player.global_position + Vector3(0.3, 0, 0), 1200)
	await _wait(0.6)
	_check(m.has_ace, "si raccoglie l'Asso di Picche")
	if not m.cards_out:
		await _press(KEY_Z)
		await _wait(0.3)
	for i in 3:
		await _wheel()
		await _wait(0.3)
	_check(m.trick == 3, "con l'Asso c'è il quarto trucco: il mazzo che vola (trucco %d)" % m.trick)
	m.focus = 100.0
	var zs := [_spawn_ahead("contadino", 3.0, 954), _spawn_ahead("corridore", 4.5, 955)]
	await _wait(0.3)
	await _release_q()
	await _wait(0.2)
	_check(zs[0]["hurt_t"] > 1.5 and zs[1]["hurt_t"] > 1.5, "il mazzo che vola stordisce i vicini")
	await _shot("mazzo")
	m.save_game(true)
	m.main_menu()
	await _wait(0.8)
	m.save_cache = m._read_save()
	m.continue_game()
	await _wait(1.5)
	_check(m.magic_on and m.has_ace, "magia e Asso restano dopo il caricamento")


## V: colpo con la bottiglia rotta (solo senza carte in mano).
func t_bottiglia() -> void:
	m.start_zone("colle_piuccio", false)
	await _wait(2.0)
	_god()
	var z := _spawn_ahead("contadino", 1.6, 940)
	z["state"] = "idle"
	await _wait(0.3)
	var hp0: float = z["hp"]
	_look_at(z["body"].global_position + Vector3(0, 1.1, 0))
	await _render_frames(3)
	# foto delle fasi a tempo fermo: carica, colpo, fine del colpo
	Engine.time_scale = 0.0
	for ph in [[0.11, "carica"], [0.18, "colpo"], [0.25, "fine"]]:
		m.bottle_t = ph[0]
		await _render_frames(4)
		await _shot("fendente_" + ph[1])
	Engine.time_scale = 1.0
	m.bottle_t = 9.0
	await _render_frames(2)
	await _press(KEY_V)
	await _wait(0.5)
	_check(z["dead"] or z["hp"] <= hp0 - 30.0, "la bottiglia rotta ferisce (%d -> %d)" % [hp0, z["hp"]])
	await _wait(0.6)
	m._unlock_magic()
	await _press(KEY_Z)
	await _wait(0.4)
	var hp1: float = z["hp"]
	await _press(KEY_V)
	await _wait(0.5)
	_check(z["dead"] or z["hp"] == hp1, "con le carte in mano V non colpisce")


func _wheel() -> void:
	_mouse(MOUSE_BUTTON_WHEEL_DOWN, true)
	await _render_frames(2)
	_mouse(MOUSE_BUTTON_WHEEL_DOWN, false)
	await _render_frames(2)


## Supercarica: si riempie con le uccisioni e le conchiglie, R inietta la siringa, la bomba abbatte i comuni
## vicini e toglie un terzo di vita al boss; senza carica R non fa niente.
func t_supercarica() -> void:
	m.start_zone("bella_farnia", false)
	await _wait(2.0)
	_god()
	await _press(KEY_R)
	_check(m.super_t < 0.0, "a barra vuota R non fa niente")
	var z0 := _spawn_ahead("contadino", 3.0, 930)
	m._damage(z0, 9999.0, false)
	_check(absf(m.supercharge - m.SUPER_KILL) < 0.1, "un nemico abbattuto carica la barra (%d%%)" % m.supercharge)
	m._make_pickup("conchiglia", m.player.global_position + Vector3(0.3, 0, 0), 1399)
	await _wait(0.6)
	_check(absf(m.supercharge - m.SUPER_KILL - m.SUPER_SHELL) < 0.1, "una conchiglia carica la barra (%d%%)" % m.supercharge)
	m.supercharge = 100.0
	var zs := [_spawn_ahead("contadino", 6.0, 931), _spawn_ahead("corridore", 9.0, 932)]
	var b := _boss()
	var far := b.is_empty()
	if not far:
		b["body"].global_position = m.player.global_position + Vector3(8, 0, 0)
		b["state"] = "idle"
	await _wait(0.3)
	var bhp: float = b["hp"] if not far else 0.0
	await _press(KEY_R)
	_check(m.super_t >= 0.0, "R a barra piena avvia la supercarica")
	_check(m.sfx.scharger.playing, "parte l'audio scharger")
	await _wait(0.9)
	await _shot("siringa")
	_check(zs[0]["dead"] == false, "prima dell'iniezione i nemici sono ancora in piedi")
	await _until(func(): return m.super_boom, 3.0, func(): _god())
	await _wait(0.15)
	await _shot("bomba")
	_check(zs[0]["dead"] and zs[1]["dead"], "la bomba di cavitazione abbatte i nemici intorno")
	if not far:
		var lost: float = bhp - b["hp"]
		_check(absf(lost - float(Creatures.TYPES[b["kind"]]["hp"]) / 3.0) < 2.0, "al boss toglie un terzo della vita (%d)" % lost)
	_check(m.supercharge < 1.0, "la barra si svuota")


## Esc: la pausa ha il pulsante Comandi con l'elenco dei tasti.
## Urlo del diavolo (U): parte l'urlo vero, le braccia spingono, i morti volano via feriti, i boss si indeboliscono.
func t_urlo() -> void:
	m.start_zone("bella_farnia", false)
	await _wait(2.0)
	_god()
	_check(m.sfx.streams["urlo"] is AudioStreamWAV and (m.sfx.streams["urlo"] as AudioStreamWAV).get_length() > 2.0, "l'urlo è quello registrato (media/originali/urlo.opus)")
	var zs := []
	for k in 3:
		var z := _spawn_ahead("contadino", 4.0 + k * 3.0, 990 + k)
		z["state"] = "idle"
		zs.append(z)
	await _wait(0.3)
	var hp0 := []
	var y0 := []
	for z in zs:
		hp0.append(float(z["hp"]))
		y0.append((z["body"] as Node3D).global_position.y)
	await _press(KEY_U)
	_check(m.urlo_cd > 10.0 and m.scream_t < 1.0, "premuto U parte l'urlo")
	await _wait(0.55)
	await _shot("urlo_spinta")
	var flew := 0
	for i in zs.size():
		if (zs[i]["body"] as Node3D).global_position.y > y0[i] + 0.4:
			flew += 1
	_check(flew >= 2, "i morti vicini volano in aria (%d su 3)" % flew)
	await _wait(1.8)
	var hurt := 0
	var far := 0
	for i in zs.size():
		var z: Dictionary = zs[i]
		if z["dead"] or float(z["hp"]) < hp0[i]:
			hurt += 1
		if (z["body"] as Node3D).global_position.distance_to(m.player.global_position) > 4.0 + i * 3.0 + 3.0:
			far += 1
		_check(absf((z["body"] as Node3D).global_position.y - y0[i]) < 0.3 or z["dead"], "il morto %d ricade a terra" % i)
	_check(hurt == 3, "l'urlo toglie vita a tutti e tre (%d)" % hurt)
	_check(far >= 2, "e li allontana (%d)" % far)
	# braccia: foto a tempo fermo, raccolte e poi spinte in avanti
	Engine.time_scale = 0.0
	for ph in [[0.25, "braccia_raccolte"], [0.7, "braccia_spinte"]]:
		m.scream_t = ph[0]
		await _render_frames(4)
		await _shot("urlo_" + ph[1])
	var lg: Node3D = m.vm.left["g"]
	Engine.time_scale = 1.0
	m.scream_t = 9.0
	await _render_frames(3)
	var rest_z: float = lg.position.z
	m.scream_t = 0.7
	await _render_frames(2)
	_check(lg.position.z < rest_z - 0.1, "la sinistra spinge in avanti (%.2f -> %.2f)" % [rest_z, lg.position.z])
	m.scream_t = 9.0
	# boss: non vola, non perde vita, ma si indebolisce
	var b := _boss()
	if _check(not b.is_empty(), "Maze c'è"):
		var fwd: Vector3 = -m.player.global_transform.basis.z
		fwd.y = 0
		(b["body"] as Node3D).global_position = m.player.global_position + fwd.normalized() * 7.0
		await _wait(0.3)
		_god()
		var bhp: float = b["hp"]
		var by: float = (b["body"] as Node3D).global_position.y
		m.urlo_cd = 0.0
		await _press(KEY_U)
		await _wait(0.6)
		_check(not b.has("fly_v") and absf((b["body"] as Node3D).global_position.y - by) < 0.3, "il boss non vola")
		_check(float(b["hp"]) >= bhp - 0.1, "l'urlo non toglie vita al boss")
		_check(b.get("weak_t", 0.0) > 5.0, "ma lo indebolisce (%.1f s)" % b.get("weak_t", 0.0))
		var h1: float = b["hp"]
		m._damage(b, 100.0, false)
		_check(absf((h1 - float(b["hp"])) - 100.0 * 0.6 * 1.4) < 1.0, "indebolito prende il 40%% di danni in più (%.0f)" % (h1 - float(b["hp"])))


## Bosco del Circeo: di notte, capanno del guardiaparco, diario, tre fuochi dei custodi, alba, uscita verso Sabaudia.
func t_bosco() -> void:
	m.start_zone("circeo", false)
	await _wait(2.5)
	_god()
	var e: Node = m.esplora
	_check(m.sun.light_energy < 0.1, "nel bosco è notte (sole %.2f)" % m.sun.light_energy)
	_check(String(m.ui.obj_l.text).contains("capanno"), "obiettivo: trova il capanno (%s)" % m.ui.obj_l.text)
	await _shot("notte")
	# il fucile è nel capanno
	var gun_ok := false
	for pk in m.pickups:
		if pk["kind"] == "fucile" and (pk["node"] as Node3D).global_position.distance_to(e.hut_pos) < 2.5:
			gun_ok = true
	_check(gun_ok, "il fucile del guardiaparco è nel capanno")
	_teleport(e.hut_pos + Vector3(-0.9, 0, 0.6))
	_look_at(e.hut_pos + Vector3(-0.9, 0.9, -1.0))
	await _wait(0.6)
	await _shot("capanno")
	await _press(KEY_E)
	await _wait(0.4)
	_check(m.phase == "read", "il diario del guardiaparco si legge")
	await _shot("diario")
	await _press(KEY_E)
	await _wait(0.3)
	_check(e.diary and String(m.ui.obj_l.text).contains("fuochi"), "letto il diario: riaccendi i fuochi (%s)" % m.ui.obj_l.text)
	# l'uscita è chiusa finché è notte
	_teleport(m.world.exit_pos)
	await _wait(1.2)
	_check(m.zone == "circeo", "di notte il sentiero per Sabaudia è chiuso")
	for i in e.fires.size():
		var fd: Dictionary = e.fires[i]
		_god()
		_teleport(fd["pos"] + Vector3(0, 0, 2.2))
		_look_at(fd["pos"] + Vector3(0, 0.6, 0))
		await _wait(0.4)
		await _press(KEY_E)
		await _wait(0.5)
		_check(fd["lit"], "acceso il fuoco %d (%s)" % [i + 1, fd["name"]])
		if i == 0:
			await _wait(1.0)
			await _shot("primo_fuoco")
			var beasts := 0
			for z in m.zombies:
				if int(z["idx"]) >= 960 and int(z["idx"]) < 980:
					beasts += 1
			_check(beasts >= 2, "il fuoco richiama le bestie (%d)" % beasts)
	_check(e.dawn and m.sun.light_energy > 0.3, "al terzo fuoco sorge l'alba (sole %.2f)" % m.sun.light_energy)
	await _wait(1.0)
	await _shot("alba")
	_god()
	_teleport(m.world.exit_pos)
	await _wait(3.0)
	_check(m.zone == "sabaudia", "all'alba il sentiero porta a Sabaudia (%s)" % m.zone)
	m.save_game(true)
	var d: Dictionary = m._read_save()
	_check(bool(d["esplora"]["dawn"]) and d["esplora"]["lit"].size() == 3, "il salvataggio ricorda la missione del bosco")


## Luoghi secondari: in ogni mappa si scoprono avvicinandosi, l'appunto si legge, c'è una scorta.
func t_luoghi() -> void:
	for zid in ["bella_farnia", "sabaudia"]:
		m.start_zone(zid, false)
		await _wait(2.0)
		_god()
		var e: Node = m.esplora
		_check(e.spots.size() >= 2, "%s: ci sono luoghi da scoprire (%d)" % [zid, e.spots.size()])
		for i in e.spots.size():
			var sp: Dictionary = e.spots[i]
			_teleport(sp["pos"] + Vector3(0, 0, 4.5))
			_look_at(sp["pos"] + Vector3(0, 1.0, 0))
			await _wait(0.6)
			_check(sp["id"] in e.found, "%s: scoperto %s" % [zid, sp["name"]])
			if i == 0:
				await _shot(zid + "_luogo")
				_teleport(sp["pos"] + Vector3(0, 0, 3.2))
				_look_at(sp["pos"] + Vector3(0, 0.9, 1.6))
				await _wait(0.4)
				await _press(KEY_E)
				await _wait(0.4)
				_check(m.phase == "read", "%s: l'appunto si legge" % zid)
				await _shot(zid + "_appunto")
				await _press(KEY_E)
				await _wait(0.3)
	m.save_game(true)
	var d: Dictionary = m._read_save()
	_check(d["esplora"]["found"].size() >= 4, "i luoghi scoperti restano nel salvataggio (%d)" % d["esplora"]["found"].size())


## Bella Farnia: indizi del primo sigillo (rimessa, radio), poi Maze il guardiano, poi i primi antenati liberati.
func t_indizi() -> void:
	m.start_zone("bella_farnia", false)
	await _wait(2.0)
	_god()
	var e: Node = m.esplora
	_check(e.clue_spots.size() == 2, "ci sono due indizi del primo sigillo")
	await _wait(0.5)
	_check(String(m.ui.obj_l.text).contains("Indizi"), "obiettivo: gli indizi (%s)" % m.ui.obj_l.text)
	for i in e.clue_spots.size():
		var c: Dictionary = e.clue_spots[i]
		_god()
		_teleport(c["pos"] + Vector3(0, 0, 4.0))
		_look_at(c["pos"] + Vector3(0, 1.4, -1.5))
		await _wait(0.8)
		_check(c["id"] in e.clues, "trovato l'indizio: %s" % c["name"])
		await _shot("indizio_" + String(c["id"]))
	await _wait(0.3)
	_check(String(m.ui.obj_l.text).contains("Maze"), "poi l'obiettivo è il guardiano, Maze (%s)" % m.ui.obj_l.text)
	var b := _boss()
	if _check(not b.is_empty(), "Maze c'è"):
		_teleport((b["body"] as Node3D).global_position + Vector3(0, 0, 9.0))
		_look_at((b["body"] as Node3D).global_position + Vector3(0, 1.5, 0))
		m._damage(b, 99999.0, true)
		await _wait(2.5)
		_check("bella_farnia" in e.freed, "caduto Maze, i primi antenati sono liberi")
		_check(String(m.ui.cap_l.text).contains("antenati"), "la didascalia lo racconta")
		await _shot("antenati")
		await _wait(1.0)
		_check(String(m.ui.obj_l.text).contains("Strada per"), "poi la strada per il Conad (%s)" % m.ui.obj_l.text)
	m.save_game(true)
	var d: Dictionary = m._read_save()
	_check(d["esplora"]["clues"].size() == 2 and "bella_farnia" in d["esplora"]["freed"], "il salvataggio ricorda indizi e antenati")


## Colle Piuccio e Sabaudia: indizi del secondo e del terzo sigillo, guardiani, antenati liberati.
func t_sigilli() -> void:
	for zd in [["colle_piuccio", "signora", "villa"], ["sabaudia", "campanaro", ""]]:
		var zid: String = zd[0]
		m.start_zone(zid, false)
		await _wait(2.0)
		_god()
		var e: Node = m.esplora
		_check(e.clue_spots.size() == 2, "%s: due indizi" % zid)
		await _wait(0.4)
		_check(String(m.ui.obj_l.text).contains("Indizi"), "%s: obiettivo, gli indizi (%s)" % [zid, m.ui.obj_l.text])
		for c in e.clue_spots:
			_god()
			_teleport(c["pos"] + Vector3(0, 0, 4.0))
			_look_at(c["pos"] + Vector3(0, 1.2, 0))
			await _wait(0.8)
			_check(c["id"] in e.clues, "%s: trovato %s" % [zid, c["name"]])
			await _shot("%s_%s" % [zid, c["id"]])
		await _wait(0.3)
		if zd[2] != "":
			_check(String(m.ui.obj_l.text).contains(zd[2]), "%s: poi il guardiano (%s)" % [zid, m.ui.obj_l.text])
		else:
			_check(String(m.ui.obj_l.text).contains("Torre"), "%s: poi la Torre (%s)" % [zid, m.ui.obj_l.text])
		# il guardiano cade (a Sabaudia Lino si fa comparire come dopo l'orda)
		var b := {}
		if zid == "sabaudia":
			b = m._make_zombie("campanaro", m.player.global_position + Vector3(0, 0, -12.0), 400)
			m.finale = 2
		else:
			b = _boss()
		if _check(not b.is_empty(), "%s: il guardiano c'è" % zid):
			m._damage(b, 99999.0, true)
			await _wait(1.5)
			_check(zid in e.freed, "%s: gli antenati sono liberi" % zid)
			await _shot("%s_antenati" % zid)
		await _wait(3.0)


## Filmato del lago a tempo fermo: discesa, occhi nel buio, dialogo, sparo, testa, assorbimento.
func t_lago() -> void:
	m.start_zone("bella_farnia", false)
	await _wait(1.0)
	m.ui.area_t = 0.0
	m.start_cut()
	await _wait(0.2)
	for ph in [[2.0, "caduta"], [5.0, "discesa"], [12.5, "occhi"], [16.0, "gambero"], [28.0, "dialogo"], [38.3, "sparo"], [43.0, "testa"], [47.6, "chela"]]:
		Engine.time_scale = 0.0
		m.cut_t = m.CUT_UNDER + float(ph[0]) if ph[0] > 2.5 else float(ph[0])
		Engine.time_scale = 1.0
		await _render_frames(2)
		Engine.time_scale = 0.0
		await _render_frames(3)
		await _shot("lago_" + String(ph[1]))
	Engine.time_scale = 1.0
	_check(m.has_claw and m.cut_stage >= 8, "nel ricordo la chela del gambero si innesta (fase %d)" % m.cut_stage)


## Diagnosi: bottiglia e urlo contro morti e bestie che attaccano davvero (in movimento, a distanza di morso).
func t_mischia() -> void:
	for zid in ["bella_farnia", "circeo"]:
		m.start_zone(zid, false)
		await _wait(2.0)
		var kinds := ["contadino", "corridore", "gonfio"] if zid == "bella_farnia" else ["lupo", "daino", "sasquatch"]
		for k in kinds.size():
			_god()
			var z := _spawn_ahead(kinds[k], 5.0, 930 + k)
			z["state"] = "chase"
			await _until(func(): return (z["body"] as Node3D).global_position.distance_to(m.player.global_position) < 1.9, 6.0, func(): _look_at((z["body"] as Node3D).global_position + Vector3(0, 1.3, 0)))
			var h0: float = z["hp"]
			m.bottle_t = 9.0
			await _press(KEY_V)
			await _wait(0.4)
			_check(z["dead"] or float(z["hp"]) < h0, "%s: la bottiglia ferisce %s (%d -> %d)" % [zid, kinds[k], h0, z["hp"]])
			if k == 0:
				_check(m.ui.hit_t > -0.5, "segno di colpo sul mirino (%.2f s fa)" % (0.22 - m.ui.hit_t))
			if not z["dead"]:
				var h1: float = z["hp"]
				m.urlo_cd = 0.0
				await _press(KEY_U)
				await _wait(0.6)
				_check(z["dead"] or float(z["hp"]) < h1, "%s: l'urlo ferisce %s (%d -> %d)" % [zid, kinds[k], h1, z["hp"]])
			if not z["dead"]:
				m._damage(z, 9999.0, false)
			await _wait(0.5)
		var ammo := 0
		for pk in m.pickups:
			if pk["kind"] in ["cella", "cartucce", "benzina", "proiettili"] and int(pk["idx"]) >= 1500 and int(pk["idx"]) < 1600:
				ammo += 1
		_check(ammo >= 12, "%s: munizioni sparse per la mappa (%d)" % [zid, ammo])


## Le armi sparano dalle canne: vampata alla bocca, la chela non scatta (solo le bolle escono dalla chela).
func t_armi() -> void:
	m.start_zone("bella_farnia", false)
	await _wait(1.5)
	_god()
	for f in [2, 3, 4]:
		m._unlock_claw(f)
	m.ui.area_t = 0.0
	for md in [[2, "doppietta", "flash_gun"], [4, "cecchino", "flash_sniper"], [1, "bolle", ""]]:
		m.set_claw_mode(int(md[0]), true)
		await _wait(0.6)
		Engine.time_scale = 0.0
		m.fire_t = 0.02
		await _render_frames(4)
		var dac: float = (m.vm.claw["dactyl"] as Node3D).rotation.x
		if md[2] != "":
			var vis := false
			for fl in m.vm.extras[md[2]]:
				vis = vis or (fl as Node3D).visible
			_check(vis, "%s: la vampata esce dalla bocca delle canne" % md[1])
			_check(dac < 0.3, "%s: la chela non scatta (%.2f)" % [md[1], dac])
		else:
			_check(dac > 0.3, "bolle: la pinza scatta (%.2f)" % dac)
		await _shot("sparo_" + String(md[1]))
		Engine.time_scale = 1.0
		m.fire_t = 9.0
	_check(m.sfx.streams["shotgun"].get_length() > 2.0 and m.sfx.streams["sniper"].get_length() > 2.0, "suoni satanici lunghi (doppietta %.1f s, cecchino %.1f s)" % [m.sfx.streams["shotgun"].get_length(), m.sfx.streams["sniper"].get_length()])


## Galleria per la revisione artistica: ogni mostro e ogni boss in posa, di fronte e di tre quarti, poca nebbia, niente HUD né mani.
func t_galleria() -> void:
	var kinds := ["contadino", "corridore", "annegato", "gonfio", "strisciante", "lupo", "daino", "sasquatch", "bufalaro", "signora", "campanaro"]
	m.start_zone("bella_farnia", false)
	await _wait(1.5)
	_god()
	for z in m.zombies:   # la scena resta vuota
		(z["body"] as Node3D).visible = false
		z["dead"] = true
	m.esplora.freed.append("bella_farnia")   # niente didascalia degli antenati
	m.ui.hud.visible = false
	m.ui.area_t = 0.0
	m.ui.caption("")
	(m.hands_vp.get_parent() as CanvasItem).visible = false
	m.env.fog_density = 0.004
	var base: Vector3 = m.player.global_position
	for i in kinds.size():
		var kind: String = kinds[i]
		var sc: float = Creatures.TYPES[kind].get("scale", 1.0)
		m.phase = "play"
		var fwd: Vector3 = -m.player.global_transform.basis.z
		fwd.y = 0
		fwd = fwd.normalized()
		var dist := 1.5 * sc + 1.3
		var z: Dictionary = m._make_zombie(kind, base + fwd * dist, 990 + i)
		z["state"] = "idle"
		z["wander"] = Vector3.ZERO
		await _render_frames(6)
		m.phase = "pose"   # niente IA: la creatura resta ferma
		var body: Node3D = z["body"]
		body.global_position = base + fwd * dist
		body.look_at(base, Vector3.UP)   # guarda verso la camera
		_teleport(base)
		var crawl: bool = kind == "strisciante"
		_look_at(body.global_position + Vector3(0, (0.3 if crawl else 0.95) * sc, 0))
		m.ui.area_t = 0.0
		m.ui.caption("")
		m.ui.boss_box.visible = false
		await _render_frames(4)
		await _shot("%02d_%s_fronte" % [i, kind])
		body.rotate_y(0.9)
		await _render_frames(3)
		await _shot("%02d_%s_tre_quarti" % [i, kind])
		if Creatures.TYPES[kind].has("name"):   # i boss anche da dietro: lì stanno pustola, forcone, moccoli
			body.rotate_y(PI - 0.9)
			await _render_frames(3)
			await _shot("%02d_%s_dietro" % [i, kind])
			body.rotate_y(0.9 - PI)
		# primo piano della testa
		_look_at(body.global_position + Vector3(0, (0.35 if crawl else 1.55) * sc, 0))
		m.cam.fov = 28.0
		body.rotate_y(-0.9)
		await _render_frames(3)
		await _shot("%02d_%s_volto" % [i, kind])
		m.cam.fov = 72.0
		body.visible = false
		body.global_position = base + Vector3(0, -50, 0)
		z["dead"] = true
		await _render_frames(2)
	m.phase = "play"
	_check(true, "galleria di %d creature" % kinds.size())


## Asset Factory 2.0: ogni GLB di assets/props importato da Godot, fotografato nel gioco da due lati,
## con triangoli, LOD generati all'importazione e forme di collisione contati sul modello vero.
func t_vetrina() -> void:
	const Props = preload("res://scripts/props.gd")
	m.start_zone("bella_farnia", false)
	await _wait(1.5)
	_god()
	for z in m.zombies:
		(z["body"] as Node3D).visible = false
		z["dead"] = true
	m.esplora.freed.append("bella_farnia")
	m.ui.hud.visible = false
	(m.hands_vp.get_parent() as CanvasItem).visible = false
	m.env.fog_density = 0.004
	m.phase = "pose"
	m.ui.area_t = 0.0
	m.ui.caption("")
	var ids := []
	for f in DirAccess.get_files_at("res://assets/props"):
		if f.ends_with(".glb"):
			ids.append(f.get_basename())
	ids.sort()
	var base: Vector3 = m.player.global_position
	var fwd: Vector3 = -m.player.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	for id in ids:
		var n := Node3D.new()
		m.add_child(n)
		Props.place(n, id)
		var box := AABB()
		var tri := 0
		var lods := 0
		var first := true
		for c in n.get_children():
			if c is MeshInstance3D:
				var mi := c as MeshInstance3D
				box = mi.get_aabb() if first else box.merge(mi.get_aabb())
				first = false
				for si in mi.mesh.get_surface_count():
					var sd: Dictionary = RenderingServer.mesh_get_surface(mi.mesh.get_rid(), si)
					var la: Array = sd.get("lods", [])
					lods = maxi(lods, la.size())
					tri += mi.mesh.surface_get_array_index_len(si) / 3 if mi.mesh.surface_get_array_index_len(si) > 0 else mi.mesh.surface_get_array_len(si) / 3
		var forme := 0
		for c in n.get_children():
			if c is StaticBody3D:
				forme += c.get_child_count()
		var size := box.size.length()
		var dist := maxf(size * 1.1, 2.0)
		n.global_position = base + fwd * dist
		var ctr: Vector3 = n.global_position + box.get_center()
		_info("%s: %d triangoli, %d LOD, %d forme di collisione, %.1f m" % [id, tri, lods, forme, size])
		if not _check(tri > 0 and size > 0.05, "%s: il modello si importa e ha geometria" % id):
			n.queue_free()
			continue
		if id in ["idrovora", "barile", "botte", "pneumatico", "sedia_dipinta", "tavolo_dipinto", "credenza_dipinta"]:
			_check(forme > 0, "%s: la collisione del modello arriva nel gioco" % id)
		_teleport(base + Vector3(0, maxf(0.0, box.size.y * 0.35 - 1.0), 0))
		_look_at(ctr)
		await _render_frames(5)
		await _shot("%s_fronte" % id)
		n.rotate_y(PI * 0.8)
		await _render_frames(3)
		await _shot("%s_retro" % id)
		n.queue_free()
		await _render_frames(2)
	m.phase = "play"
	_check(ids.size() > 0, "vetrina di %d asset" % ids.size())


## M3-01: i punti deboli del corpo dei boss (storia.md BOSS-01/03). Un raggio sparato come un colpo vero verso
## il cuore di Lino e verso la pustola di Maze deve contare come colpo debole; la pancia e il petto davanti no.
func t_punti_deboli() -> void:
	for zid in ["sabaudia", "bella_farnia"]:
		m.zone = zid
		m.start_zone(zid, false)
		m._test_boss()
		await _wait(1.0)
		var b := _boss()
		if not _check(not b.is_empty(), "%s: il boss c'è" % zid):
			continue
		m.phase = "pose"
		var body: Node3D = b["body"]
		var s: float = b["scale"]
		var r: Dictionary = b["rig"]
		await _render_frames(3)
		var fwd: Vector3 = -body.global_transform.basis.z   # il boss guarda verso -Z
		var colpo := func(bersaglio: Vector3, da: Vector3) -> bool:
			var hit: Dictionary = m._ray(da, bersaglio + (bersaglio - da).normalized() * 0.6, m.L_WORLD | m.L_ZOMBIE)
			return not hit.is_empty() and (hit["collider"] as Object).has_meta("z") and m._weak_hit(b, hit["position"]) == 2
		if b["kind"] == "campanaro":
			var cuore: Vector3 = (r["heart"] as Node3D).global_position
			_check(colpo.call(cuore, cuore + fwd * 6.0), "Lino: il colpo al cuore è un colpo debole")
			var pancia := cuore - Vector3(0, 0.55 * s, 0)
			_check(not colpo.call(pancia, pancia + fwd * 6.0), "Lino: il colpo alla pancia non lo è")
			var lato: Vector3 = cuore + body.global_transform.basis.x.normalized() * 0.3 * s   # petto, di fianco al cuore
			_check(not colpo.call(lato, lato + fwd * 6.0), "Lino: il colpo al petto di lato non lo è (il cuore è piccolo)")
		elif b["kind"] == "bufalaro":
			var chest: Node3D = r["chest"]
			var pus: Vector3 = chest.global_transform * Vector3(0.04, -0.11, 0.29)
			_check(colpo.call(pus, pus - fwd * 6.0), "Maze: il colpo alla pustola sulla schiena è un colpo debole")
			var petto: Vector3 = chest.global_transform * Vector3(0.0, -0.11, -0.2)
			_check(not colpo.call(petto, petto + fwd * 6.0), "Maze: il colpo al petto davanti non lo è")
			var spalla: Vector3 = chest.global_transform * Vector3(0.32, 0.1, 0.25)
			_check(not colpo.call(spalla, spalla - fwd * 6.0), "Maze: il colpo alla spalla dietro non lo è")
		m.phase = "play"


## Esporta in WAV i suoni generati dal gioco, per ascoltarli fuori (cartella delle prove).
func t_suoni() -> void:
	var n := 0
	var chiavi: Array = m.sfx.streams.keys()   # tutti i suoni del gioco, per la galleria d'ascolto
	chiavi.sort()
	for k in chiavi:
		var st = m.sfx.streams.get(k)
		if st is AudioStreamWAV and shot_dir != "":
			(st as AudioStreamWAV).save_to_wav("%s/suono_%s.wav" % [shot_dir, k])
			n += 1
	_check(n >= 8, "suoni esportati (%d)" % n)


## Punti di osservazione riproducibili (tools/osservatori.json): stessa camera, stessa qualità, niente attori.
## Per ogni punto una foto e misure vere senza vsync; tutto in osserva_<zona>.json. Confronto: tools/playtesting/confronta.py
func t_osserva(zid: String) -> void:
	var conf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/osservatori.json"))
	var views: Array = conf["zone"].get(zid, [])
	# --gruppo=campione: solo le viste di quel gruppo (la scena campione di M2.1); senza: solo quelle senza gruppo
	var gruppo := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gruppo="):
			gruppo = a.substr(9)
	views = views.filter(func(v): return String(v.get("gruppo", "")) == gruppo)
	if not _check(not views.is_empty(), "ci sono punti di osservazione per %s" % zid):
		return
	var q := int(conf["qualita"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qualita="):
			q = int(a.substr(10))
	m.quality = q
	m.apply_quality()
	var t_load := Time.get_ticks_usec()
	m.start_zone(zid, false)
	var t_cpu := (Time.get_ticks_usec() - t_load) / 1000.0
	await _render_frames(3)
	var load_ms := (Time.get_ticks_usec() - t_load) / 1000.0
	_info("caricamento %.0f ms: mondo %.0f, attori %.0f, luoghi %.0f, resto di start_zone %.0f, primi 3 fotogrammi (shader) %.0f" % [load_ms,
		float(m.tempi_carico.get("mondo", 0.0)), float(m.tempi_carico.get("attori", 0.0)), float(m.tempi_carico.get("luoghi", 0.0)),
		t_cpu - float(m.tempi_carico.get("mondo", 0.0)) - float(m.tempi_carico.get("attori", 0.0)) - float(m.tempi_carico.get("luoghi", 0.0)), load_ms - t_cpu])
	await _wait(2.0)
	for z in m.zombies:
		(z["body"] as Node3D).visible = false
		z["dead"] = true
	m.ui.hud.visible = false
	m.ui.area_box.visible = false
	(m.hands_vp.get_parent() as CanvasItem).visible = false
	m.phase = "pose"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vrid: RID = m.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vrid, true)
	var out := []
	for v in views:
		var at := _anchor(String(v["ancora"]))
		if not _check(at != Vector3.INF, "ancora %s" % v["ancora"]):
			continue
		var off: Array = v.get("scarto", [0, 0])
		var look := _anchor(String(v.get("verso", v["ancora"])))
		_check(look != Vector3.INF, "verso %s" % v.get("verso", v["ancora"]))
		var lo: Array = v.get("verso_scarto", [0, 1.2, 0])
		_teleport(at + Vector3(float(off[0]), 0.0, float(off[1])))
		_look_at(look + Vector3(float(lo[0]), float(lo[1]), float(lo[2])))
		await _wait(1.2)
		var ms := []
		var last := Time.get_ticks_usec()
		for i in 150:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			ms.append((now - last) / 1000.0)
			last = now
		ms.sort()
		var tot := 0.0
		for x in ms:
			tot += x
		var r := {"id": v["id"], "fps": snappedf(1000.0 * ms.size() / tot, 0.1), "ms_medio": snappedf(tot / ms.size(), 0.01),
			"ms_p50": snappedf(ms[75], 0.01), "ms_p99": snappedf(ms[148], 0.01),
			"draw_call": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"triangoli": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			"vram_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 0.1),
			"cpu_render_ms": snappedf(RenderingServer.viewport_get_measured_render_time_cpu(vrid), 0.01),
			"fisica_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01),
			"ram_mb": snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1), "nodi": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			"pos": [snappedf(m.player.global_position.x, 0.01), snappedf(m.player.global_position.z, 0.01)]}
		out.append(r)
		_info("%s: %.1f FPS, p99 %.1f ms, %d draw call, %d triangoli" % [v["id"], r["fps"], r["ms_p99"], r["draw_call"], r["triangoli"]])
		await _shot(String(v["id"]))
	if shot_dir != "":
		var f := FileAccess.open("%s/osserva_%s.json" % [shot_dir, zid], FileAccess.WRITE)
		f.store_string(JSON.stringify({"zona": zid, "qualita": q, "carica_ms": snappedf(load_ms, 1.0), "gpu": RenderingServer.get_video_adapter_name(),
			"finestra": [m.get_viewport().get_visible_rect().size.x, m.get_viewport().get_visible_rect().size.y], "scala_3d": m.get_viewport().scaling_3d_scale, "punti": out}, "  "))
	_check(out.size() == views.size(), "osservati %d punti su %d" % [out.size(), views.size()])


## Un posto della zona per nome: start, lake, exit, landmark, boss, stanza:N, indizio:ID, luogo:ID, fuoco:N, capanno.
func _anchor(a: String) -> Vector3:
	var w = m.world
	var k := a.get_slice(":", 0)
	var arg := a.get_slice(":", 1) if a.contains(":") else ""
	match k:
		"start": return w.start_pos
		"lake": return Vector3(w.lake_c.x, 0, w.lake_c.y) if w.lake_c.x < 9999.0 else Vector3.INF
		"exit": return w.exit_pos if w.has_exit else Vector3.INF
		"landmark": return w.landmark_pos
		"capanno": return m.esplora.hut_pos
		"fuoco": return m.esplora.fires[int(arg)]["pos"] if int(arg) < m.esplora.fires.size() else Vector3.INF
		"boss":
			for z in m.zombies:
				if z["boss"]:
					return (z["body"] as Node3D).global_position
		"stanza":
			var rooms: Array = w.inter.get("rooms", [])
			if int(arg) < rooms.size():
				var c := Vector2.ZERO
				for p in rooms[int(arg)]:
					c += p
				c /= rooms[int(arg)].size()
				return Vector3(c.x, 0, c.y)
		"lotto", "strada_lotto":   # il centro di un lotto (Bella Farnia) o il punto di strada più vicino
			if int(arg) < w.lots.size():
				var c: Vector2 = w.lots[int(arg)][0]
				if k == "lotto":
					return Vector3(c.x, 0, c.y)
				var best := Vector2.INF
				for r in w.data["roads"]:
					for i in r["p"].size() - 1:
						var q := Geometry2D.get_closest_point_to_segment(c, w._v2(r["p"][i]), w._v2(r["p"][i + 1]))
						if best == Vector2.INF or q.distance_to(c) < best.distance_to(c):
							best = q
				return Vector3(best.x, 0, best.y)
		"indizio", "luogo":
			for s in (m.esplora.clue_spots if k == "indizio" else m.esplora.spots):
				if s["id"] == arg:
					return s["pos"]
		"strada":   # punto N lungo la strada dalla partenza all'uscita
			var rt: PackedVector2Array = w.route(Vector2(w.start_pos.x, w.start_pos.z), Vector2(w.exit_pos.x, w.exit_pos.z) if w.has_exit else Vector2(w.landmark_pos.x, w.landmark_pos.z))
			if rt.size() > 0:
				var q: Vector2 = rt[clampi(int(float(arg) * (rt.size() - 1)), 0, rt.size() - 1)]
				return Vector3(q.x, 0, q.y)
	return Vector3.INF


func t_comandi() -> void:
	m.start_zone("colle_piuccio", false)
	await _wait(1.5)
	await _press(KEY_ESCAPE)
	await _wait(0.5)
	m._commands_menu()
	await _wait(0.5)
	_check(m.ui.m_keys.visible, "la sezione Comandi mostra i tasti")
	await _shot("comandi")
