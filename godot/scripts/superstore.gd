extends Node
## Interludi al Conad Superstore (storia.md INT-01, INT-02, SYS-CHAL-01): i Ricordi propongono sfide a tempo.
## Di giorno la Sora Ida (la tiella) e Rocco (le birre); di notte il Prestigiatore (il carrello), che insegna la magia.
## Le sfide si accettano parlando (E), l'oggetto si prende con E, si riporta al Ricordo prima che scada il tempo.

const Creatures = preload("res://scripts/creatures.gd")
const Gen = preload("res://scripts/gen.gd")

## id: [Ricordo, dove sta, oggetto, dove sta l'oggetto, secondi, premio, testo della proposta]
const SFIDE := {
	"tiella": ["Sora Ida", "inside", "la tiella", "deli", 180.0, "salute",
		"«Aniele, bello mio. Al banco gastronomia c'è l'ultima tiella di Gaeta. Me la porti prima che si freddi? Tre minuti, eh. La tiella fredda non la voglio.»"],
	"birre": ["Rocco", "tills", "le Peroni", "fridge", 150.0, "rapida",
		"«Ahó, Papyrus. Nel magazzino, in fondo, c'è il frigo delle bevande. Due minuti e mezzo e mi porti le Peroni gelate. Occhio ai carrelli.»"],
	"carrello": ["il Prestigiatore", "fish", "il carrello", "parking", 120.0, "magia",
		"«Prima della lezione, un favore. Fuori, nel parcheggio, c'è un carrello intero. Portamelo prima che si spengano i lampioni. Due minuti. Poi ti insegno a far sparire le cose.»"],
}

var m: Node
var npcs := []        # {id, body, rig, node}
var items := {}       # sfida -> {node, body}
var active := ""
var t_left := 0.0
var carrying := false
var results := {}     # sfida -> "oro" | "ok" | "tardi"
var hp_bonus := 0.0
var quick := false
var ghost_mat: StandardMaterial3D


func _ready() -> void:
	m = get_parent()
	ghost_mat = StandardMaterial3D.new()
	ghost_mat.albedo_color = Color(0.7, 0.85, 1.0, 0.55)
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.emission_enabled = true
	ghost_mat.emission = Color(0.35, 0.55, 0.8)
	ghost_mat.emission_energy_multiplier = 0.6


func clear() -> void:
	for n in npcs:
		if is_instance_valid(n["node"]):
			n["node"].queue_free()
	for k in items:
		if is_instance_valid(items[k]["node"]):
			items[k]["node"].queue_free()
	npcs = []
	items = {}
	active = ""
	carrying = false
	m.ui.timer_l.text = ""


func setup(zone: String) -> void:
	clear()
	var mk: Dictionary = m.world.market
	if mk.is_empty():
		return
	var ids := ["tiella", "birre"] if zone == "conad" else ["carrello"]
	for id in ids:
		var sf: Array = SFIDE[id]
		var at: Vector3 = mk[sf[1]]
		_make_npc(id, at)
		var spot: Vector3 = _parking() if sf[3] == "parking" else mk[sf[3]]
		_make_item(id, spot)


func _parking() -> Vector3:
	# un punto di strada nel parcheggio, a 30-60 m dall'ingresso
	var e: Vector3 = m.world.market["entrance"]
	for s in m.world.spawns:
		var d: float = (s as Vector3).distance_to(e)
		if d > 30.0 and d < 60.0:
			return s
	return e + Vector3(35, 0, 0)


