extends RefCounted
## Shader del gioco, scritti come testo e compilati all'avvio.

const GROUND := """
shader_type spatial;
uniform sampler2D map_tex : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float half_size = 400.0;
uniform float slice = 0.0;   // 1 = suolo nuovo (Bella Farnia), 0 = suolo di prima
uniform sampler2D soil_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;     // farm_soil
uniform sampler2D soil_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_tex : source_color, filter_linear_mipmap, repeat_enable;      // brown_mud_dry
uniform sampler2D dry_tex : source_color, filter_linear_mipmap, repeat_enable;      // dry_mud_field_001
uniform sampler2D gravel_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // bicolour_gravel
uniform vec4 field_box = vec4(0.0);   // campo di cocomeri: x0, z0, x1, z1
uniform float field_step = 1.8;       // distanza tra i filari
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 muv = (wp.xz + vec2(half_size)) / (2.0 * half_size);
	float edge = texture(noise_tex, wp.xz * 0.9).r;
	vec4 w = texture(map_tex, muv + (edge - 0.5) * 0.012);
	w.a = clamp(1.0 - w.r - w.g - w.b, 0.0, 1.0);
	float n1 = texture(noise_tex, wp.xz * 0.21).r;
	float n2 = texture(noise_tex, wp.xz * 1.9).r;
	float n0 = texture(noise_tex, wp.xz * 0.027).r;   // chiazze grandi: il prato non è un tappeto
	vec3 grass = mix(vec3(0.15, 0.18, 0.09), vec3(0.27, 0.28, 0.15), n1) * (0.8 + n2 * 0.35);
	grass = mix(grass, vec3(0.34, 0.3, 0.18) * (0.75 + n2 * 0.4), smoothstep(0.52, 0.74, n0) * 0.75);
	grass = mix(grass, vec3(0.16, 0.12, 0.08) * (0.7 + n2 * 0.5), smoothstep(0.62, 0.78, n1) * smoothstep(0.5, 0.3, n0));
	grass = mix(mix(vec3(0.16, 0.2, 0.1), vec3(0.27, 0.29, 0.15), n1) * (0.8 + n2 * 0.35), grass, slice);
	float furrow = smoothstep(0.15, 0.85, sin(wp.z * 30.0 + n2 * 0.8) * 0.5 + 0.5);
	vec3 soil = mix(vec3(0.12, 0.08, 0.05), vec3(0.27, 0.2, 0.13), furrow) * (0.8 + n2 * 0.35);
	// strada bianca: ghiaia, polvere chiara, pozze scure nelle buche
	vec3 road = mix(vec3(0.34, 0.31, 0.26), vec3(0.55, 0.51, 0.43), n2) * (0.82 + n1 * 0.3);
	float gr = texture(noise_tex, wp.xz * 6.3).r;
	road *= 0.82 + smoothstep(0.35, 0.7, gr) * 0.3;
	float puddle = smoothstep(0.66, 0.72, n0 * 0.45 + n1 * 0.55) * smoothstep(0.55, 0.9, w.b) * slice;
	road = mix(road, vec3(0.1, 0.1, 0.095), puddle * 0.85);
	road = mix(road, grass, smoothstep(0.85, 0.5, w.b) * smoothstep(0.35, 0.65, n2) * 0.6);   // ciglio d'erba
	road = mix(mix(vec3(0.42, 0.39, 0.33), vec3(0.58, 0.55, 0.47), n2) * (0.85 + n1 * 0.25), road, slice);
	vec3 mud = vec3(0.07, 0.08, 0.06) * (0.75 + n2 * 0.4);
	float s = w.r + w.g + w.b + w.a + 0.0001;
	ALBEDO = (grass * w.r + soil * w.g + road * w.b + mud * w.a) / s;
	ROUGHNESS = mix(mix(0.95, 0.35, w.a / s), 0.22, puddle * w.b);
	// piazze lastricate (alfa 0 nella mappa): lastre di travertino 1,4 m con le fughe
	float pav = 1.0 - texture(map_tex, muv).a;
	if (pav > 0.01) {
		vec2 g = wp.xz / 1.4;
		vec2 f = abs(fract(g) - 0.5);
		float joint = smoothstep(0.47, 0.5, max(f.x, f.y));
		float tile = fract(sin(dot(floor(g), vec2(12.9898, 78.233))) * 43758.5453);
		vec3 stone = mix(vec3(0.62, 0.59, 0.52), vec3(0.74, 0.7, 0.62), tile) * (0.85 + n2 * 0.25);
		stone = mix(stone, vec3(0.3, 0.28, 0.25), joint);
		ALBEDO = mix(ALBEDO, stone, pav);
		ROUGHNESS = mix(ROUGHNESS, 0.7, pav);
	}
	NORMAL_MAP = texture(nrm_tex, wp.xz * 1.3).rgb;
	NORMAL_MAP_DEPTH = mix(0.8, 0.1, puddle * w.b);
	if (slice > 0.5) {
		// Bella Farnia: terra, ghiaia e fango veri (texture CC0 Poly Haven), solchi del campo allineati ai filari.
		// Una lettura per texture: la ripetizione la rompono le chiazze di rumore già lette sopra (n0, n1).
		vec2 tuv = wp.xz / 2.3;
		vec3 tsoil = texture(soil_tex, tuv).rgb;
		vec3 tn = texture(soil_nrm, tuv).rgb * 2.0 - 1.0;
		vec3 tmud = texture(mud_tex, wp.xz / 2.9 + 0.17).rgb;
		vec3 tdry = texture(dry_tex, vec2(wp.x * 0.8 - wp.z * 0.6, wp.x * 0.6 + wp.z * 0.8) / 3.1).rgb;
		vec3 tgrav = texture(gravel_tex, wp.xz / 1.7).rgb;
		// campo: aiuole rialzate sui filari (field_box: x0, z0, x1, z1), teli neri strappati sopra, paglia nei solchi
		float infield = step(field_box.x, wp.x) * step(field_box.y, wp.z) * step(wp.x, field_box.z) * step(wp.z, field_box.w);
		float fq = (wp.z - field_box.y - 0.6) / field_step;
		float fs = fract(fq + 0.5) - 0.5;
		float fd = abs(fs) * field_step;                                // metri dal centro del filare
		float bed = 1.0 - smoothstep(0.42, 0.8, fd + (n2 - 0.5) * 0.12);
		float dbed = 6.0 * clamp((fd - 0.42) / 0.38, 0.0, 1.0) * (1.0 - clamp((fd - 0.42) / 0.38, 0.0, 1.0)) / 0.38 * sign(fs);
		// fuori dal campo di cocomeri: solchi d'aratura larghi, non righine
		float ph = wp.z * 9.0 + n2 * 1.2 + n1 * 2.0;
		float ridge = mix(0.5 + 0.5 * sin(ph), bed, infield);
		float slope = mix(cos(ph) * 0.36, -dbed * 0.09, infield);      // dh/dz
		vec3 earth = mix(tsoil * vec3(1.25, 1.18, 1.15), tmud * vec3(1.0, 0.95, 0.92), smoothstep(0.45, 0.75, n1 * 0.6 + n0 * 0.4) * 0.6);
		earth = mix(earth, tdry * 0.95, smoothstep(0.6, 0.85, n0) * 0.45);
		earth *= mix(0.6, 1.0, ridge);                                  // il fondo del solco è più scuro e umido
		float tear = texture(noise_tex, wp.xz * vec2(0.35, 1.4)).r;
		float plastic = infield * (1.0 - smoothstep(0.3, 0.36, fd + (n2 - 0.5) * 0.05)) * (1.0 - smoothstep(0.55, 0.62, tear));
		float fib = texture(noise_tex, vec2(wp.x * 0.7 + wp.z * 0.3, wp.z * 7.0 - wp.x * 2.0)).r;
		float straw = infield * smoothstep(0.5, 0.62, fd) * smoothstep(0.45, 0.6, fib * 0.6 + n1 * 0.6);
		earth = mix(earth, mix(vec3(0.2, 0.16, 0.085), vec3(0.36, 0.29, 0.16), fib) * (0.75 + n2 * 0.4), straw * 0.85);
		earth = mix(earth, vec3(0.02, 0.021, 0.021) + tsoil * 0.1, plastic);
		// strada bianca: ghiaia calcarea a contrasto ridotto, polvere battuta, pozze nelle buche (puddle come prima)
		vec3 gm = vec3(0.15, 0.145, 0.125);
		vec3 grav = (gm + (tgrav - gm) * 0.55) * vec3(2.1, 2.0, 1.85);
		grav = mix(grav, tdry * vec3(1.9, 1.8, 1.65), smoothstep(0.4, 0.8, n0) * 0.4);
		grav *= 0.88 + n1 * 0.2;
		grav = mix(grav, vec3(0.15, 0.145, 0.13), puddle * 0.6);   // pozze meno nere: erano macchie d'inchiostro
		grav = mix(grav, mix(earth, grass, 0.5), smoothstep(0.85, 0.5, w.b) * 0.7);       // ciglio di terra ed erba
		// prato: dove l'erba è rada si vede terra secca vera
		vec3 gr2 = mix(grass, tdry * vec3(0.8, 0.72, 0.62), smoothstep(0.62, 0.78, n1) * smoothstep(0.5, 0.3, n0) * 0.8);
		vec3 a2 = (gr2 * w.r + earth * w.g + grav * w.b + mud * w.a) / s;
		ALBEDO = mix(a2, ALBEDO, pav);
		float r2 = mix(mix(0.95, 0.35, w.a / s), 0.22, puddle * w.b);
		r2 = mix(r2, 0.45, plastic * w.g / s);
		ROUGHNESS = mix(r2, ROUGHNESS, pav);
		// normale nel mondo: pendenza del solco più i grumi della texture (y della texture GL va verso -z)
		float k = (w.g + w.b * 0.6 + w.r * 0.4) / s * (1.0 - plastic * 0.8) * (1.0 - puddle * w.b);
		vec3 nw = normalize(vec3(tn.x * 0.9 * k, 1.0, -tn.y * 0.9 * k - slope * w.g / s));
		NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		NORMAL_MAP_DEPTH = 0.0;
	}
}
"""

