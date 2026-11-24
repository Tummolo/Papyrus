extends CanvasLayer
## Interfaccia: HUD essenziale da survival horror, menu, didascalie, cartelli delle zone, post-produzione.

const Shaders = preload("res://scripts/shaders.gd")
const Gen = preload("res://scripts/gen.gd")

const C_INK := Color(0.9, 0.9, 0.86)
const C_DIM := Color(0.6, 0.63, 0.6)
const C_CLAW := Color(0.86, 0.33, 0.2)
const C_OK := Color(0.45, 0.82, 0.4)
const C_WARN := Color(0.9, 0.72, 0.25)
const C_DANGER := Color(0.88, 0.2, 0.15)

var f_title: SystemFont
var f_mono: SystemFont
var root: Control
var post: ShaderMaterial
var hud: Control
var status_l: Label
var status_sub: Label
const KEYS := [["W A S D", "Muoviti"], ["Mouse", "Guarda intorno"], ["Shift", "Corri"], ["Spazio", "Salta"],
	["Clic sinistro", "Spara con la chela (o fai il trucco, con le carte in mano)"], ["Rotella / 1 2 3 4", "Forma della chela: bolle, doppietta, lanciafiamme, cecchino"],
	["R", "Supercarica: bomba di cavitazione (quando la barra azzurra è piena)"], ["Clic destro", "Pugno con la mano sinistra (col cecchino: tieni premuto per il mirino)"],
	["V", "Bottiglia di birra rotta (corpo a corpo)"], ["Z", "Prendi / metti via le carte (rotella = cambia trucco)"],
	["C", "Crea una molotov (bottiglia + benzina)"], ["G", "Lancia la molotov"], ["E", "Apri porte, cerca nei mobili, leggi"],
	["F", "Guarda la chela da vicino"], ["T", "Torcia"], ["U", "Urlo del diavolo: ferisce e scaraventa via i nemici vicini, indebolisce i boss"], ["Esc", "Pausa: mappa, comandi, salvataggio"]]
var ammo_l: Label
var timer_l: Label
var scope_box: Control = null
var super_bar: ProgressBar
var super_l: Label
var ammo_title: Label
var molo_l: Label
var obj_l: Label
var radio_l: Label
var fps_l: Label
var toast_l: Label
var cap_l: Label
var area_box: VBoxContainer
var area_title: Label
var area_sub: Label
var title_box: VBoxContainer
var bars: Array = []
var menu: Control
var m_eyebrow: Label
var m_title: Label
var m_text: Label
var m_keys: GridContainer
var m_info: Label
var m_btns: HFlowContainer
var m_note: Label
var cross: Label
var prompt_l: Label
var boss_box: VBoxContainer
var boss_name: Label
var boss_bar: ProgressBar
var hp_bar: ProgressBar
var magic_bar: ProgressBar
var magic_l: Label
var hp_fill: StyleBoxFlat
var map_ctrl: Control
var toast_t := 0.0
var area_t := 0.0


func _font(names: Array, weight: int = 400) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(names)
	f.font_weight = weight
	return f


