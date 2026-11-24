extends Node
## Esplorazione e missione del bosco (storia.md LVL-B, SYS-EXPLORE-01).
## - In ogni mappa, luoghi secondari fuori dal percorso: una struttura, un appunto che lega la storia, una scorta.
##   Il primo passaggio vicino li "scopre" (contatore per zona).
## - Bosco del Circeo, di notte: il capanno del guardiaparco col diario, poi tre fuochi dei custodi da riaccendere.
##   Ogni fuoco richiama le bestie di Circe; al terzo sorge l'alba e il sentiero per Sabaudia si apre.

const Gen = preload("res://scripts/gen.gd")
const Creatures = preload("res://scripts/creatures.gd")

## Bella Farnia, gli indizi del primo sigillo (storia.md LVL-01): si trovano passandoci accanto, l'appunto si legge con E.
## [id, nome, frazione del percorso, lato (m), didascalia al ritrovamento, titolo, testo]
const INDIZI := [
	["rimessa", "la rimessa agricola", 0.26, 13.0,
		"Sul muro della rimessa, a carboncino: il cilindro. Lo stesso. Disegnato molto prima della mareggiata.",
		"Disegno sul muro della rimessa",
		"Il cilindro, disegnato a carboncino con una precisione impossibile: le incrostazioni, il tappo, i segni.\n\nSotto, con la stessa mano: «Il primo sigillo è dove il fango si muove. Lo custodisce chi ha le corna.»\n\nLa data è del 1932, l'anno in cui cominciò la bonifica."],
	["radio", "la radio del casale", 0.5, -13.0,
		"Fra le scariche, una voce che non è di nessuna stazione pronuncia un nome in una lingua che non conosci. Poi il tuo.",
		"La radio del casale",
		"Una radio a valvole, accesa, senza corrente.\n\nFra le scariche una voce scandisce un nome in una lingua morta: «Uekenbahr». Poi, in dialetto, quasi gentile: «Aniele. Il guardiano del primo sigillo ha le corna e la pelle dura. Quando cade, i primi tornano a casa.»"],
]

## zona -> [[id, nome, struttura, frazione del percorso, lato (m), titolo dell'appunto, testo, scorta], ...]
const LUOGHI := {
	"bella_farnia": [
		["edicola_bonifica", "l'Edicola della Bonifica", "edicola", 0.3, 32.0, "Ex voto, 1934",
			"«Per grazia ricevuta. La palude se n'è andata e ci ha lasciato la terra.»\n\nPiù sotto, a matita, un'altra mano: «La palude non se n'è andata. Dorme sotto i campi. E sogna.»", "kit"],
		["idrovora", "l'Idrovora abbandonata", "idrovora", 0.62, -38.0, "Registro delle pompe",
			"Notte del 12: le pompe girano al contrario. L'acqua sale dai canali invece di scendere al mare.\n\nIl lago verde cresce di un palmo ogni volta che qualcuno, in paese, si addormenta.", "cartucce"],
	],
	"conad": [
		["furgone", "il furgone delle consegne", "furgone", 0.5, 22.0, "Bolla di consegna",
			"Data di consegna: oggi.\nData di consegna: oggi.\nData di consegna: oggi.\n\nLa stessa riga, stampata cento volte. In fondo, a penna: «Qui il giorno non finisce mai.»", "kit"],
	],
	"colle_piuccio": [
		["meridiana", "la Meridiana dello Zodiaco", "meridiana", 0.35, 30.0, "Inciso sul quadrante",
			"Le vie di Colle Piuccio hanno i nomi delle costellazioni.\n\nMa l'ombra di questa meridiana gira al contrario, e si ferma su un'ora che sul quadrante non c'è. Qualcuno l'ha incisa col coltello: «L'ora di Uekenbahr».", "cella"],
		["piscina", "la piscina vuota", "piscina", 0.7, -34.0, "Cartolina mai spedita",
			"«Cara mamma, la villa è bellissima e la piscina pure. Stanotte però qualcuno nuotava sul fondo. Ed era vuota. Domani torniamo a Roma.»\n\nIl francobollo non è mai stato timbrato.", "benzina"],
	],
	"conad_notte": [
		["cabina", "la cabina del parcheggio", "cabina", 0.5, -24.0, "Cartello sul vetro",
			"«CHIUSO. Il custode è andato a cercare l'alba nel Bosco del Circeo.»\n\nSotto, con un'altra penna: «Non è tornato. Ha lasciato acceso solo il primo fuoco.»", "bottiglia"],
	],
	"circeo": [
		["recinto_daini", "il recinto dei daini", "recinto", 0.5, -30.0, "Cartello del Parco",
			"«Area faunistica. Non dare da mangiare ai daini.»\n\nGraffiato sotto, col coltello: «Non sono più daini. In questo bosco Circe trasformava gli uomini in bestie. Lo fa ancora.»", "proiettili"],
	],
	"sabaudia": [
		["pontile", "il pontile sul lago di Paola", "pontile", 0.3, 34.0, "Biglietto del traghetto",
			"Sabaudia, città di fondazione: costruita in 253 giorni sulla palude prosciugata.\n\nSul retro: «Ogni città nuova copre qualcosa di vecchio. Sotto la Torre c'è il terzo sigillo.»", "kit"],
		["edicola_pescatore", "l'Edicola del Pescatore", "edicola", 0.6, -30.0, "Foglio piegato nel muro",
			"«Tanto tempo fa un pescatore del Circeo trovò un cilindro sulla riva, dopo una mareggiata. Dentro c'era un papiro.»\n\nIn fondo, una firma che conosci: Aniele.", "cartucce"],
	],
}