## Erba disegnata interamente dalla scheda video: ogni istanza si posiziona da sola
## in una griglia che segue la camera e sparisce dove la mappa non è prato.
const GRASS := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D map_tex : filter_linear, repeat_disable;
uniform float half_size = 400.0;
uniform float spacing = 0.55;
uniform int side = 110;
uniform float fade_dist = 28.0;
uniform vec3 base_col : source_color = vec3(0.08, 0.11, 0.05);
uniform vec3 tip_col : source_color = vec3(0.38, 0.42, 0.22);
uniform float amp = 0.12;
uniform vec2 hole_c = vec2(9999.0);
uniform float hole_r = 0.0;
uniform float slice = 0.0;   // 1 = erba di Bella Farnia (oliva e paglia, lame sottili), 0 = erba di prima
uniform vec3 olive_col : source_color = vec3(0.33, 0.33, 0.15);
uniform vec3 straw_col : source_color = vec3(0.56, 0.48, 0.28);
varying float patch;
float h11(float n) { return fract(sin(n) * 43758.5453); }
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec2 g = vec2(float(INSTANCE_ID % side), float(INSTANCE_ID / side)) - float(side) * 0.5;
	vec2 cellw = floor(cam.xz / spacing) * spacing + g * spacing;
	vec2 pos = cellw + vec2(h21(cellw), h21(cellw + 17.3)) * spacing;
	vec2 muv = (pos + vec2(half_size)) / (2.0 * half_size);
	float grassy = smoothstep(0.45, 0.9, textureLod(map_tex, muv, 0.0).r);
	grassy *= step(hole_r, distance(pos, hole_c));
	float d = distance(pos, cam.xz);
	float s = grassy * (1.0 - smoothstep(fade_dist * 0.65, fade_dist, d)) * (0.65 + h21(pos * 3.1) * 0.75);
	float rot = h21(pos * 1.7) * 6.283;
	float hh = clamp(VERTEX.y / 0.45, 0.0, 1.0);
	vec3 v = VERTEX * s;
	v.y *= mix(1.0, 0.5 + h21(pos * 2.3) * 1.1, slice);   // ciuffi bassi e alti, non un tappeto alla stessa quota
	patch = smoothstep(0.35, 0.75, h21(floor(pos / 2.5)) * 0.6 + h21(floor(pos / 0.9)) * 0.4);   // chiazze di paglia
	v.xz = mat2(vec2(cos(rot), sin(rot)), vec2(-sin(rot), cos(rot))) * v.xz;
	v.x += sin(TIME * 1.7 + pos.x * 0.9 + pos.y * 0.7) * amp * hh * hh * s;
	v.z += cos(TIME * 1.3 + pos.x * 0.6 + pos.y * 1.1) * amp * 0.6 * hh * hh * s;
	VERTEX = v + vec3(pos.x, 0.0, pos.y);
	NORMAL = vec3(0.0, 1.0, 0.0);
	COLOR = vec4(vec3(0.8 + h21(pos * 5.3) * 0.4), 1.0);
}
void fragment() {
	float N = mix(7.0, 11.0, slice);
	float id = floor(UV.x * N);
	float y = 1.0 - UV.y;
	float bh = mix(0.45 + h11(id * 7.13) * 0.55, 0.3 + h11(id * 7.13) * 0.7, slice);
	// a Bella Farnia la lama piega da un lato e resta stretta fino in cima: niente coni
	float lean = (h11(id * 1.91) - 0.5) * 0.9 * slice * y * y / bh;
	float cx = fract(UV.x * N) - 0.5 + (h11(id + 0.37) - 0.5) * 0.3 - lean;
	if (y > bh) { discard; }
	float t = 1.0 - y / bh;
	float wdt = mix(0.42 * t, 0.32 * sqrt(t), slice);
	if (abs(cx) > wdt) { discard; }
	vec3 col = mix(base_col, tip_col * (0.75 + h11(id * 3.1) * 0.5), y / bh);
	float straw = clamp(patch * 0.8 + step(0.7, h11(id * 5.7 + COLOR.r * 31.0)) * 0.5, 0.0, 1.0);
	vec3 bf = mix(vec3(0.1, 0.09, 0.04), mix(olive_col, straw_col, straw) * (0.8 + h11(id * 3.1) * 0.4), smoothstep(0.0, 0.55, y / bh));
	ALBEDO = mix(col, bf, slice) * COLOR.rgb;
	ROUGHNESS = 0.9;
	BACKLIGHT = vec3(0.15, 0.18, 0.08);
}
"""

const LEAVES := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap;
uniform float amp = 0.05;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = VERTEX.y + 0.9;
	VERTEX.x += sin(TIME * 1.4 + wp.x * 0.8 + wp.z * 0.6) * amp * h;
	VERTEX.z += cos(TIME * 1.1 + wp.x * 0.5 + wp.z * 0.9) * amp * 0.6 * h;
	NORMAL = normalize(VERTEX * vec3(1.0, 0.6, 1.0) + vec3(0.0, 0.4, 0.0));
}
void fragment() {
	vec4 t = texture(leaf_tex, UV);
	ALBEDO = t.rgb * COLOR.rgb;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.85;
	BACKLIGHT = vec3(0.12, 0.14, 0.1);
}
"""