func _make_npc(id: String, pos: Vector3) -> void:
	var node := Node3D.new()
	m.add_child(node)
	node.global_position = pos
	var rig: Dictionary = Creatures.build_zombie("contadino" if id != "tiella" else "annegato", hash(id))
	node.add_child(rig["root"])
	for n in (rig["root"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = ghost_mat
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ricordo_details(id, rig)
	var body := StaticBody3D.new()
	body.collision_layer = m.L_INTERACT
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	body.add_child(cs)
	node.add_child(body)
	var it := {"id": "ricordo_" + id, "kind": "npc", "sfida": id, "name": SFIDE[id][0], "body": body}
	body.set_meta("inter", it)
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.8, 1.0)
	l.light_energy = 0.8
	l.omni_range = 4.0
	l.position.y = 1.6
	node.add_child(l)
	npcs.append({"id": id, "node": node, "rig": rig})


## Ogni Ricordo si riconosce: Sora Ida col fazzoletto, il grembiule e la tiella; Rocco col cappellino e la Peroni;
## il Prestigiatore col cilindro, il mantello e le carte che gli girano intorno. Tutto nello stesso vetro azzurro.
func _ricordo_details(id: String, rig: Dictionary) -> void:
	var head: Node3D = rig["head"]
	var chest: Node3D = rig["chest"]
	var hand: Node3D = rig["forearms"][1]
	var sp := SphereMesh.new()
	var cy := CylinderMesh.new()
	var bx := BoxMesh.new()
	match id:
		"tiella":
			m._mesh(head, sp, ghost_mat, Vector3(0, 0.06, 0.01), Vector3(0.13, 0.1, 0.13))                 # fazzoletto
			m._mesh(chest, bx, ghost_mat, Vector3(0, -0.15, -0.16), Vector3(0.32, 0.5, 0.02))              # grembiule
			cy.top_radius = 0.16
			cy.bottom_radius = 0.15
			cy.height = 0.05
			m._mesh(hand, cy, ghost_mat, Vector3(0, -0.32, -0.08))                                         # la tiella
		"birre":
			cy.top_radius = 0.11
			cy.bottom_radius = 0.11
			cy.height = 0.07
			m._mesh(head, cy, ghost_mat, Vector3(0, 0.12, 0))                                              # cappellino
			m._mesh(head, bx, ghost_mat, Vector3(0, 0.09, -0.12), Vector3(0.18, 0.015, 0.12))              # visiera
			var bt := CylinderMesh.new()
			bt.top_radius = 0.012
			bt.bottom_radius = 0.032
			bt.height = 0.24
			m._mesh(hand, bt, ghost_mat, Vector3(0, -0.34, -0.04))                                         # la Peroni
		"carrello":
			cy.top_radius = 0.1
			cy.bottom_radius = 0.1
			cy.height = 0.22
			m._mesh(head, cy, ghost_mat, Vector3(0, 0.2, 0))                                               # cilindro
			var brim := CylinderMesh.new()
			brim.top_radius = 0.17
			brim.bottom_radius = 0.17
			brim.height = 0.015
			m._mesh(head, brim, ghost_mat, Vector3(0, 0.1, 0))
			m._mesh(chest, bx, ghost_mat, Vector3(0, -0.45, 0.14), Vector3(0.5, 1.2, 0.03), Vector3(0.12, 0, 0))   # mantello
			var cards := Node3D.new()
			chest.add_child(cards)
			var q := QuadMesh.new()
			q.size = Vector2(0.07, 0.1)
			for k in 7:
				var a := TAU * k / 7.0
				var c: MeshInstance3D = m._mesh(cards, q, ghost_mat, Vector3(cos(a) * 0.45, 0.1 + sin(a * 2.0) * 0.06, sin(a) * 0.45), Vector3.ONE, Vector3(0, -a, 0))
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var tw := cards.create_tween().set_loops()
			tw.tween_property(cards, "rotation:y", TAU, 6.0).from(0.0)


func _make_item(id: String, pos: Vector3) -> void:
	var node := Node3D.new()
	m.add_child(node)
	node.global_position = pos + Vector3(0, 1.15 if id != "carrello" else 0.0, 0)
	match id:
		"tiella":
			var pan := CylinderMesh.new()
			pan.top_radius = 0.22
			pan.bottom_radius = 0.2
			pan.height = 0.06
			m._mesh(node, pan, Gen.mat(Color(0.4, 0.4, 0.42), 0.3, 0.8), Vector3.ZERO)
			var top := CylinderMesh.new()
			top.top_radius = 0.2
			top.bottom_radius = 0.2
			top.height = 0.04
			m._mesh(node, top, Gen.mat(Color(0.78, 0.55, 0.25), 0.7), Vector3(0, 0.04, 0))
		"birre":
			var crate := BoxMesh.new()
			crate.size = Vector3(0.4, 0.2, 0.3)
			m._mesh(node, crate, Gen.mat(Color(0.15, 0.3, 0.6), 0.6), Vector3.ZERO)
			for k in 6:
				var b := CylinderMesh.new()
				b.top_radius = 0.012
				b.bottom_radius = 0.03
				b.height = 0.25
				m._mesh(node, b, Gen.mat(Color(0.35, 0.2, 0.05), 0.1), Vector3((k % 3 - 1) * 0.11, 0.2, (k / 3 - 0.5) * 0.12))
		"carrello":
			var basket := BoxMesh.new()
			basket.size = Vector3(0.6, 0.45, 0.9)
			m._mesh(node, basket, Gen.mat(Color(0.6, 0.62, 0.65), 0.3, 0.8), Vector3(0, 0.75, 0))
			for k in 4:
				var wheel := CylinderMesh.new()
				wheel.top_radius = 0.06
				wheel.bottom_radius = 0.06
				wheel.height = 0.04
				m._mesh(node, wheel, Gen.mat(Color(0.08, 0.08, 0.08), 0.6), Vector3((k % 2 - 0.5) * 0.5, 0.06, (k / 2 - 0.5) * 0.7), Vector3.ONE, Vector3(0, 0, PI / 2))
	var body := StaticBody3D.new()
	body.collision_layer = m.L_INTERACT
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.8, 0.8, 0.9)
	cs.shape = bx
	cs.position.y = 0.4
	body.add_child(cs)
	node.add_child(body)
	var it := {"id": "oggetto_" + id, "kind": "pick", "sfida": id, "name": SFIDE[id][2], "body": body}
	body.set_meta("inter", it)
	node.visible = false   # compare quando accetti la sfida
	body.collision_layer = 0
	items[id] = {"node": node, "body": body}