## i tre fuochi del bosco: [nome, frazione del percorso, lato (m), bestie richiamate]
const FUOCHI := [
	["la Pietra della Maga", 0.36, 30.0, ["lupo", "lupo"]],
	["la Pietra del Lago", 0.6, -32.0, ["daino", "daino", "lupo"]],
	["la Pietra del Promontorio", 0.82, 28.0, ["sasquatch", "lupo"]],
]
const DIARIO := "«Quarta notte senza alba. Le bestie escono dai lecci quando il fuoco si spegne: lupi che camminano dritti come uomini, daini con gli occhi rossi, e quello grosso che spezza i pini.\n\nI vecchi del Parco dicevano che qui Circe trasformava gli uomini in bestie, e che i custodi accesero tre fuochi sulle pietre antiche per tenerla chiusa nella notte. Finché ardono, la notte non può restare.\n\nLi ho lasciati spegnere io. Chi trova il mio fucile: riaccendili. E non lasciare mai che il buio ti stia alle spalle.»\n\n— Il guardiaparco"

var m: Node
var nodes := []          # nodi creati nella zona
var spots := []          # {id, nome, pos, found}
var found := []          # id dei luoghi scoperti (salvati)
var diary := false       # diario del guardiaparco letto
var lit := []            # nomi dei fuochi accesi (salvati)
var dawn := false        # Bosco del Circeo completato
var fires := []          # {name, pos, it, lit, light}
var hut_pos := Vector3.INF
var block_t := 0.0
var clues := []          # indizi del primo sigillo trovati (salvati)
var freed := false       # primi antenati liberati alla morte di Maze (salvato)
var clue_spots := []     # {id, nome, pos, didascalia}


func _ready() -> void:
	m = get_parent()


func clear() -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.queue_free()
	nodes = []
	spots = []
	fires = []
	clue_spots = []
	hut_pos = Vector3.INF


