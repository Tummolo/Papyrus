extends Node
## Esplorazione e missione del bosco (storia.md LVL-B, SYS-EXPLORE-01).
## - In ogni mappa, luoghi secondari fuori dal percorso: una struttura, un appunto che lega la storia, una scorta.
##   Il primo passaggio vicino li "scopre" (contatore per zona).
## - Bosco del Circeo, di notte: il capanno del guardiaparco col diario, poi tre fuochi dei custodi da riaccendere.
##   Ogni fuoco richiama le bestie di Circe; al terzo sorge l'alba e il sentiero per Sabaudia si apre.

const Gen = preload("res://scripts/gen.gd")
const Creatures = preload("res://scripts/creatures.gd")
const Props = preload("res://scripts/props.gd")

## Gli indizi dei tre sigilli (storia.md LVL-01, LVL-02, LVL-03): si trovano passandoci accanto, l'appunto si legge con E.
## zona -> [[id, nome, struttura, frazione del percorso, lato (m), didascalia al ritrovamento, titolo, testo], ...]
const INDIZI := {
	"bella_farnia": [
		["rimessa", "la rimessa agricola", "rimessa", 0.26, 13.0,
			"Sul muro della rimessa, a carboncino: il cilindro. Lo stesso. Disegnato molto prima della mareggiata.",
			"Disegno sul muro della rimessa",
			"Il cilindro, disegnato a carboncino con una precisione impossibile: le incrostazioni, il tappo, i segni.\n\nSotto, con la stessa mano: «Il primo sigillo è dove il fango si muove. Lo custodisce chi ha le corna.»\n\nLa data è del 1932, l'anno in cui cominciò la bonifica."],
		["radio", "la radio del casale", "radio", 0.5, -13.0,
			"Fra le scariche, una voce che non è di nessuna stazione pronuncia un nome in una lingua che non conosci. Poi il tuo.",
			"La radio del casale",
			"Una radio a valvole, accesa, senza corrente.\n\nFra le scariche una voce scandisce un nome in una lingua morta: «Uekenbahr». Poi, in dialetto, quasi gentile: «Aniele. Il guardiano del primo sigillo ha le corna e la pelle dura. Quando cade, i primi tornano a casa.»"],
	],
	"colle_piuccio": [
		["lettera", "la cassetta delle lettere", "cassetta", 0.3, 12.0,
			"Nella cassetta di una villa chiusa, una lettera indirizzata a te. Il timbro è del 1934.",
			"Lettera ad Aniele, 1934",
			"«Caro Aniele, quando leggerai questa lettera non saremo più vivi, ma nemmeno morti. Siamo i custodi, e tu sei l'ultimo.\n\nIl secondo sigillo è dove la gente chiude le porte e non le riapre. Lo custodisce l'Immondo, che non si lava via la vergogna. La sua melma ti rallenta, le sue mosche spengono la luce. Teme una cosa sola: il fuoco.»\n\nNon c'è firma. Solo una chela disegnata a penna."],
		["specchio", "lo specchio nel giardino", "specchio", 0.55, -12.0,
			"Uno specchio in mezzo al giardino. Nel riflesso hai due mani. Il riflesso sorride prima di te.",
			"Inciso sulla cornice",
			"Sulla cornice dello specchio, inciso col coltello:\n\n«I nomi dei custodi sono scritti dove nessuno guarda: sotto le cose sporche. Il secondo gruppo dorme sotto la melma dell'Immondo. Quando brucia, i loro nomi tornano.»\n\nNel vetro, per un istante, le tue due mani bussano dall'altra parte."],
	],
	"sabaudia": [
		["spartito", "lo spartito del campanaro", "leggio", 0.3, 14.0,
			"Su un leggio in mezzo alla strada, uno spartito per campana. Le note sono nomi.",
			"Spartito per campana",
			"Uno spartito per una sola campana. Al posto delle note, nomi: centinaia, scritti fitti, uno per rintocco.\n\nIn fondo, a matita rossa: «Tre rintocchi chiamano i morti. Il quarto chiama lui, il Divoratore. Mangia i caduti per guarire: non lasciargliene.»"],
		["basamento", "il basamento senza nome", "basamento", 0.62, -14.0,
			"Un basamento di travertino. La statua non c'è, il nome è stato scalpellato via.",
			"Il basamento senza nome",
			"Su ogni basamento di Sabaudia manca un nome: non scalpellato, mangiato. I bordi delle lettere sono morsi.\n\nSotto, un'incisione più antica della città: «Il terzo sigillo è murato nella Torre. Il Divoratore di Mondi si è mangiato i nomi dei custodi, e li tiene lì. Quando cade, i nomi sono liberi.»"],
	],
}
## zona -> [quale sigillo, boss, obiettivo dopo gli indizi, didascalia della liberazione, tipo delle ombre]
const GUARDIANI := {
	"bella_farnia": ["primo", "bufalaro", "Il guardiano del primo sigillo ha le corna: trova Maze",
		"Il primo sigillo brucia. Dal fango salgono le ombre dei contadini della bonifica, e svaniscono: i primi antenati sono liberi.", "contadino"],
	"colle_piuccio": ["secondo", "signora", "Il guardiano del secondo sigillo è nella villa: brucia l'Immondo",
		"Il secondo sigillo brucia. Dalla melma si alzano le ombre dei villeggianti spariti, si chiamano per nome, e svaniscono.", "annegato"],
	"sabaudia": ["terzo", "campanaro", "",
		"Il terzo sigillo brucia. Dalla Torre escono i nomi, uno dopo l'altro, come rintocchi al contrario.", "contadino"],
}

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
var freed := []          # zone dove il guardiano è caduto e gli antenati sono liberi (salvato)
var clue_zone := ""
var radio_lv := 0.0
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
	clue_zone = ""
	radio_lv = 0.0
	hut_pos = Vector3.INF