func prompt(it: Dictionary) -> String:
	var id: String = it["sfida"]
	if it["kind"] == "npc":
		if results.has(id):
			return "E — Parla con %s" % it["name"]
		if active == id and carrying:
			return "E — Consegna %s" % SFIDE[id][2]
		return "E — Parla con %s" % it["name"]
	return "E — Prendi %s" % it["name"] if active == id and not carrying else ""


func interact(it: Dictionary) -> void:
	var id: String = it["sfida"]
	var sf: Array = SFIDE[id]
	if it["kind"] == "pick":
		if active == id and not carrying:
			carrying = true
			items[id]["node"].visible = false
			items[id]["body"].collision_layer = 0
			m.sfx.play("pick")
			m.ui.toast("Hai %s: torna da %s" % [sf[2], sf[0]])
		return
	if active == id and carrying:
		_finish(id)
		return
	if results.has(id):
		m.ui.toast("%s: «%s»" % [sf[0], "Bravo, ancora calda." if results[id] != "tardi" else "Era fredda. Ma grazie lo stesso."])
		return
	if active != "":
		m.ui.toast("Prima finisci la commissione per %s" % SFIDE[active][0])
		return
	m.resume_to = m.phase
	m.phase = "read"
	m._capture(false)
	m.ui.show_menu({"eyebrow": "Conad Superstore · un Ricordo", "title": String(sf[0]).capitalize(), "text": String(sf[6]) + "\n\nTempo: %d s." % int(sf[4]),
		"buttons": [["Accetta", true, func(): _start(id)], ["Non ora", false, m._close_note]]})


func _start(id: String) -> void:
	m._close_note()
	active = id
	t_left = SFIDE[id][4]
	carrying = false
	items[id]["node"].visible = true
	items[id]["body"].collision_layer = m.L_INTERACT
	m.sfx.play("saved")


func _finish(id: String) -> void:
	var sf: Array = SFIDE[id]
	var on_time := t_left > 0.0
	results[id] = ("oro" if t_left > sf[4] * 0.3 else "ok") if on_time else "tardi"
	active = ""
	carrying = false
	m.ui.timer_l.text = ""
	if not on_time:
		m.ui.toast("%s: «È fredda.» Niente premio, ma la consegna vale." % sf[0])
		if sf[5] == "magia":
			_reward(id, false)
		return
	m.sfx.play("pick")
	_reward(id, results[id] == "oro")


func _reward(id: String, gold: bool) -> void:
	match SFIDE[id][5]:
		"salute":
			hp_bonus += 10.0
			m.hp = minf(m.hp_max(), m.hp + 10.0)
			m.ui.toast("Sora Ida: «Mangia, che sei sciupato.» Salute massima +10" + (" · ORO" if gold else ""))
		"rapida":
			quick = true
			m.ui.toast("Rocco: «Campione.» La chela spara più in fretta" + (" · ORO" if gold else ""))
		"magia":
			m._unlock_magic()
			if gold:
				m.has_ace = true
			m.ui.area("Il Prestigiatore", "«Le carte non mentono. Le persone sì.»" + (" · Asso di Picche" if gold else ""))
			m.ui.toast("Il Prestigiatore: «Per Sabaudia si passa dal bosco del Circeo. Di notte. Porta il fuoco con te.»")


## Ogni passo: tempo che scende, obiettivo verso l'oggetto o il Ricordo. true = obiettivo gestito qui.
func update(dt: float) -> bool:
	for n in npcs:   # i Ricordi guardano Aniele
		var d: Vector3 = m.player.global_position - (n["node"] as Node3D).global_position
		(n["node"] as Node3D).rotation.y = atan2(-d.x, -d.z) + PI
	if active == "":
		return false
	t_left -= dt
	var sf: Array = SFIDE[active]
	m.ui.timer_l.text = "%d:%02d" % [int(maxf(0.0, t_left)) / 60, int(maxf(0.0, t_left)) % 60]
	m.ui.timer_l.modulate = Color(1, 0.3, 0.25) if t_left < 20.0 else Color(1, 1, 1)
	if carrying:
		var npc_pos: Vector3 = Vector3.ZERO
		for n in npcs:
			if n["id"] == active:
				npc_pos = (n["node"] as Node3D).global_position
		m._objective("Porta %s a %s" % [sf[2], sf[0]], npc_pos)
	else:
		m._objective("Prendi %s" % sf[2], (items[active]["node"] as Node3D).global_position)
	return true


func to_save() -> Dictionary:
	return {"results": results, "hp_bonus": hp_bonus, "quick": quick}


func from_save(d: Dictionary) -> void:
	results = d.get("results", {}).duplicate(true)
	hp_bonus = float(d.get("hp_bonus", 0.0))
	quick = bool(d.get("quick", false))