func setup(zone: String) -> void:
	clear()
	for l in LUOGHI.get(zone, []):
		var pos := _spot(float(l[3]), float(l[4]))
		_build_place(String(l[2]), pos, String(l[0]))
		_make_note(pos + Vector3(0.0, 0.0, 1.6), "luogo_" + String(l[0]), String(l[5]), String(l[6]))
		var k: int = 1400 + _idx(zone, String(l[0]))
		if not (k in m.taken):
			m._make_pickup(String(l[7]), pos + Vector3(1.6, 0, 1.2), k)
		spots.append({"id": String(l[0]), "name": String(l[1]), "pos": pos})
	if zone == "circeo":
		_setup_wood()
	if zone == "bella_farnia":
		_setup_clues()


## Un punto fuori dal percorso: a una frazione della strada dall'arrivo all'uscita, spostato di lato, lontano dalle case.
func _spot(frac: float, side: float) -> Vector3:
	var w = m.world
	var a: Vector3 = w.start_pos
	if m.zone == "bella_farnia" and w.lake_c.x < 9999.0:
		a = Vector3(w.lake_c.x, 0, w.lake_c.y)   # dopo il lago si parte da lì (come _path_points in main.gd)
	var b: Vector3 = w.exit_pos if w.has_exit else w.landmark_pos
	var d := Vector2(b.x - a.x, b.z - a.z)
	var L := maxf(d.length(), 1.0)
	var p := Vector2(a.x, a.z) + d * frac
	var n := Vector2(-d.y, d.x) / L
	for extra in [0.0, 8.0, 16.0, -8.0, 24.0, -16.0, 32.0]:
		var q: Vector2 = p + n * (side + signf(side) * float(extra))
		q.x = clampf(q.x, -w.half + 12.0, w.half - 12.0)
		q.y = clampf(q.y, -w.half + 12.0, w.half - 12.0)
		if not w.near_building(q, 6.0):
			return Vector3(q.x, 0, q.y)
	return Vector3(p.x, 0, p.y) + Vector3(n.x, 0, n.y) * side


func _idx(zone: String, id: String) -> int:
	var i := 0
	for z in LUOGHI:
		for l in LUOGHI[z]:
			if z == zone and l[0] == id:
				return i
			i += 1
	return 99