func setup(zone: String) -> void:
	clear()
	for l in LUOGHI.get(zone, []):
		var pos := _spot(float(l[3]), float(l[4]))
		_build_place(String(l[2]), pos, String(l[0]))
		var note_off := Vector3(0.0, 0.0, 1.6)
		var pick_off := Vector3(1.6, 0, 1.2)
		if String(l[2]) == "idrovora" and Props.has("idrovora"):
			# l'idrovora è larga 14 m: foglio e scorta sul piazzale davanti alla serranda, non dentro i muri
			var rot := float(hash(String(l[0])) % 628) / 100.0
			note_off = Vector3(2.9, 0.06, 5.0).rotated(Vector3.UP, rot)
			pick_off = Vector3(0.2, 0.06, 5.5).rotated(Vector3.UP, rot)
		_make_note(pos + note_off, "luogo_" + String(l[0]), String(l[5]), String(l[6]))
		var k: int = 1400 + _idx(zone, String(l[0]))
		if not (k in m.taken):
			m._make_pickup(String(l[7]), pos + pick_off, k)
		spots.append({"id": String(l[0]), "name": String(l[1]), "pos": pos})
	if zone == "circeo":
		_setup_wood()
	if INDIZI.has(zone):
		_setup_clues(zone)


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
		if not w.near_building(q, 6.0) and not _nei_lotti(q):
			return Vector3(q.x, 0, q.y)
	return Vector3(p.x, 0, p.y) + Vector3(n.x, 0, n.y) * side


func _nei_lotti(q: Vector2) -> bool:
	for l in m.world.lots:
		if q.distance_to(l[0]) < float(l[1]) + 4.0:
			return true
	return false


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


func _box(parent: Node3D, size: Vector3, col: Color, pos: Vector3, rot := Vector3.ZERO, solid := true, visible := true) -> void:
	if visible:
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
		"edicola":   # edicola votiva: modello della Asset Factory, altrimenti pilastro, nicchia, tettuccio, lumino
			if Props.place(n, "edicola"):
				n.rotation.y = 0.0   # la nicchia guarda il foglio
				_box(n, Vector3(1.3, 2.4, 0.95), stone, Vector3(0, 1.2, 0), Vector3.ZERO, true, false)
				_lamp(n, Color(1.0, 0.62, 0.25), Vector3(0.2, 1.25, 0.45))
				return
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
		"idrovora":   # sala delle pompe della bonifica (Asset Factory 2.0, texture CC0); ripiego: casotto a scatole
			if Props.place(n, "idrovora"):
				# niente erba sotto l'impronta del modello (piazzale, vasca, canale): rettangolo ruotato con il nodo
				var poly := PackedVector2Array()
				for c in [Vector2(-8.2, -7.6), Vector2(8.2, -7.6), Vector2(8.2, 7.6), Vector2(-8.2, 7.6)]:
					var q: Vector2 = c.rotated(-n.rotation.y)
					poly.append(Vector2(pos.x, pos.z) + q)
				m.world._paint_poly(poly)
				m.world.map_tex.update(m.world.ground_img)
				return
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
	s.radial_segments = 14
	s.rings = 7
	return s


