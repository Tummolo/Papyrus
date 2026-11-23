extends Control
## Splash d'avvio stile trailer: alba sul litorale del Circeo, il papiro si accende (NAR-01).
## Immagine tutta in shader, didascalie a tempo. Un tasto o un clic salta tutto.

signal finished

const CARDS := [
	[0.6, "LITORALE DEL CIRCEO · ALBA", true],
	[4.0, "Dopo la mareggiata, Aniele controlla la riva.", false],
	[8.0, "Tra le alghe, un cilindro incrostato di sale.", false],
	[12.0, "Dentro, un papiro. Intatto. Impossibile.", false],
	[16.0, "Non sa leggerlo.", false],
	[19.0, "Non serve.", false],
]
const GLOW_AT := 19.5     # i geroglifici iniziano ad accendersi
const FLASH_AT := 24.0    # luce bianca: la cattura
const TITLE_AT := 25.5
const END_AT := 32.0

const SHADER := """
shader_type canvas_item;
uniform float t = 0.0;
uniform float glow = 0.0;
uniform vec2 res = vec2(1280.0, 720.0);

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = (UV - 0.5) * (1.0 - t * 0.0035) + 0.5;   // lenta carrellata in avanti
	float y = 1.0 - uv.y;
	float x = uv.x;
	float hz = 0.44;
	vec3 sky = mix(vec3(0.78, 0.5, 0.36), vec3(0.16, 0.19, 0.26), smoothstep(hz, 1.0, y));
	sky += vec3(1.0, 0.62, 0.38) * 0.45 * exp(-length((vec2(x, y) - vec2(0.74, hz + 0.01)) * vec2(1.0, 2.6)) * 5.0);
	vec3 col = sky;
	// il promontorio del Circeo, sagoma scura sull'orizzonte
	float m = hz + 0.15 * exp(-pow((x - 0.28) / 0.11, 2.0)) + 0.07 * exp(-pow((x - 0.4) / 0.07, 2.0)) + 0.012 * sin(x * 55.0) * exp(-pow((x - 0.3) / 0.14, 2.0));
	if (y < m && y > hz) col = mix(vec3(0.1, 0.1, 0.14), sky, 0.3 + 0.4 * (y - hz) / 0.2);
	// mare
	float shore = 0.25 + 0.015 * sin(x * 7.0 + t * 0.5);
	if (y <= hz && y > shore) {
		float k = (hz - y) / (hz - shore);
		float w = sin(x * 90.0 + k * 40.0 - t * 1.6) * 0.5 + 0.5;
		col = mix(vec3(0.5, 0.38, 0.32), vec3(0.08, 0.11, 0.14), pow(k, 0.6)) + w * 0.025 * (1.0 - k);
	}
	if (abs(y - shore) < 0.005 + 0.003 * sin(x * 30.0 + t)) col = vec3(0.78, 0.76, 0.7);   // schiuma
	if (y <= shore) col = mix(vec3(0.3, 0.26, 0.22), vec3(0.55, 0.47, 0.38), y / shore) + (h(floor(uv * res / 2.0)) - 0.5) * 0.04;
	// papiro e cilindro sulla sabbia
	vec2 p = (uv - vec2(0.54, 0.77)) * vec2(res.x / res.y, 1.0);
	if (abs(p.x) < 0.13 && abs(p.y + 0.004 * sin(p.x * 30.0)) < 0.04) {
		col = vec3(0.72, 0.62, 0.43) * (0.85 + 0.15 * h(floor(p * 300.0)));
		vec2 g = p * 85.0;
		float n = h(floor(g));
		float sign_ = step(n, 0.5) * step(0.2, fract(g.x)) * step(fract(g.x), 0.8) * step(0.15, fract(g.y)) * step(fract(g.y), 0.85);
		col = mix(col, vec3(0.25, 0.2, 0.14), sign_ * 0.7);
		float order = (p.x + 0.13) / 0.26 + (p.y + 0.04) * 2.0;
		float lit = sign_ * clamp((glow * 1.4 - order) * 3.0, 0.0, 1.0);
		col = mix(col, vec3(0.4, 1.6, 1.4), lit);
	}
	vec2 c = p - vec2(0.21, 0.01);
	if (abs(c.x) < 0.06 && abs(c.y) < 0.022) col = vec3(0.22, 0.2, 0.17) + 0.08 * step(0.5, fract(c.x * 50.0)) + vec3(0.1, 0.12, 0.1) * h(floor(c * 200.0));
	col += vec3(0.3, 1.0, 0.9) * glow * 0.35 * exp(-length(p) * 6.0);
	col = mix(col, vec3(1.0), clamp(glow - 1.0, 0.0, 1.0));   // la luce bianca
	col *= 1.0 - 0.7 * pow(length(UV - 0.5) * 1.25, 2.0);   // vignettatura
	col += (h(UV * res + fract(t * 7.0) * 100.0) - 0.5) * 0.07;   // grana
	COLOR = vec4(col, 1.0);
}
"""