# ------------------------------------------------------------------ strutture
func _root(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	m.add_child(n)
	n.global_position = pos
	nodes.append(n)
	return n


func _box(parent: Node3D, size: Vector3, col: Color, pos: Vector3, rot := Vector3.ZERO, solid := true) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	m._mesh(parent, bm, Gen.mat(col, 0.85), pos, Vector3.ONE, rot)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = m.L_WORLD
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
		body.position = pos
		body.rotation = rot
		parent.add_child(body)


func _cyl(parent: Node3D, r: float, h: float, col: Color, pos: Vector3, rot := Vector3.ZERO) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 12
	m._mesh(parent, c, Gen.mat(col, 0.8), pos, Vector3.ONE, rot)


func _build_place(kind: String, pos: Vector3, id: String) -> void:
	var n := _root(pos)
	n.rotation.y = float(hash(id) % 628) / 100.0
	var stone := Color(0.62, 0.58, 0.5)
	var rust := Color(0.42, 0.25, 0.15)
	var wood := Color(0.36, 0.25, 0.16)
	match kind:
		"edicola":   # edicola votiva: pilastro, nicchia, tettuccio, lumino
			_box(n, Vector3(1.0, 1.8, 0.7), Color(0.85, 0.8, 0.7), Vector3(0, 0.9, 0))
			_box(n, Vector3(0.6, 0.6, 0.12), Color(0.2, 0.25, 0.45), Vector3(0, 1.35, 0.32), Vector3.ZERO, false)
			_box(n, Vector3(1.2, 0.12, 0.9), Color(0.55, 0.22, 0.15), Vector3(0, 1.86, 0), Vector3(0, 0, 0), false)
			var lamp := OmniLight3D.new()
			lamp.light_color = Color(1.0, 0.6, 0.25)
			lamp.light_energy = 1.2
			lamp.omni_range = 5.0
			lamp.position = Vector3(0, 1.2, 0.6)
			n.add_child(lamp)
			m._mesh(n, _sphere(0.04), Gen.glow(Color(1.0, 0.6, 0.2), 3.0), Vector3(0, 1.1, 0.45))
		"idrovora":   # casotto della bonifica con tubi arrugginiti
			_box(n, Vector3(4.0, 3.2, 3.0), Color(0.72, 0.6, 0.45), Vector3(0, 1.6, 0))
			_box(n, Vector3(4.4, 0.25, 3.4), Color(0.45, 0.2, 0.14), Vector3(0, 3.3, 0), Vector3.ZERO, false)
			for k in 3:
				_cyl(n, 0.22, 3.0, rust, Vector3(-1.2 + k * 1.2, 0.5, 2.6), Vector3(PI / 2, 0, 0))
		"meridiana":   # quadrante su colonna, gnomone storto
			_cyl(n, 0.35, 1.0, stone, Vector3(0, 0.5, 0))
			_cyl(n, 0.7, 0.08, Color(0.75, 0.72, 0.62), Vector3(0, 1.04, 0))
			_box(n, Vector3(0.04, 0.5, 0.3), rust, Vector3(0, 1.3, 0), Vector3(0.6, 0, 0), false)
		"piscina":   # bordo di una piscina vuota, fondo scuro e macchiato
			_box(n, Vector3(6.0, 0.05, 3.6), Color(0.16, 0.3, 0.34), Vector3(0, 0.03, 0), Vector3.ZERO, false)
			for s in [-1, 1]:
				_box(n, Vector3(6.4, 0.3, 0.3), Color(0.85, 0.85, 0.82), Vector3(0, 0.15, s * 1.95))
				_box(n, Vector3(0.3, 0.3, 3.6), Color(0.85, 0.85, 0.82), Vector3(s * 3.05, 0.15, 0))
			_box(n, Vector3(1.2, 0.02, 0.8), Color(0.35, 0.03, 0.03), Vector3(1.0, 0.06, 0.4), Vector3.ZERO, false)
		"furgone":   # furgone bianco con le portiere aperte
			_box(n, Vector3(2.0, 2.1, 3.6), Color(0.88, 0.88, 0.86), Vector3(0, 1.35, 0))
			_box(n, Vector3(2.0, 1.4, 1.2), Color(0.85, 0.85, 0.83), Vector3(0, 1.0, 2.35))
			_box(n, Vector3(1.9, 0.6, 0.05), Color(0.2, 0.3, 0.35), Vector3(0, 1.4, 2.96), Vector3.ZERO, false)
			for k in 4:
				_cyl(n, 0.35, 0.25, Color(0.06, 0.06, 0.06), Vector3((k % 2 - 0.5) * 2.0, 0.35, (k / 2 - 0.5) * 3.2), Vector3(0, 0, PI / 2))
		"cabina":   # garitta del parcheggio con il vetro illuminato
			_box(n, Vector3(1.6, 2.4, 1.6), Color(0.5, 0.55, 0.6), Vector3(0, 1.2, 0))
			m._mesh(n, _quad(Vector2(1.2, 0.8)), Gen.glow(Color(0.6, 0.75, 0.6), 0.8), Vector3(0, 1.5, 0.81))
			_box(n, Vector3(3.0, 0.1, 0.1), Color(0.9, 0.2, 0.15), Vector3(2.2, 1.0, 0), Vector3.ZERO, false)
		"recinto":   # pali storti e rete strappata
			for k in 10:
				var a := TAU * k / 10.0
				_box(n, Vector3(0.12, 1.4, 0.12), wood, Vector3(cos(a) * 4.0, 0.7, sin(a) * 4.0), Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), false)
			_box(n, Vector3(0.9, 0.9, 0.05), Color(0.85, 0.8, 0.6), Vector3(0, 1.2, 4.1), Vector3.ZERO, false)
		"pontile":   # assi su pali, verso l'acqua
			for k in 7:
				_box(n, Vector3(1.6, 0.08, 0.5), wood, Vector3(0, 0.6, -k * 0.55), Vector3.ZERO, true)
			for k in 4:
				_cyl(n, 0.08, 1.2, wood, Vector3((k % 2 - 0.5) * 1.5, 0.3, -k * 1.1))


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