## Il disegno a carboncino della rimessa: intonaco sporco, il cilindro con i segni, la data 1932. Calcolato una volta sola.
static var _carb: ImageTexture = null


func _carboncino() -> ImageTexture:
	if _carb != null:
		return _carb
	var W := 360
	var H := 252
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGB8)
	var nz := FastNoiseLite.new()
	nz.frequency = 0.03
	nz.seed = 4
	# tavole di legno grigio della rimessa, verticali: venatura, fessure scure, chiodi
	var tono := []
	for i in 9:
		tono.append(0.36 + nz.get_noise_1d(i * 31.0) * 0.08)
	for y in H:
		for x in W:
			var tv := x / 42
			var fx := x % 42
			var k: float = tono[tv] + nz.get_noise_2d(x * 4.0 + tv * 50.0, y * 0.12) * 0.07 + nz.get_noise_2d(x * 9.0, y * 9.0) * 0.02
			if fx < 2:
				k *= 0.35   # fessura tra due tavole
			elif (fx == 21 or fx == 22) and (y % 120 >= 14 and y % 120 <= 15):
				k *= 0.3    # chiodo
			img.set_pixel(x, y, Color(k * 1.02, k * 0.94, k * 0.82))
	var r := RandomNumberGenerator.new()
	r.seed = 1932
	var tratto := func(a: Vector2, b: Vector2, spess: float) -> void:
		var n := int(a.distance_to(b) * 1.6) + 1
		for i in n:
			var p := a.lerp(b, float(i) / n) + Vector2(r.randf_range(-0.8, 0.8), r.randf_range(-0.8, 0.8))
			for q in int(spess * 3.0):
				var z := p + Vector2(r.randfn(0.0, spess * 0.5), r.randfn(0.0, spess * 0.5))
				if z.x > 0 and z.y > 0 and z.x < W - 1 and z.y < H - 1 and r.randf() < 0.75:
					img.set_pixelv(Vector2i(z), img.get_pixelv(Vector2i(z)).darkened(0.72))
	# il cilindro coricato: due bocche ellittiche, i bordi, il tappo, le incrostazioni
	for e in [[Vector2(86, 118), 20.0], [Vector2(268, 118), 20.0]]:
		for g in 2:
			for i in 40:
				var a0 := TAU * i / 40.0
				var a1 := TAU * (i + 1) / 40.0
				tratto.call(e[0] + Vector2(cos(a0) * e[1], sin(a0) * 46.0), e[0] + Vector2(cos(a1) * e[1], sin(a1) * 46.0), 1.4)
	for g in 2:
		tratto.call(Vector2(86, 72), Vector2(268, 72), 1.6)
		tratto.call(Vector2(86, 164), Vector2(268, 164), 1.8)
	for i in 26:   # ombreggiatura in basso
		tratto.call(Vector2(96 + i * 6.6, 136 + r.randf() * 8), Vector2(88 + i * 6.6, 162), 0.9)
	for i in 9:    # segni come geroglifici
		var o := Vector2(118 + i * 17, 98)
		for s in 3:
			tratto.call(o + Vector2(r.randf_range(-5, 5), s * 10), o + Vector2(r.randf_range(-5, 5), s * 10 + 8), 1.0)
	for i in 60:
		var o := Vector2(r.randf_range(90, 280), r.randf_range(66, 168))
		tratto.call(o, o + Vector2(r.randf_range(-3, 3), r.randf_range(-3, 3)), 0.8)
	# 1932, a tratti dritti
	var cifre := {"1": [[0.5, 0, 0.5, 1], [0.2, 0.25, 0.5, 0]], "9": [[0, 0, 1, 0], [0, 0, 0, 0.5], [0, 0.5, 1, 0.5], [1, 0, 1, 1]], "3": [[0, 0, 1, 0], [1, 0, 0.45, 0.45], [0.45, 0.45, 1, 0.7], [1, 0.7, 0.8, 1], [0.8, 1, 0, 1]], "2": [[0, 0.1, 0.5, 0], [0.5, 0, 1, 0.2], [1, 0.2, 0, 1], [0, 1, 1, 1]]}
	var ox := 138.0
	for ch in "1932":
		for t in cifre[ch]:
			tratto.call(Vector2(ox + t[0] * 13, 190 + t[1] * 24), Vector2(ox + t[2] * 13, 190 + t[3] * 24), 1.5)
		ox += 22.0
	img.generate_mipmaps()
	_carb = ImageTexture.create_from_image(img)
	return _carb