var t := 0.0
var img: ColorRect
var mat: ShaderMaterial
var text_l: Label
var title_l: Label
var sub_l: Label
var skip_l: Label
var card := -1
var done := false
var sfx: Node = null
var swell := false
var flashed := false


func setup(title_font: Font, mono_font: Font, sound: Node) -> void:
	sfx = sound
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	img = ColorRect.new()
	img.set_anchors_preset(Control.PRESET_FULL_RECT)
	mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	mat.shader = sh
	img.material = mat
	add_child(img)
	for top in [true, false]:   # bande nere da cinema
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 0.88
		bar.anchor_bottom = 0.12 if top else 1.0
		add_child(bar)
	text_l = _lbl(mono_font, 26, 0.70)
	title_l = _lbl(title_font, 120, 0.36)
	title_l.add_theme_color_override("font_color", Color(0.93, 0.9, 0.82))
	title_l.add_theme_constant_override("outline_size", 10)
	title_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	title_l.text = "PAPYRUS"
	sub_l = _lbl(mono_font, 22, 0.56)
	sub_l.text = "La maledizione di Uekenbahr"
	sub_l.add_theme_color_override("font_color", Color(0.55, 1.0, 0.92))
	skip_l = _lbl(mono_font, 14, 0.925)
	skip_l.text = "premi un tasto per saltare"
	skip_l.modulate.a = 0.45
	title_l.modulate.a = 0.0
	sub_l.modulate.a = 0.0


func _lbl(font: Font, size: int, at: float) -> Label:
	var l := Label.new()
	l.anchor_right = 1.0
	l.anchor_top = at
	l.anchor_bottom = at
	l.offset_top = -size
	l.offset_bottom = size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.9, 0.88, 0.82))
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	add_child(l)
	return l


func _process(dt: float) -> void:
	if done:
		return
	t += dt
	var glow := 0.0
	if t > GLOW_AT:
		glow = clampf((t - GLOW_AT) / (FLASH_AT - GLOW_AT), 0.0, 1.0)
	if t > FLASH_AT:
		glow = 1.0 + clampf(1.0 - absf(t - FLASH_AT - 0.6) / 0.9, 0.0, 1.0)   # sale e ricade
	mat.set_shader_parameter("t", t)
	mat.set_shader_parameter("glow", glow)
	mat.set_shader_parameter("res", size)
	# didascalie: dissolvenza dentro e fuori
	var k := -1
	for i in CARDS.size():
		if t >= CARDS[i][0]:
			k = i
	if k != card:
		card = k
		text_l.text = CARDS[k][1]
		text_l.add_theme_font_size_override("font_size", 20 if CARDS[k][2] else 26)
	if k >= 0:
		var start: float = CARDS[k][0]
		var stop: float = CARDS[k + 1][0] if k + 1 < CARDS.size() else FLASH_AT - 0.5
		text_l.modulate.a = clampf(minf((t - start) / 0.8, (stop - t) / 0.6), 0.0, 1.0)
	if t > GLOW_AT and not swell and sfx:
		swell = true
		sfx.play("attach", -4.0, 0.6)
	if t > FLASH_AT and not flashed and sfx:
		flashed = true
		sfx.play("explode", -6.0, 0.5)
	title_l.modulate.a = clampf((t - TITLE_AT) / 1.5, 0.0, 1.0)
	sub_l.modulate.a = clampf((t - TITLE_AT - 1.2) / 1.5, 0.0, 1.0)
	var out := clampf((END_AT - t) / 1.2, 0.0, 1.0)
	modulate.a = out
	if t >= END_AT:
		_end()


func _input(event: InputEvent) -> void:
	if done:
		return
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
		get_viewport().set_input_as_handled()
		_end()


func _end() -> void:
	if done:
		return
	done = true
	finished.emit()
	queue_free()