func _quad(sz: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = sz
	return q


## Foglio a terra o appoggiato, che brilla appena: E per leggerlo.
func _make_note(pos: Vector3, id: String, title: String, text: String, on_read: Callable = Callable()) -> Dictionary:
	var n := _root(pos)
	m._mesh(n, _quad(Vector2(0.24, 0.32)), Gen.glow(Color(0.95, 0.92, 0.8), 0.6), Vector3(0, 0.9, 0), Vector3.ONE, Vector3(-0.6, 0, 0))
	_box(n, Vector3(0.5, 0.85, 0.4), Color(0.3, 0.22, 0.15), Vector3(0, 0.42, 0), Vector3.ZERO, false)
	var body := StaticBody3D.new()
	body.collision_layer = m.L_INTERACT
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.6, 1.0, 0.6)
	cs.shape = sh
	cs.position.y = 0.5
	body.add_child(cs)
	n.add_child(body)
	var it := {"id": id, "kind": "note", "body": body, "title": title, "text": text, "done": id in m.done}
	if on_read.is_valid():
		it["on_read"] = on_read
	body.set_meta("inter", it)
	return it


# ------------------------------------------------------------------ Bella Farnia: gli indizi del primo sigillo
func _setup_clues() -> void:
	for c in INDIZI:
		var pos := _spot(float(c[2]), float(c[3]))
		var n := _root(pos)
		var wood := Color(0.42, 0.34, 0.24)
		if c[0] == "rimessa":   # rimessa aperta sul davanti, attrezzi, il disegno sul muro di fondo
			_box(n, Vector3(5.0, 3.0, 0.2), wood, Vector3(0, 1.5, -2.0))
			_box(n, Vector3(0.2, 3.0, 4.0), wood, Vector3(-2.5, 1.5, 0))
			_box(n, Vector3(0.2, 3.0, 4.0), wood, Vector3(2.5, 1.5, 0))
			_box(n, Vector3(5.6, 0.15, 4.6), Color(0.4, 0.2, 0.15), Vector3(0, 3.1, 0), Vector3(0.1, 0, 0), false)
			m._mesh(n, _quad(Vector2(1.4, 1.0)), Gen.glow(Color(0.85, 0.8, 0.65), 0.35), Vector3(0, 1.7, -1.88))
			_cyl(n, 0.09, 0.9, Color(0.1, 0.1, 0.1), Vector3(0, 1.7, -1.86), Vector3(0, 0, PI / 2))   # il cilindro, a carboncino
			_box(n, Vector3(1.6, 0.9, 0.9), Color(0.5, 0.15, 0.1), Vector3(-1.4, 0.45, -1.2))      # vecchia seminatrice
		else:   # tavolo all'aperto davanti al casale, la radio che brilla
			_box(n, Vector3(1.4, 0.8, 0.8), wood, Vector3(0, 0.4, 0))
			_box(n, Vector3(0.5, 0.32, 0.25), Color(0.35, 0.22, 0.12), Vector3(0, 0.96, 0), Vector3.ZERO, false)
			m._mesh(n, _quad(Vector2(0.3, 0.12)), Gen.glow(Color(1.0, 0.75, 0.3), 1.5), Vector3(0, 1.0, 0.13))
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.7, 0.3)
			l.light_energy = 0.8
			l.omni_range = 4.0
			l.position = Vector3(0, 1.3, 0.4)
			n.add_child(l)
		_make_note(pos + (Vector3(0.8, 0, -0.6) if c[0] == "rimessa" else Vector3(1.2, 0, 0.6)), "indizio_" + String(c[0]), String(c[5]), String(c[6]))
		clue_spots.append({"id": String(c[0]), "name": String(c[1]), "pos": pos, "cap": String(c[4])})