func _label(parent: Node, text: String, size: int, col: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_font_override("font", font if font else f_mono)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func build(post_layer: CanvasLayer) -> void:
	layer = 3
	f_title = _font(["Impact", "Haettenschweiler", "Arial Black", "Helvetica Neue"], 800)
	f_mono = _font(["Menlo", "Monaco", "Courier New"], 400)
	# post-produzione su un livello sotto l'interfaccia
	var pr := ColorRect.new()
	pr.set_anchors_preset(Control.PRESET_FULL_RECT)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = Gen.shader_mat(Shaders.POST)
	pr.material = post
	post_layer.add_child(pr)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color(0, 0, 0)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.anchor_right = 1.0
		if top:
			b.anchor_bottom = 0.11
		else:
			b.anchor_top = 0.89
			b.anchor_bottom = 1.0
		b.visible = false
		root.add_child(b)
		bars.append(b)
	_build_hud()
	_build_center()
	_build_menu()


func _build_hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	var bl := VBoxContainer.new()
	bl.anchor_top = 1.0
	bl.anchor_bottom = 1.0
	bl.offset_left = 24
	bl.offset_top = -78
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(bl)
	# solo la barra: niente scritte (STATO, Bene/Attenzione/Pericolo, 100/100)
	status_l = _label(bl, "Bene", 30, C_OK, f_title)
	status_l.visible = false
	# barra della vita del giocatore: si accorcia e cambia colore con lo stato
	hp_bar = ProgressBar.new()
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(240, 12)
	hp_bar.value = 100
	var hbg := StyleBoxFlat.new()
	hbg.bg_color = Color(0.05, 0.05, 0.04, 0.75)
	hbg.border_color = Color(1, 1, 1, 0.18)
	hbg.set_border_width_all(1)
	hp_fill = StyleBoxFlat.new()
	hp_fill.bg_color = C_OK
	hp_bar.add_theme_stylebox_override("background", hbg)
	hp_bar.add_theme_stylebox_override("fill", hp_fill)
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl.add_child(hp_bar)
	status_sub = _label(bl, "", 12, C_DIM)
	status_sub.visible = false
	# magia delle carte: nome del trucco e concentrazione (compaiono quando la magia è sbloccata)
	magic_l = _label(bl, "", 12, Color(0.6, 0.8, 1.0))
	magic_bar = ProgressBar.new()
	magic_bar.show_percentage = false
	magic_bar.custom_minimum_size = Vector2(240, 6)
	var mfill := StyleBoxFlat.new()
	mfill.bg_color = Color(0.45, 0.7, 1.0)
	var mbg := StyleBoxFlat.new()
	mbg.bg_color = Color(0.05, 0.05, 0.06, 0.7)
	magic_bar.add_theme_stylebox_override("fill", mfill)
	magic_bar.add_theme_stylebox_override("background", mbg)
	magic_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl.add_child(magic_bar)
	magic_l.visible = false
	magic_bar.visible = false
	var br := VBoxContainer.new()
	br.anchor_left = 1.0
	br.anchor_right = 1.0
	br.anchor_top = 1.0
	br.anchor_bottom = 1.0
	br.offset_left = -240
	br.offset_right = -24
	br.offset_top = -160
	br.alignment = BoxContainer.ALIGNMENT_END
	br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(br)
	ammo_title = _label(br, "BOLLE DI CAVITAZIONE", 13, C_DIM)
	ammo_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ammo_l = _label(br, "15", 40, C_INK, f_title)
	ammo_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# supercarica della chela: si riempie con i nemici abbattuti e le conchiglie, R la scatena
	super_l = _label(br, "SUPERCARICA", 12, Color(0.5, 0.95, 1.0))
	super_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	super_bar = ProgressBar.new()
	super_bar.show_percentage = false
	super_bar.custom_minimum_size = Vector2(200, 7)
	var sf := StyleBoxFlat.new()
	sf.bg_color = Color(0.4, 0.95, 1.0)
	var sbg := StyleBoxFlat.new()
	sbg.bg_color = Color(0.05, 0.06, 0.07, 0.7)
	super_bar.add_theme_stylebox_override("fill", sf)
	super_bar.add_theme_stylebox_override("background", sbg)
	super_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	br.add_child(super_bar)
	molo_l = _label(br, "", 13, Color(1.0, 0.62, 0.3))
	molo_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	timer_l = _label(hud, "", 44, C_INK, f_title)   # cronometro delle sfide al Conad
	timer_l.anchor_left = 0.5
	timer_l.anchor_right = 0.5
	timer_l.offset_left = -120
	timer_l.offset_right = 120
	timer_l.offset_top = 70
	timer_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	obj_l = _label(hud, "", 17, C_INK)
	obj_l.anchor_left = 0.5
	obj_l.anchor_right = 0.5
	obj_l.offset_left = -400
	obj_l.offset_right = 400
	obj_l.offset_top = 18
	obj_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	radio_l = _label(hud, "RADIO ▮▮▮", 14, C_DANGER)
	radio_l.offset_left = 24
	radio_l.offset_top = 18
	radio_l.visible = false
	fps_l = _label(hud, "", 12, C_DIM)
	fps_l.anchor_left = 1.0
	fps_l.anchor_right = 1.0
	fps_l.offset_left = -120
	fps_l.offset_right = -18
	fps_l.offset_top = 14
	fps_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	toast_l = _label(hud, "", 18, Color(0.75, 0.95, 0.65))
	toast_l.anchor_left = 0.5
	toast_l.anchor_right = 0.5
	toast_l.offset_left = -400
	toast_l.offset_right = 400
	toast_l.offset_top = 50
	toast_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_l = _label(hud, "", 17, Color(0.95, 0.92, 0.8))
	prompt_l.anchor_left = 0.5
	prompt_l.anchor_right = 0.5
	prompt_l.anchor_top = 0.58
	prompt_l.offset_left = -300
	prompt_l.offset_right = 300
	prompt_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box = VBoxContainer.new()
	boss_box.anchor_left = 0.25
	boss_box.anchor_right = 0.75
	boss_box.offset_top = 52
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_box.visible = false
	hud.add_child(boss_box)
	boss_name = _label(boss_box, "", 22, C_CLAW, f_title)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar = ProgressBar.new()
	boss_bar.show_percentage = false
	boss_bar.custom_minimum_size = Vector2(0, 10)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.02, 0.02, 0.8)
	var fg := StyleBoxFlat.new()
	fg.bg_color = C_DANGER
	boss_bar.add_theme_stylebox_override("background", bg)
	boss_bar.add_theme_stylebox_override("fill", fg)
	boss_box.add_child(boss_bar)
	cross = _label(hud, "+", 22, Color(0.85, 0.95, 0.8, 0.75))
	cross.anchor_left = 0.5
	cross.anchor_right = 0.5
	cross.anchor_top = 0.5
	cross.anchor_bottom = 0.5
	cross.offset_left = -20
	cross.offset_right = 20
	cross.offset_top = -16
	cross.offset_bottom = 16
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _build_center() -> void:
	cap_l = _label(root, "", 21, Color(1, 1, 1))
	cap_l.anchor_left = 0.1
	cap_l.anchor_right = 0.9
	cap_l.anchor_top = 0.78
	cap_l.anchor_bottom = 0.86
	cap_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	area_box = _centered_box()
	area_title = _label(area_box, "", 64, Color(0.92, 0.9, 0.84), f_title)
	area_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	area_sub = _label(area_box, "", 16, C_DIM)
	area_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	area_box.modulate.a = 0.0
	title_box = _centered_box()
	var t := _label(title_box, "PAPYRUS", 150, C_CLAW, f_title)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s := _label(title_box, "La maledizione di Uekenbahr", 20, Color(0.7, 0.9, 0.6))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.modulate.a = 0.0