## Eucalipti di Bella Farnia (asset eucalipto): legno e foglie nella stessa superficie, UV.x >= 1,5 sono le foglie
## (atlante con alfa a ritaglio), il resto la corteccia CC0 ripetuta. COLOR = occlusione cotta (world.gd) per la tinta dell'istanza.
const EUCALIPTO := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D bark_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap;
uniform float vento = 1.0;
varying float foglia;
varying float quota;
void vertex() {
	foglia = step(1.5, UV.x);
	vec3 o = MODEL_MATRIX[3].xyz;
	float ph = o.x * 0.13 + o.z * 0.17;
	float h = max(VERTEX.y - 2.5, 0.0);
	VERTEX.xz += vec2(sin(TIME * 0.6 + ph), cos(TIME * 0.47 + ph * 1.3)) * 0.0007 * h * h * vento;
	VERTEX += foglia * vec3(sin(TIME * 2.1 + VERTEX.y * 1.7 + ph * 5.0), 0.0, cos(TIME * 1.7 + VERTEX.x * 1.3 + ph)) * 0.05 * vento;
	quota = VERTEX.y;
}
void fragment() {
	if (foglia > 0.5) {
		vec4 t = texture(leaf_tex, UV - vec2(2.0, 0.0));
		ALBEDO = t.rgb * COLOR.rgb;
		ALPHA = t.a;
		ROUGHNESS = 0.8;
		BACKLIGHT = vec3(0.1, 0.11, 0.07);
	} else {
		vec3 b = texture(bark_tex, UV).rgb;
		// camaldulensis: in alto la corteccia liscia grigio-crema a chiazze, al piede quella vecchia bruna e scura
		float l = dot(b, vec3(0.3, 0.59, 0.11));
		vec3 liscia = vec3(0.6, 0.58, 0.53) * (0.55 + l * 1.6);
		b = mix(b * 1.1, liscia, smoothstep(1.2, 4.5, quota) * 0.75);
		b *= mix(0.55, 1.0, smoothstep(0.1, 2.0, quota));   // terra e umido al piede
		ALBEDO = b * COLOR.rgb;
		NORMAL_MAP = texture(bark_nrm, UV).rgb;
		NORMAL_MAP_DEPTH = 1.2;
		ROUGHNESS = 0.9;
		ALPHA = 1.0;
	}
	// da lontano i mipmap mangiano le foglie piccole: soglia più bassa, la chioma non si svuota
	ALPHA_SCISSOR_THRESHOLD = mix(0.5, 0.28, smoothstep(20.0, 90.0, length(VERTEX)));
}
"""

const WATER := """
shader_type spatial;
uniform sampler2D nrm1 : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D nrm2 : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D ripple : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = wp.xz;
	vec3 a = texture(nrm1, uv * 0.22 + TIME * vec2(0.012, 0.008)).rgb;
	vec3 b = texture(nrm2, uv * 0.37 - TIME * vec2(0.009, 0.013)).rgb;
	NORMAL_MAP = mix(a, b, 0.5);
	NORMAL_MAP_DEPTH = 0.45;
	float r = texture(ripple, uv * 0.28 + TIME * 0.006).r;
	ALBEDO = vec3(0.02, 0.04, 0.03);
	EMISSION = vec3(0.12, 0.7, 0.25) * (0.06 + smoothstep(0.6, 0.78, r) * 0.45) * (0.85 + 0.15 * sin(TIME * 1.1));
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
}
"""

## Facciate: UV.x = metri lungo il perimetro, UV.y = metri di altezza,
## COLOR = tinta del muro, UV2.x = stile (0 casa, 1 razionalista, 3 torre), UV2.y = seme.
const FACADE := """
shader_type spatial;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float slice = 0.0;
uniform sampler2D plaster_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
// Case coloniche di Bella Farnia (stile 4.x): UV.x = metri dall'inizio del muro, UV2.y = lunghezza del muro in decimetri,
// UV2.x = 4 + 0,5 se c'è la porta + 0,1 * tinta delle persiane. Le finestre sono negli stessi punti dei moduli 3D
// (world.gd, _moduli_muro): da vicino li coprono i modelli, da lontano restano queste dipinte.
void casa_colonica(float u, float v, float style, float Lq, vec3 base, out vec3 col, out vec3 nm, out float rough) {
	float f = style - 4.0;
	float door = step(0.45, f);
	float tinta = floor(mod(f, 0.5) * 10.0 + 0.5);
	vec2 wo = vec2(wpos.x + wpos.z, 0.0) * 0.37;
	vec2 puv = vec2(u, v) / 2.5 + wo;
	vec3 p = texture(plaster_tex, puv).rgb;
	float l = dot(p, vec3(0.3, 0.59, 0.11));
	float sporco = clamp((p.g - p.b) * 3.0 - 0.3, 0.0, 1.0);   // la muffa verde della texture diventa sporco grigio
	col = base * (0.5 + l * 1.2);
	col = mix(col, col * vec3(0.7, 0.7, 0.63), sporco * 0.65);
	float n1 = texture(noise_tex, vec2(u * 0.35, 0.37) + wo).r;
	float zh = 0.5 + 0.35 * n1;                                   // zoccolo umido, bordo irregolare
	float zoc = 1.0 - smoothstep(zh - 0.04, zh + 0.12, v);
	col *= mix(1.0, 0.55, zoc) * (1.0 - (1.0 - smoothstep(0.0, 0.25, v)) * 0.2);
	col *= 1.0 - smoothstep(0.62, 0.85, texture(noise_tex, vec2(u * 0.5, v * 0.05) + wo * 2.0).r) * 0.25 * smoothstep(2.0, 5.5, v);   // colature
	nm = texture(plaster_nrm, puv).rgb;
	rough = 0.93;
	float L = Lq * 0.1;
	float n = max(1.0, floor((L - 0.8) / 3.2));
	float sp = L / n;
	float i = floor(u / sp);
	float x = u - (i + 0.5) * sp;
	float ax = abs(x);
	float k = floor((v - 1.0) / 3.2);
	if (k < 0.0) { k = 0.0; }
	float z = v - (1.0 + k * 3.2);
	if (k > 1.0) { return; }
	vec3 pcol = vec3(0.27, 0.34, 0.26);
	if (tinta > 0.5) { pcol = vec3(0.34, 0.23, 0.15); }
	if (tinta > 1.5) { pcol = vec3(0.36, 0.38, 0.37); }
	if (tinta > 2.5) { pcol = vec3(0.33, 0.22, 0.13); }
	vec3 lc = vec3(0.74, 0.71, 0.64) * (0.5 + l * 1.15);
	if (door > 0.5 && k < 0.5 && i == floor(n * 0.5)) {
		if (ax < 0.68 && v < 2.57) { col = lc; }
		if (ax < 0.57 && v < 2.44 && v > 0.17) { col = vec3(0.2, 0.14, 0.09) * (0.8 + 0.4 * step(0.5, fract(u * 5.0))); nm = vec3(0.5, 0.5, 1.0); }
		if (ax < 0.75 && v < 0.17) { col = lc * 0.9; }
		return;
	}
	float hv = mod(i * 7.0 + k * 13.0 + Lq, 10.0);
	float vt = hv < 5.0 ? 0.0 : (hv > 7.5 && hv < 8.5 ? 2.0 : 1.0);
	if (z > -0.06 && z < 1.64 && ax < 0.71) { col = lc; nm = vec3(0.5, 0.5, 1.0); }
	if (z > 0.0 && z < 1.4 && ax < 0.55) {
		if (vt > 0.5 && vt < 1.5) {
			col = pcol * (0.7 + 0.5 * fract(z * 9.0));
		} else {
			col = vec3(0.02, 0.022, 0.025);
			rough = 0.15;
			if (ax < 0.03 || ax > 0.49 || abs(z - 0.95) < 0.025 || z < 0.06 || z > 1.34) { col = pcol * 0.8; rough = 0.85; }
		}
	}
	bool anta = ax > 0.57 && ax < 1.12 && z > -0.01 && z < 1.41;
	if (anta && (vt < 0.5 || (vt > 1.5 && x < 0.0))) { col = pcol * (0.7 + 0.5 * fract(z * 9.0)); }
}
void fragment() {
	float u = UV.x;
	float v = UV.y;
	float style = UV2.x;
	float seed = UV2.y;
	vec3 base = COLOR.rgb;
	if (slice > 0.5 && style > 3.9 && style < 5.9) {
		vec3 c; vec3 nm; float r;
		if (style > 4.9) {   // intradosso e testate della gronda: sempre in ombra
			c = vec3(0.13, 0.12, 0.105) * (0.8 + 0.4 * texture(noise_tex, vec2(u, v) * 0.3).r);
			nm = vec3(0.5, 0.5, 1.0);
			r = 0.95;
		} else {
			casa_colonica(u, v, style, seed, base, c, nm, r);
		}
		ALBEDO = c;
		ROUGHNESS = r;
		SPECULAR = 0.3;
		NORMAL_MAP = nm;
		NORMAL_MAP_DEPTH = 0.9;
	} else {
	float n = texture(noise_tex, vec2(u, v) * 0.12).r;
	float n2 = texture(noise_tex, vec2(u * 0.6, v * 0.25) + seed).r;
	vec3 col = base * (0.8 + n * 0.32);
	if (v < 0.7) { col *= 0.72; }
	col *= 1.0 - smoothstep(1.6, 0.0, v) * 0.25;
	col *= 1.0 - smoothstep(0.55, 0.85, n2) * 0.32;
	float fh = 3.3;
	float ws = style > 0.5 ? 2.6 : 3.4;
	vec2 cell = vec2(floor(u / ws), floor(v / fh));
	vec2 f = vec2(fract(u / ws), fract(v / fh));
	float win = step(0.28, f.x) * step(f.x, 0.72) * step(0.3, f.y) * step(f.y, 0.78);
	float tall_slit = step(0.44, f.x) * step(f.x, 0.56) * step(0.15, f.y) * step(f.y, 0.85);
	if (style > 2.5) { win = tall_slit * step(6.0, v); }
	if (v < 1.0) { win = 0.0; }
	float rnd = h21(cell + seed * 13.0);
	if (rnd < 0.16 && style < 2.5) { win = 0.0; }
	float boarded = step(0.8, rnd);
	vec3 glass = vec3(0.015, 0.018, 0.02);
	vec3 wood = vec3(0.2, 0.14, 0.08) * (0.65 + 0.35 * step(0.5, fract(f.y * 7.0)));
	float inner = step(0.31, f.x) * step(f.x, 0.69) * step(0.33, f.y) * step(f.y, 0.75);
	if (style > 2.5) { inner = 1.0; }
	col = mix(col, mix(glass, wood, boarded), win);
	col = mix(col, base * 0.45, win * (1.0 - inner));
	if (style < 2.5 && slice > 0.5) {   // villette: persiane di legno a doghe, crociera del telaio, davanzale, colature sotto
		float fy = step(0.3, f.y) * step(f.y, 0.78);
		float cro = max(step(abs(f.x - 0.5), 0.012), step(abs(f.y - 0.56), 0.012)) * win * inner * (1.0 - boarded);
		col = mix(col, vec3(0.17, 0.15, 0.12), cro);
		float davanz = step(0.265, f.y) * step(f.y, 0.3) * step(0.25, f.x) * step(f.x, 0.75) * step(0.16, rnd) * step(1.0, v);
		col = mix(col, vec3(0.42, 0.4, 0.36) * (0.8 + n * 0.3), davanz);
		float persi = (step(0.13, f.x) * step(f.x, 0.275) + step(0.725, f.x) * step(f.x, 0.87)) * fy * step(0.16, rnd) * step(rnd, 0.8) * step(1.0, v) * step(style, 0.5);
		if (fract(rnd * 17.0) < 0.3) { persi *= step(0.5, f.x); }   // qualcuna è caduta
		vec3 pcol = mix(vec3(0.1, 0.17, 0.13), vec3(0.22, 0.15, 0.1), step(0.5, fract(seed * 7.3)));
		col = mix(col, pcol * (0.7 + 0.5 * fract(f.y * 26.0)) * (0.75 + n * 0.4), persi);
		float cola = step(f.y, 0.265) * step(0.05, f.y) * step(0.26, f.x) * step(f.x, 0.74) * step(0.16, rnd) * step(1.0, v);
		col *= 1.0 - cola * smoothstep(0.45, 0.75, texture(noise_tex, vec2(u * 0.9, v * 0.06)).r) * 0.4 * smoothstep(0.05, 0.265, f.y);
	}
	float dd = fract(u / 9.0);
	float door = step(0.4, dd) * step(dd, 0.53) * step(v, 2.3) * step(0.45, h21(vec2(floor(u / 9.0), seed)));
	if (style < 2.5) { col = mix(col, vec3(0.1, 0.075, 0.06), door); }
	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.22, win * (1.0 - boarded) * inner);
	SPECULAR = mix(0.3, 0.8, win);
	NORMAL_MAP = texture(nrm_tex, vec2(u, v) * 0.45).rgb;
	NORMAL_MAP_DEPTH = 0.6 * (1.0 - win * 0.96);   // sul vetro la grana del muro faceva scintille bianche
	}
}
"""

## Tetti a coppi delle case di Bella Farnia: texture CC0 clay_roof_tiles a scala reale (UV in metri / 3,5 lungo la gronda
## e giù per la falda), arancio spento dagli anni, licheni e sporco scuro; COLOR = tinta del tetto.
const TETTO := """
shader_type spatial;
uniform sampler2D tile_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tile_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 t = texture(tile_tex, UV).rgb;
	float l = dot(t, vec3(0.3, 0.59, 0.11));
	t = mix(vec3(l), t, 0.6) * vec3(0.9, 0.84, 0.78);
	float n = texture(noise_tex, wpos.xz * 0.05).r;
	float n2 = texture(noise_tex, wpos.xz * 0.19 + vec2(3.1, 1.7)).r;
	t *= 0.72 + n * 0.42;
	t = mix(t, vec3(0.15, 0.14, 0.11), smoothstep(0.55, 0.82, n2) * 0.6);
	ALBEDO = t * COLOR.rgb;
	NORMAL_MAP = texture(tile_nrm, UV).rgb;
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = 0.86;
}
"""

## Moduli delle case (finestra_casa, gronda_casa): una superficie, COLOR.r = materiale (0 legno, 0,33 intonaco,
## 0,66 coppi, 1 vetro), COLOR.g = occlusione; INSTANCE_CUSTOM = vernice delle persiane (alfa = quanta ne resta).
const MODULO_CASA := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wood_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D plaster_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tile_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 tinta;
void vertex() { tinta = INSTANCE_CUSTOM; }
void fragment() {
	float m = COLOR.r;
	vec3 c;
	vec3 nm = vec3(0.5, 0.5, 1.0);
	float r = 0.88;
	float sp = 0.4;
	if (m < 0.16) {
		vec3 w = texture(wood_tex, UV).rgb;
		float l = dot(w, vec3(0.3, 0.59, 0.11));
		vec3 dip = tinta.rgb * (0.55 + l * 1.3);   // vernice consumata: le venature passano
		c = mix(w * 0.75, dip, tinta.a * smoothstep(0.1, 0.32, l));
		nm = texture(wood_nrm, UV).rgb;
	} else if (m < 0.5) {
		vec3 p = texture(plaster_tex, UV).rgb;
		float l = dot(p, vec3(0.3, 0.59, 0.11));
		float sporco = clamp((p.g - p.b) * 3.0 - 0.3, 0.0, 1.0);
		c = vec3(0.74, 0.71, 0.64) * (0.5 + l * 1.15);
		c = mix(c, c * vec3(0.7, 0.7, 0.62), sporco * 0.6);
		nm = texture(plaster_nrm, UV).rgb;
	} else if (m < 0.83) {
		vec3 t = texture(tile_tex, UV).rgb;
		float l = dot(t, vec3(0.3, 0.59, 0.11));
		c = mix(vec3(l), t, 0.6) * vec3(0.8, 0.75, 0.7);
	} else {
		c = vec3(0.02, 0.022, 0.025);
		r = 0.12;
		sp = 0.8;
	}
	ALBEDO = c * COLOR.g;
	NORMAL_MAP = nm;
	ROUGHNESS = r;
	SPECULAR = sp;
}
"""