func _find_clue(c: Dictionary) -> void:
	clues.append(c["id"])
	m.sfx.play("saved", -4.0, 0.8)
	if c["id"] == "radio":
		m.sfx.set_radio(0.9)
		get_tree().create_timer(2.5).timeout.connect(func(): m.sfx.set_radio(0.0))
	m.ui.caption(c["cap"])
	get_tree().create_timer(7.0).timeout.connect(func(): if m.ui.cap_l.text == c["cap"]: m.ui.caption(""))
	m.ui.toast("Indizio del primo sigillo (%d/%d): %s · E per leggere" % [clues.size(), INDIZI.size(), c["name"]])


## Obiettivo di Bella Farnia al posto di «Strada per…»: prima gli indizi, poi il guardiano. [] = nessuno.
func clue_objective() -> Array:
	if m.zone != "bella_farnia" or clue_spots.is_empty() or freed:
		return []
	var pp: Vector3 = m.player.global_position
	var best := {}
	for c in clue_spots:
		if not (c["id"] in clues) and (best.is_empty() or pp.distance_to(c["pos"]) < pp.distance_to(best["pos"])):
			best = c
	if not best.is_empty():
		return ["Indizi del primo sigillo (%d/%d): %s" % [clues.size(), INDIZI.size(), best["name"]], best["pos"]]
	for z in m.zombies:
		if z["kind"] == "bufalaro" and not z["dead"]:
			return ["Il guardiano del primo sigillo ha le corna: trova Maze", (z["body"] as Node3D).global_position]
	return []


## Maze cade: il primo sigillo brucia e i primi antenati, contadini della bonifica, salgono dal fango e svaniscono.
func _free_ancestors(at: Vector3) -> void:
	freed = true
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.9, 1.0, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.4, 0.7, 0.9)
	mat.emission_energy_multiplier = 0.8
	for k in 5:
		var g := _root(at + Vector3(cos(k * 1.26) * 3.5, -1.6, sin(k * 1.26) * 3.5))
		var rig: Dictionary = Creatures.build_zombie("contadino", 700 + k)
		g.add_child(rig["root"])
		for mi in (rig["root"] as Node3D).find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = mat
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tw := create_tween()
		tw.tween_property(g, "global_position:y", 5.0, 7.0).set_delay(k * 0.3)
	var fade := create_tween()
	fade.tween_property(mat, "albedo_color:a", 0.0, 3.0).set_delay(5.0)
	m.ui.caption("Il primo sigillo brucia. Dal fango salgono le ombre dei contadini della bonifica, e svaniscono: i primi antenati sono liberi.")
	get_tree().create_timer(8.0).timeout.connect(func(): m.ui.caption(""))