func _centered_box() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	return v


func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(menu)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.025, 0.022, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(cc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	cc.add_child(row)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.04, 0.038, 0.94)
	sb.border_color = C_CLAW
	sb.border_width_top = 4
	sb.content_margin_left = 32
	sb.content_margin_right = 32
	sb.content_margin_top = 28
	sb.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(620, 0)
	row.add_child(panel)
	map_ctrl = Control.new()
	map_ctrl.custom_minimum_size = Vector2(520, 520)
	map_ctrl.visible = false
	map_ctrl.clip_contents = true   # gli edifici fuori mappa non escono dal riquadro
	map_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(map_ctrl)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	m_eyebrow = _label(v, "", 13, C_DIM)
	m_title = _label(v, "", 84, C_CLAW, f_title)
	m_text = _label(v, "", 15, C_INK)
	m_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m_text.custom_minimum_size = Vector2(556, 0)
	m_keys = GridContainer.new()
	m_keys.columns = 2
	m_keys.add_theme_constant_override("h_separation", 22)
	m_keys.add_theme_constant_override("v_separation", 4)
	v.add_child(m_keys)
	for pair in KEYS:
		_label(m_keys, pair[0], 14, Color(0.7, 0.95, 0.55))
		_label(m_keys, pair[1], 14, C_DIM)
	m_info = _label(v, "", 13, Color(0.7, 0.95, 0.55))
	m_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m_btns = HFlowContainer.new()
	m_btns.add_theme_constant_override("h_separation", 12)
	m_btns.add_theme_constant_override("v_separation", 10)
	v.add_child(m_btns)
	m_note = _label(v, "", 12, C_DIM)
	m_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _button(text: String, primary: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.add_theme_font_override("font", f_mono)
	b.add_theme_font_size_override("font_size", 14)
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.content_margin_left = 20
		sb.content_margin_right = 20
		sb.content_margin_top = 12
		sb.content_margin_bottom = 12
		if primary:
			sb.bg_color = C_CLAW.lightened(0.12) if state == "hover" else C_CLAW
		else:
			sb.bg_color = Color(1, 1, 1, 0.06) if state == "hover" else Color(0, 0, 0, 0)
			sb.border_color = Color(0.35, 0.4, 0.36)
			sb.set_border_width_all(1)
		if state == "focus":
			sb.draw_center = primary
			sb.border_color = Color(0.7, 0.95, 0.55)
			sb.set_border_width_all(2)
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", Color(0.1, 0.03, 0.01) if primary else C_INK)
	b.add_theme_color_override("font_hover_color", Color(0.1, 0.03, 0.01) if primary else C_INK)
	b.pressed.connect(cb)
	m_btns.add_child(b)
	return b


## cfg: eyebrow, title, text, keys, info, note, buttons [[testo, primario, callable]]
func show_menu(cfg: Dictionary) -> void:
	m_eyebrow.text = String(cfg.get("eyebrow", "")).to_upper()
	m_title.text = String(cfg.get("title", "")).to_upper()
	m_title.add_theme_font_size_override("font_size", 84 if m_title.text.length() <= 12 else 48)
	m_text.text = cfg.get("text", "")
	m_keys.visible = cfg.get("keys", false)
	m_info.text = cfg.get("info", "")
	m_info.visible = m_info.text != ""
	m_note.text = cfg.get("note", "")
	m_note.visible = m_note.text != ""
	for c in m_btns.get_children():
		c.queue_free()
	var first: Button = null
	for b in cfg.get("buttons", []):
		var btn := _button(b[0], b[1], b[2])
		if first == null:
			first = btn
	map_ctrl.visible = cfg.get("map", false)
	map_ctrl.queue_redraw()
	menu.visible = true
	hud.visible = false
	if first:
		first.call_deferred("grab_focus")


func hide_menu() -> void:
	menu.visible = false
	hud.visible = true


func toast(t: String) -> void:
	toast_l.text = t
	toast_t = 2.2


func caption(t: String) -> void:
	cap_l.text = t


func area(title: String, sub: String) -> void:
	area_title.text = title.to_upper()
	area_sub.text = sub
	area_t = 4.0


func show_title(on: bool) -> void:
	title_box.modulate.a = 1.0 if on else 0.0


var hit_t := 0.0
var hit_kill := false


## Segno di colpo sul mirino: bianco quando ferisce, rosso quando abbatte o prende la testa.
func hitmark(strong: bool) -> void:
	hit_t = 0.22
	hit_kill = strong


## Mirino del cecchino: cerchio nero intorno, reticolo sottile, lente appena verdina.
func scope(on: bool) -> void:
	if scope_box == null:
		if not on:
			return
		scope_box = Control.new()
		scope_box.set_anchors_preset(Control.PRESET_FULL_RECT)
		scope_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := ShaderMaterial.new()
		sh.shader = Shader.new()
		sh.shader.code = """shader_type canvas_item;
uniform vec2 size = vec2(1280.0, 720.0);
void fragment() {
	vec2 p = (UV - 0.5) * size / size.y;
	float r = length(p);
	float ring = smoothstep(0.43, 0.445, r);
	float line = (step(abs(p.x), 0.0012) + step(abs(p.y), 0.0012)) * step(0.02, r) * (1.0 - ring);
	float post = step(abs(p.x), 0.004) * step(0.16, -p.y) + step(abs(p.y), 0.004) * step(0.16, abs(p.x));
	float tint = smoothstep(0.25, 0.43, r) * 0.45;
	vec3 col = vec3(0.0);
	float a = max(ring, max(tint, clamp(line + post * (1.0 - ring), 0.0, 1.0)));
	if (r < 0.012 && r > 0.007) { col = vec3(0.9, 0.1, 0.05); a = 1.0; }
	COLOR = vec4(col, a);
}"""
		var rect := ColorRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.material = sh
		scope_box.add_child(rect)
		hud.add_child(scope_box)
		hud.move_child(scope_box, 0)
	if on:
		var vs := get_viewport().get_visible_rect().size
		((scope_box.get_child(0) as ColorRect).material as ShaderMaterial).set_shader_parameter("size", vs)
	scope_box.visible = on
	cross.visible = not on


func cinema(on: bool) -> void:
	for b in bars:
		b.visible = on


func set_status(hp: float) -> void:
	if hp > 66.0:
		status_l.text = "Bene"
		status_l.add_theme_color_override("font_color", C_OK)
	elif hp > 33.0:
		status_l.text = "Attenzione"
		status_l.add_theme_color_override("font_color", C_WARN)
	else:
		status_l.text = "Pericolo"
		status_l.add_theme_color_override("font_color", C_DANGER)
	status_sub.text = "%d / 100" % ceili(maxf(hp, 0.0))
	hp_bar.value = hp
	hp_fill.bg_color = status_l.get_theme_color("font_color")


func tick(dt: float, show_combat: bool) -> void:
	toast_t -= dt
	toast_l.modulate.a = clampf(toast_t / 0.4, 0.0, 1.0)
	area_t -= dt
	area_box.modulate.a = clampf(minf(area_t / 0.8, (4.0 - area_t) / 0.6), 0.0, 1.0)
	fps_l.text = "%d FPS" % Engine.get_frames_per_second()
	hit_t -= dt
	if hit_t > 0.0:
		cross.text = "✕"
		cross.modulate = Color(1.0, 0.15, 0.1) if hit_kill else Color(1, 1, 1)
	elif cross.text != "+":
		cross.text = "+"
		cross.modulate = Color(1, 1, 1)
	status_l.get_parent().visible = show_combat
	ammo_l.get_parent().visible = show_combat


# ------------------------------------------------------------------ schermata del logo (avvio, morte, caricamento)
var logo_layer: CanvasLayer = null
var logo_box: Control
var logo_sub: Label


func _build_logo() -> void:
	logo_layer = CanvasLayer.new()
	logo_layer.layer = 20   # sopra tutto, cinematica e menu compresi
	add_child(logo_layer)
	logo_box = ColorRect.new()
	(logo_box as ColorRect).color = Color.BLACK
	logo_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	logo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_layer.add_child(logo_box)
	var img := TextureRect.new()
	img.texture = load("res://assets/ui/logo.png")
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.anchor_left = 0.08
	img.anchor_right = 0.92
	img.anchor_top = 0.18
	img.anchor_bottom = 0.7
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_box.add_child(img)
	logo_sub = _label(logo_box, "", 52, Color(0.75, 0.08, 0.06), f_title)
	logo_sub.anchor_left = 0.0
	logo_sub.anchor_right = 1.0
	logo_sub.anchor_top = 0.74
	logo_sub.anchor_bottom = 0.84
	logo_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo_box.visible = false


## Mostra il logo con una scritta sotto ("SEI MORTO", "Caricamento…"); off sfuma via.
func logo(on: bool, text: String = "") -> void:
	if logo_layer == null:
		_build_logo()
	if on:
		logo_sub.text = text
		logo_box.modulate.a = 1.0
		logo_box.visible = true
	elif logo_box.visible:
		var tw := create_tween()
		tw.tween_property(logo_box, "modulate:a", 0.0, 0.6)
		tw.tween_callback(func(): logo_box.visible = false)