## Foglie del campo di cocomeri (pianta_cocomero): poligoni opachi a due facce, normale tirata verso l'alto
## (una foglia vista da dietro non diventa nera), un filo di luce che passa.
const FOGLIE_CAMPO := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float lum = 1.0;
varying vec3 nup;
void vertex() {
	nup = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.7));   // nello spazio del modello: le istanze girano solo attorno a Y
}
void fragment() {
	// stessa normale sulle due facce: Compatibility non la gira per il retro, e girarla a mano anneriva le foglie viste da dietro
	NORMAL = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(nup, 0.0))).xyz);
	ALBEDO = texture(tex, UV).rgb * lum;
	ROUGHNESS = 0.85;
	BACKLIGHT = vec3(0.1, 0.12, 0.06);
}
"""

const MELON := """
shader_type spatial;
void fragment() {
	float s = sin(UV.x * 6.2831 * 14.0 + sin(UV.y * 9.0) * 0.6);
	vec3 light = vec3(0.42, 0.6, 0.26);
	vec3 dark = vec3(0.07, 0.2, 0.06);
	ALBEDO = mix(light, dark, smoothstep(-0.2, 0.25, s));
	ROUGHNESS = 0.32;
}
"""

## Post-produzione sullo schermo: grana, vignettatura, desaturazione, aberrazione.
const POST := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float grain = 0.06;
uniform float desat = 0.25;
uniform float hurt = 0.0;
uniform float under = 0.0;
uniform float flash = 0.0;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	uv.x += under * sin(uv.y * 28.0 + TIME * 2.0) * 0.003;
	vec2 c = uv - 0.5;
	float d = dot(c, c);
	float ca = 0.004 * d + hurt * 0.006;
	vec3 col;
	col.r = texture(screen_tex, uv + c * ca).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - c * ca).b;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(l), desat);
	col = mix(col, col * vec3(1.02, 1.0, 0.96), 0.6);
	col = mix(col, vec3(0.06, 0.25, 0.12) + col * 0.6, under * 0.5);
	col *= 1.0 - d * 1.25;
	col = mix(col, vec3(0.45, 0.0, 0.0), smoothstep(0.12, 0.5, d) * hurt * 0.85);
	col += (rnd(uv * 1000.0 + fract(TIME * 7.3)) - 0.5) * grain;
	col = mix(col, vec3(1.0), clamp(flash, 0.0, 1.0));
	COLOR = vec4(col, 1.0);
}
"""