# ------------------------------------------------------------------ Bosco del Circeo: la notte di Circe
func _setup_wood() -> void:
	# capanno del guardiaparco vicino al sentiero: il fucile dentro (main.gd lo piazza con hut_spot) e il diario
	hut_pos = hut_spot()
	var h := _root(hut_pos)
	var wood := Color(0.34, 0.23, 0.14)
	_box(h, Vector3(4.0, 2.4, 0.15), wood, Vector3(0, 1.2, -1.75))          # parete di fondo
	_box(h, Vector3(0.15, 2.4, 3.5), wood, Vector3(-2.0, 1.2, 0))           # lati
	_box(h, Vector3(0.15, 2.4, 3.5), wood, Vector3(2.0, 1.2, 0))
	_box(h, Vector3(1.3, 2.4, 0.15), wood, Vector3(-1.35, 1.2, 1.75))       # davanti, con la porta aperta in mezzo
	_box(h, Vector3(1.3, 2.4, 0.15), wood, Vector3(1.35, 1.2, 1.75))
	_box(h, Vector3(4.6, 0.15, 4.2), Color(0.25, 0.2, 0.15), Vector3(0, 2.5, 0), Vector3(0.12, 0, 0), false)
	var lamp := OmniLight3D.new()   # lanterna rimasta accesa
	lamp.light_color = Color(1.0, 0.7, 0.35)
	lamp.light_energy = 1.4
	lamp.omni_range = 6.0
	lamp.position = Vector3(0.8, 1.6, -1.0)
	h.add_child(lamp)
	m._mesh(h, _sphere(0.06), Gen.glow(Color(1.0, 0.7, 0.3), 3.0), Vector3(0.8, 1.6, -1.0))
	_make_note(hut_pos + Vector3(-0.9, 0, -1.0), "diario_guardiaparco", "Diario del guardiaparco", DIARIO, _read_diary)
	# i tre fuochi dei custodi, fuori dal sentiero
	for f in FUOCHI:
		var pos := _spot(float(f[1]), float(f[2]))
		var n := _root(pos)
		_box(n, Vector3(1.6, 0.5, 1.6), Color(0.45, 0.43, 0.4), Vector3(0, 0.25, 0))           # pietra antica
		_cyl(n, 0.45, 0.3, Color(0.2, 0.18, 0.16), Vector3(0, 0.65, 0))                          # bracere
		for k in 4:   # menhir intorno
			var a := TAU * k / 4.0 + 0.4
			_box(n, Vector3(0.5, 2.2, 0.4), Color(0.5, 0.48, 0.44), Vector3(cos(a) * 2.6, 1.1, sin(a) * 2.6), Vector3(0, a, randf_range(-0.1, 0.1)))
		var body := StaticBody3D.new()
		body.collision_layer = m.L_INTERACT
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(1.8, 1.4, 1.8)
		cs.shape = sh
		cs.position.y = 0.7
		body.add_child(cs)
		n.add_child(body)
		var it := {"id": "fuoco_" + String(f[0]), "kind": "fire", "name": String(f[0]), "body": body}
		body.set_meta("inter", it)
		var fd := {"name": String(f[0]), "pos": pos, "node": n, "lit": false, "beasts": f[3]}
		fires.append(fd)
		if String(f[0]) in lit:
			_light(fd, false)
	_apply_night()


func hut_spot() -> Vector3:
	return _spot(0.22, 14.0)


func _read_diary() -> void:
	if not diary:
		diary = true
		m.sfx.play("saved")
		m.ui.toast("Obiettivo: riaccendi i tre fuochi dei custodi")


func prompt(it: Dictionary) -> String:
	for fd in fires:
		if fd["name"] == it["name"]:
			return ("%s arde" % _cap(String(it["name"]))) if fd["lit"] else "E — Accendi il fuoco: %s" % it["name"]
	return ""


func interact(it: Dictionary) -> void:
	for fd in fires:
		if fd["name"] == it["name"] and not fd["lit"]:
			_light(fd, true)


func _light(fd: Dictionary, live: bool) -> void:
	fd["lit"] = true
	var n: Node3D = fd["node"]
	var fl: CPUParticles3D = m._flames(0.35, 40)
	fl.position.y = 0.8
	n.add_child(fl)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 3.5
	l.omni_range = 16.0
	l.position.y = 1.6
	n.add_child(l)
	if not live:
		return
	if not (fd["name"] in lit):
		lit.append(fd["name"])
	m.sfx.play("flame_start", 0.0, 0.8)
	m.sfx.play("howl", -2.0, randf_range(0.85, 1.0))
	m.shake = maxf(m.shake, 0.3)
	# il fuoco richiama le bestie di Circe dal buio
	var k := 0
	for kind in fd["beasts"]:
		var a := randf() * TAU
		var p: Vector3 = fd["pos"] + Vector3(cos(a), 0, sin(a)) * randf_range(16.0, 22.0)
		var z: Dictionary = m._make_zombie(String(kind), p, 960 + lit.size() * 5 + k)
		z["state"] = "chase"
		k += 1
	_apply_night()
	if lit.size() >= FUOCHI.size():
		_dawn()
	else:
		m.ui.toast("%s arde (%d/3). Qualcosa ulula, più vicino." % [_cap(String(fd["name"])), lit.size()])