func _quad(sz: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = sz
	return q


## Foglio a terra o appoggiato, che brilla appena: E per leggerlo.
func _make_note(pos: Vector3, id: String, title: String, text: String, on_read: Callable = Callable()) -> Dictionary:
	var n := _root(pos)
	if m.zone == "bella_farnia":
		# foglio di carta vecchia, mezzo formato: si trova per il tenue chiarore, ma non è più chiaro di tutto
		var carta := StandardMaterial3D.new()
		carta.albedo_color = Color(0.56, 0.48, 0.34)
		carta.roughness = 0.95
		carta.emission_enabled = true
		carta.emission = Color(0.56, 0.47, 0.32)
		carta.emission_energy_multiplier = 0.3
		m._mesh(n, _quad(Vector2(0.16, 0.22)), carta, Vector3(0, 0.88, 0), Vector3.ONE, Vector3(-0.6, 0, 0))
	else:
		m._mesh(n, _quad(Vector2(0.24, 0.32)), Gen.glow(Color(0.95, 0.92, 0.8), 0.6), Vector3(0, 0.9, 0), Vector3.ONE, Vector3(-0.6, 0, 0))
	if not Props.place(n, "cassette"):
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
func _setup_clues(zone: String) -> void:
	clue_zone = zone
	for c in INDIZI[zone]:
		var pos := _spot(float(c[3]), float(c[4]))
		var n := _root(pos)
		var wood := Color(0.42, 0.34, 0.24)
		var note_at := pos + Vector3(1.2, 0, 0.6)
		match String(c[2]):
			"rimessa" when Props.has("rimessa"):
				Props.place(n, "rimessa")
				m.world.clear_grass(Rect2(pos.x - 2.5, pos.z - 2.1, 5.0, 4.1))
				Props.place(n, "seminatrice", Vector3(3.9, 0, 0.9), 0.5)
				for w in [[Vector3(5.0, 2.8, 0.2), Vector3(0, 1.4, -2.05)], [Vector3(0.2, 2.8, 4.0), Vector3(-2.5, 1.4, 0)], [Vector3(0.2, 2.8, 4.0), Vector3(2.5, 1.4, 0)], [Vector3(1.9, 0.9, 0.62), Vector3(-1.2, 0.45, -1.6)], [Vector3(1.9, 1.0, 1.0), Vector3(3.9, 0.5, 0.9)]]:
					_box(n, w[0], wood, w[1], Vector3.ZERO, true, false)
				var tav := StandardMaterial3D.new()
				tav.albedo_texture = _carboncino()
				tav.roughness = 0.95
				tav.emission_enabled = true   # il carboncino sulle tavole si legge anche nell'ombra della rimessa
				tav.emission_texture = _carboncino()
				tav.emission_energy_multiplier = 0.1
				m._mesh(n, _quad(Vector2(1.5, 1.05)), tav, Vector3(-1.2, 1.72, -1.92))
				note_at = pos + Vector3(0.8, 0, -0.6)
			"radio" when Props.has("radio_valvole"):
				Props.place(n, "radio_valvole")
				_box(n, Vector3(1.1, 0.78, 0.68), wood, Vector3(0, 0.39, 0), Vector3.ZERO, true, false)
				_lamp(n, Color(1.0, 0.7, 0.3), Vector3(0, 1.05, 0.5))
			"rimessa":   # ripiego: rimessa aperta sul davanti, attrezzi, il disegno sul muro di fondo
				_box(n, Vector3(5.0, 3.0, 0.2), wood, Vector3(0, 1.5, -2.0))
				_box(n, Vector3(0.2, 3.0, 4.0), wood, Vector3(-2.5, 1.5, 0))
				_box(n, Vector3(0.2, 3.0, 4.0), wood, Vector3(2.5, 1.5, 0))
				_box(n, Vector3(5.6, 0.15, 4.6), Color(0.4, 0.2, 0.15), Vector3(0, 3.1, 0), Vector3(0.1, 0, 0), false)
				m._mesh(n, _quad(Vector2(1.4, 1.0)), Gen.glow(Color(0.85, 0.8, 0.65), 0.35), Vector3(0, 1.7, -1.88))
				_cyl(n, 0.09, 0.9, Color(0.1, 0.1, 0.1), Vector3(0, 1.7, -1.86), Vector3(0, 0, PI / 2))   # il cilindro, a carboncino
				_box(n, Vector3(1.6, 0.9, 0.9), Color(0.5, 0.15, 0.1), Vector3(-1.4, 0.45, -1.2))      # vecchia seminatrice
				note_at = pos + Vector3(0.8, 0, -0.6)
			"radio":   # tavolo all'aperto davanti al casale, la radio che brilla
				_box(n, Vector3(1.4, 0.8, 0.8), wood, Vector3(0, 0.4, 0))
				_box(n, Vector3(0.5, 0.32, 0.25), Color(0.35, 0.22, 0.12), Vector3(0, 0.96, 0), Vector3.ZERO, false)
				m._mesh(n, _quad(Vector2(0.3, 0.12)), Gen.glow(Color(1.0, 0.75, 0.3), 1.5), Vector3(0, 1.0, 0.13))
				_lamp(n, Color(1.0, 0.7, 0.3), Vector3(0, 1.3, 0.4))
			"cassetta":   # cancello di villa chiuso: due pilastri, la cassetta con la lettera che brilla
				for sx in [-1, 1]:
					_box(n, Vector3(0.5, 2.0, 0.5), Color(0.85, 0.82, 0.75), Vector3(sx * 1.6, 1.0, 0))
				_box(n, Vector3(2.7, 1.6, 0.06), Color(0.12, 0.12, 0.12), Vector3(0, 0.9, 0))   # cancello
				_box(n, Vector3(0.4, 0.3, 0.25), Color(0.6, 0.15, 0.1), Vector3(1.6, 1.4, 0.38), Vector3.ZERO, false)
				m._mesh(n, _quad(Vector2(0.2, 0.08)), Gen.glow(Color(1.0, 0.95, 0.8), 1.2), Vector3(1.6, 1.5, 0.51))
			"specchio":   # specchio alto su un cavalletto, in mezzo all'erba
				_box(n, Vector3(1.0, 1.9, 0.08), Color(0.35, 0.25, 0.12), Vector3(0, 1.15, 0))
				var mir := StandardMaterial3D.new()
				mir.albedo_color = Color(0.75, 0.8, 0.85)
				mir.metallic = 1.0
				mir.roughness = 0.05
				m._mesh(n, _quad(Vector2(0.85, 1.75)), mir, Vector3(0, 1.15, 0.045))
				_box(n, Vector3(0.08, 1.4, 0.08), Color(0.35, 0.25, 0.12), Vector3(0, 0.6, -0.4), Vector3(0.5, 0, 0), false)
			"leggio":   # leggio con lo spartito e una campanella ai piedi
				_cyl(n, 0.04, 1.2, Color(0.15, 0.15, 0.15), Vector3(0, 0.6, 0))
				_box(n, Vector3(0.6, 0.45, 0.04), Color(0.15, 0.15, 0.15), Vector3(0, 1.25, 0.05), Vector3(-0.5, 0, 0), false)
				m._mesh(n, _quad(Vector2(0.5, 0.38)), Gen.glow(Color(0.95, 0.92, 0.82), 0.5), Vector3(0, 1.27, 0.09), Vector3.ONE, Vector3(-0.5, 0, 0))
				var bell := CylinderMesh.new()
				bell.top_radius = 0.08
				bell.bottom_radius = 0.2
				bell.height = 0.3
				m._mesh(n, bell, Gen.mat(Color(0.55, 0.42, 0.2), 0.3, 0.9), Vector3(0.6, 0.15, 0.2))
			"basamento":   # basamento di travertino vuoto, il nome mangiato
				_box(n, Vector3(1.6, 1.4, 1.6), Color(0.86, 0.82, 0.72), Vector3(0, 0.7, 0))
				_box(n, Vector3(1.9, 0.2, 1.9), Color(0.8, 0.76, 0.66), Vector3(0, 1.5, 0))
				_box(n, Vector3(1.0, 0.25, 0.04), Color(0.3, 0.27, 0.22), Vector3(0, 0.9, 0.81), Vector3.ZERO, false)
		_make_note(note_at, "indizio_" + String(c[0]), String(c[6]), String(c[7]))
		clue_spots.append({"id": String(c[0]), "name": String(c[1]), "pos": pos, "cap": String(c[5])})


func _lamp(n: Node3D, col: Color, at: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 0.8
	l.omni_range = 4.0
	l.position = at
	n.add_child(l)


func _find_clue(c: Dictionary) -> void:
	clues.append(c["id"])
	m.sfx.play("saved", -4.0, 0.8)
	if c["id"] == "radio":
		radio_lv = 0.9   # main.gd aggiorna la radio a ogni passo: il livello passa da qui
		get_tree().create_timer(2.5).timeout.connect(func(): radio_lv = 0.0)
	m.ui.caption(c["cap"])
	get_tree().create_timer(7.0).timeout.connect(func(): if m.ui.cap_l.text == c["cap"]: m.ui.caption(""))
	var got := 0
	for t in clue_spots:
		if t["id"] in clues:
			got += 1
	m.ui.toast("Indizio del %s sigillo (%d/%d): %s · E per leggere" % [GUARDIANI[clue_zone][0], got, clue_spots.size(), c["name"]])


## Obiettivo prima di «Strada per…» (o di «Raggiungi la Torre»): prima gli indizi, poi il guardiano. [] = nessuno.
func clue_objective() -> Array:
	if clue_spots.is_empty() or m.zone != clue_zone or clue_zone in freed:
		return []
	var g: Array = GUARDIANI[clue_zone]
	var pp: Vector3 = m.player.global_position
	var best := {}
	var got := 0
	for c in clue_spots:
		if c["id"] in clues:
			got += 1
		elif best.is_empty() or pp.distance_to(c["pos"]) < pp.distance_to(best["pos"]):
			best = c
	if not best.is_empty():
		return ["Indizi del %s sigillo (%d/%d): %s" % [g[0], got, clue_spots.size(), best["name"]], best["pos"]]
	if String(g[2]) == "":
		return []
	for z in m.zombies:
		if z["kind"] == g[1] and not z["dead"]:
			return [String(g[2]), (z["body"] as Node3D).global_position]
	return []


## Il guardiano cade: il sigillo brucia e gli antenati salgono come ombre e svaniscono.
func _free_ancestors(at: Vector3) -> void:
	freed.append(clue_zone)
	var g: Array = GUARDIANI[clue_zone]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.9, 1.0, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.4, 0.7, 0.9)
	mat.emission_energy_multiplier = 0.8
	for k in 5:
		var gh := _root(at + Vector3(cos(k * 1.26) * 3.5, -1.6, sin(k * 1.26) * 3.5))
		var rig: Dictionary = Creatures.build_zombie(String(g[4]), 700 + k + clue_zone.length() * 11)
		gh.add_child(rig["root"])
		for mi in (rig["root"] as Node3D).find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = mat
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tw := create_tween()
		tw.tween_property(gh, "global_position:y", 5.0, 7.0).set_delay(k * 0.3)
	var fade := create_tween()
	fade.tween_property(mat, "albedo_color:a", 0.0, 3.0).set_delay(5.0)
	m.ui.caption(String(g[3]))
	var cap := String(g[3])
	get_tree().create_timer(8.0).timeout.connect(func(): if m.ui.cap_l.text == cap: m.ui.caption(""))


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
	m.save_game(false)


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
	if m.zone == clue_zone and not clue_spots.is_empty():
		for c in clue_spots:
			if not (c["id"] in clues) and pp.distance_to(c["pos"]) < 7.0:
				_find_clue(c)
		if not (clue_zone in freed):
			for z in m.zombies:
				if z["kind"] == GUARDIANI[clue_zone][1] and z["dead"]:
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
	dawn = bool(d.get("dawn", false)) or lit.size() >= FUOCHI.size()   # tre fuochi accesi: è alba anche nei salvataggi rotti
	clues = d.get("clues", []).duplicate()
	var fr = d.get("freed", [])
	freed = (["bella_farnia"] if fr else []) if fr is bool else (fr as Array).duplicate()