func _cap(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)


func _dawn() -> void:
	dawn = true
	m.sfx.play("saved")
	m._add_super(50.0)
	m.bullets = mini(30, m.bullets + 5)
	m.ui.area("Alba sul Circeo", "I tre fuochi ardono. La notte di Circe si è spezzata.")
	m.ui.toast("Il sentiero per Sabaudia è aperto · supercarica +50% · proiettili +5")
	_apply_night()


## Buio pesto all'arrivo; ogni fuoco riporta un po' di luce; al terzo, l'alba.
func _apply_night() -> void:
	var k := 1.0 if dawn else float(lit.size()) / float(FUOCHI.size()) * 0.6
	m.sun.light_energy = lerpf(0.05, 0.4, k)
	m.sun.light_color = Color(0.55, 0.65, 0.85).lerp(Color(1.0, 0.8, 0.6), k)
	m.env.ambient_light_energy = lerpf(0.1, 0.4, k)
	m.env.fog_light_color = Color(0.06, 0.09, 0.08).lerp(Color(0.55, 0.5, 0.42), k)


## Ogni passo: scoperte e, nel bosco, gli obiettivi della missione. true = obiettivo gestito qui (e uscita chiusa).
func update(dt: float) -> bool:
	var pp: Vector3 = m.player.global_position
	for s in spots:
		if not (s["id"] in found) and pp.distance_to(s["pos"]) < 12.0:
			found.append(s["id"])
			var tot := 0
			var got := 0
			for t in spots:
				tot += 1
				if t["id"] in found:
					got += 1
			m.sfx.play("pick", -6.0, 0.7)
			m.ui.toast("Luogo scoperto: %s (%d/%d in questa zona)" % [s["name"], got, tot])
	if m.zone == "bella_farnia":
		for c in clue_spots:
			if not (c["id"] in clues) and pp.distance_to(c["pos"]) < 7.0:
				_find_clue(c)
		if not freed:
			for z in m.zombies:
				if z["kind"] == "bufalaro" and z["dead"]:
					_free_ancestors((z["body"] as Node3D).global_position)
	if m.zone != "circeo" or dawn or fires.is_empty():
		return false
	block_t -= dt
	var w = m.world
	if w.has_exit and Vector2(pp.x - w.exit_pos.x, pp.z - w.exit_pos.z).length() < 9.0 and block_t <= 0.0:
		block_t = 4.0
		m.ui.toast("La nebbia verde chiude il sentiero. Finché è notte, il bosco non ti lascia andare.")
	if not diary:
		m._objective("Trova il capanno del guardiaparco", hut_pos)
		return true
	var best := Vector3.INF
	for fd in fires:
		if not fd["lit"] and (best == Vector3.INF or pp.distance_to(fd["pos"]) < pp.distance_to(best)):
			best = fd["pos"]
	m._objective("Riaccendi i fuochi dei custodi (%d/3)" % lit.size(), best)
	return true


func to_save() -> Dictionary:
	return {"found": found, "diary": diary, "lit": lit, "dawn": dawn, "clues": clues, "freed": freed}


func from_save(d: Dictionary) -> void:
	found = d.get("found", []).duplicate()
	diary = bool(d.get("diary", false))
	lit = d.get("lit", []).duplicate()
	dawn = bool(d.get("dawn", false))
	clues = d.get("clues", []).duplicate()
	freed = bool(d.get("freed", false))
