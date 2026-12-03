# Papyrus — Asset Factory 2.0, lato Blender: dal sorgente al GLB pronto per Godot.
#   blender -b --factory-startup --python tools/blender/pipeline.py -- importa SORGENTE uscita.glb anteprima.png ID BUDGET [ALTEZZA_M]
#   blender -b --factory-startup --python tools/blender/pipeline.py -- costruisci RICETTA uscita.glb anteprima.png ID BUDGET
# Passi comuni (rifinisci): unione per materiale, base a terra e centrata, riduzione ai triangoli del budget, UV se mancano,
# collisione (scatole "-colonly" della ricetta, altrimenti involucro convesso "-convcolonly"), stima dei LOD, GLB con texture,
# anteprima da tre lati (davanti, tre quarti, retro). Godot crea i LOD da sé all'importazione: qui si misurano, la prova `vetrina` li conta nel gioco.
# Materiali "pbr_<texture>" prendono colore, normale e rugosità da art/source/cc0/texture/<texture>/ (CC0, cc0.py).
import bpy, bmesh, math, os, random, subprocess, sys
from mathutils import Vector, Matrix

RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TEX = os.path.join(RADICE, "art", "source", "cc0", "texture")
R = random.Random(11)

# texture CC0 di ogni materiale PBR, metri coperti da una ripetizione, metallicità
PBR = {"pbr_intonaco": ("rough_plaster_brick_04", 2.6, 0.0), "pbr_ruggine": ("rusty_metal_02", 1.4, 0.55),
       "pbr_cemento": ("concrete_layers", 2.2, 0.0), "pbr_serranda": ("rusted_shutter", 2.4, 0.4),
       "pbr_corteccia": ("bark_bluegum", 1.6, 0.0), "pbr_persiana": ("wood_shutter", 1.2, 0.0),
       "pbr_intonaco_bianco": ("white_plaster_rough_02", 2.5, 0.0), "pbr_coppi": ("clay_roof_tiles_02", 3.5, 0.0)}


def riduci_texture():
    """PAPYRUS_TEXTURE_PX=512: texture più piccole per gli oggetti piccoli (memoria video dell'Iris, peso del repository)."""
    px = int(os.environ.get("PAPYRUS_TEXTURE_PX", "0") or 0)
    if not px:
        return
    for im in bpy.data.images:
        w, h = im.size
        if max(w, h) > px:
            k = px / max(w, h)
            im.scale(max(1, int(w * k)), max(1, int(h * k)))


def log(*a):
    print("PIPELINE", *a, flush=True)


# ---------------------------------------------------------------- materiali
def materiale(nome):
    if nome in bpy.data.materials:
        return bpy.data.materials[nome]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    pb = nt.nodes["Principled BSDF"]
    if nome in PBR:
        tex, _, met = PBR[nome]
        d = os.path.join(TEX, tex)
        def img(f, colore):
            p = next((os.path.join(d, x) for x in os.listdir(d) if x.startswith(f)), None)
            if not p:
                raise RuntimeError(f"manca {f} in {d}: lanciare cc0.py scarica {tex}")
            n = nt.nodes.new("ShaderNodeTexImage")
            n.image = bpy.data.images.load(p)
            n.image.colorspace_settings.name = "sRGB" if colore else "Non-Color"
            return n
        nt.links.new(img("colore", True).outputs["Color"], pb.inputs["Base Color"])
        if met > 0.0:
            nt.links.new(img("rugosita", False).outputs["Color"], pb.inputs["Roughness"])
        else:   # intonaco e cemento: opachi ovunque. Con la mappa i piani radenti (cornicioni, davanzali) riflettevano il cielo: spigoli luminosi
            pb.inputs["Roughness"].default_value = 0.92
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(img("normale", False).outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], pb.inputs["Normal"])
        pb.inputs["Metallic"].default_value = met
    elif nome == "vetro":
        pb.inputs["Base Color"].default_value = (0.02, 0.025, 0.025, 1)
        pb.inputs["Roughness"].default_value = 0.15
    elif nome == "acqua":     # il verde di Uekenbahr: l'acqua che le pompe ributtano indietro (ART_BIBLE 3); appena luminosa, si legge nella nebbia
        pb.inputs["Base Color"].default_value = (0.05, 0.2, 0.07, 1)
        pb.inputs["Roughness"].default_value = 0.08
        pb.inputs["Emission Color"].default_value = (0.04, 0.2, 0.06, 1)
        pb.inputs["Emission Strength"].default_value = 1.0
    elif nome == "ombra":     # intradosso degli aggetti: sempre in ombra (con la texture si accendeva come una riga chiara)
        pb.inputs["Base Color"].default_value = (0.06, 0.06, 0.055, 1)
        pb.inputs["Roughness"].default_value = 0.95
    else:
        pb.inputs["Base Color"].default_value = (0.2, 0.2, 0.2, 1)
    return m


# ---------------------------------------------------------------- geometria con UV a scala reale
BM = {}


def bm_di(mat):
    if mat not in BM:
        b = bmesh.new()
        BM[mat] = (b, b.loops.layers.uv.new("UVMap"))
    return BM[mat]


def uv_cubo(b, uv, facce, passo, off):
    """UV proiettate sull'asse dominante della normale: la texture ha la stessa scala in metri su tutto l'edificio."""
    for f in facce:
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        u, v = [(1, 2), (0, 2), (0, 1)][ax]
        for l in f.loops:
            c = l.vert.co
            l[uv].uv = ((c[u] + off[0]) / passo, (c[v] + off[1]) / passo)


def unisci(tmp, mat):
    b, uv = bm_di(mat)
    passo = PBR.get(mat, (None, 2.0))[1]
    tmp.normal_update()
    tu = tmp.loops.layers.uv.new("UVMap")
    uv_cubo(tmp, tu, tmp.faces, passo, (R.uniform(0, 3), R.uniform(0, 3)))
    mappa = {v: b.verts.new(v.co) for v in tmp.verts}
    for f in tmp.faces:
        try:
            g = b.faces.new([mappa[v] for v in f.verts])
        except ValueError:
            continue
        for la, lb in zip(f.loops, g.loops):
            lb[uv].uv = la[tu].uv
    tmp.free()


def box(c, s, mat, rot=0.0, smusso=0.0):
    tmp = bmesh.new()
    bmesh.ops.create_cube(tmp, size=1.0)
    bmesh.ops.scale(tmp, vec=s, verts=tmp.verts)
    if smusso:
        bmesh.ops.bevel(tmp, geom=list(tmp.edges), offset=smusso, segments=1, affect="EDGES")
    m = Matrix.Translation(Vector(c)) @ Matrix.Rotation(rot, 4, "Z")
    bmesh.ops.transform(tmp, matrix=m, verts=tmp.verts)
    unisci(tmp, mat)


def tubo(a, c, r, mat, seg=14):
    a, c = Vector(a), Vector(c)
    tmp = bmesh.new()
    d = (c - a)
    res = bmesh.ops.create_cone(tmp, cap_ends=True, segments=seg, radius1=r, radius2=r, depth=d.length)
    q = d.normalized().to_track_quat("Z", "Y")
    bmesh.ops.transform(tmp, matrix=Matrix.Translation((a + c) / 2) @ q.to_matrix().to_4x4(), verts=tmp.verts)
    unisci(tmp, mat)


COLL = []   # scatole di collisione della ricetta: (centro, misure)


def solido(c, s):
    COLL.append((c, s))


# ---------------------------------------------------------------- ricette
def idrovora():
    """Idrovora della bonifica (anni Trenta): sala delle pompe in mattoni intonacati, finestroni alti con inferriate, cornicione
    di cemento a spigolo vivo, cabina elettrica, piazzale di cemento davanti alla serranda, tre condotte arrugginite che scendono
    in una vasca bassa d'acqua verde e un canale che porta via l'acqua di lato. Le pompe girano al contrario (storia.md)."""
    L, P, H, z0 = 6.8, 5.0, 6.4, 0.5
    box((0, 0, z0 / 2), (L + 0.5, P + 0.5, z0), "pbr_cemento")                       # basamento
    box((0, 0, z0 + H / 2), (L, P, H), "pbr_intonaco")                                # sala delle pompe
    solido((0, 0, (z0 + H) / 2), (L + 0.5, P + 0.5, z0 + H))
    box((0, 0, z0 + H + 0.16), (L + 0.36, P + 0.36, 0.32), "pbr_cemento")              # cornicione (spigolo vivo)
    box((0, 0, z0 + H - 0.004), (L + 0.36, P + 0.36, 0.01), "ombra")                     # intradosso del cornicione
    box((0, 0, z0 + H + 0.5), (L + 0.1, P + 0.1, 0.4), "pbr_intonaco")               # parapetto
    box((0, 0, z0 + H + 0.71), (L + 0.16, P + 0.16, 0.04), "pbr_cemento")              # copertina e tetto piano
    box((0, 0, z0 + 0.25), (L + 0.12, P + 0.12, 0.5), "pbr_cemento")                  # zoccolo
    # piazzale di cemento davanti alla serranda (il terreno di Bella Farnia è piano)
    box((0.3, -P / 2 - 2.5, 0.03), (9.0, 4.5, 0.06), "pbr_cemento")
    # finestroni sui lati lunghi (Y) e sul retro: vetri scuri incassati, davanzale e architrave di cemento, inferriata di cinque sbarre
    for s in (-1, 1):
        for k in range(3):
            x = -L / 2 + L * (k + 0.5) / 3
            y = s * (P / 2 + 0.01)
            if s < 0 and k == 1:
                continue                                                              # al centro della facciata c'è la porta
            box((x, y, z0 + 3.3), (1.1, 0.04, 3.5), "vetro")
            for zz in (z0 + 1.5, z0 + 5.1):
                box((x, y + s * 0.08, zz), (1.3, 0.2, 0.14), "pbr_cemento")
            for m in range(5):
                box((x - 0.44 + m * 0.22, y + s * 0.09, z0 + 3.3), (0.06, 0.06, 3.46), "pbr_ruggine")
            for zz in (z0 + 2.4, z0 + 4.2):                                           # traversi
                box((x, y + s * 0.09, zz), (1.06, 0.05, 0.07), "pbr_ruggine")
    for k in range(2):                                                                # fianchi: due finestre strette
        for s in (-1, 1):
            x = s * (L / 2 + 0.01)
            y = -P / 4 + k * P / 2
            box((x, y, z0 + 3.0), (0.04, 0.8, 2.2), "vetro")
            box((x + s * 0.08, y, z0 + 1.85), (0.2, 1.1, 0.14), "pbr_cemento")
            for m in range(3):
                box((x + s * 0.07, y - 0.24 + m * 0.24, z0 + 3.0), (0.05, 0.05, 2.16), "pbr_ruggine")
    # porta: serranda di ferro mezza alzata, cornice di cemento, targa senza scritte
    box((0, -P / 2 - 0.03, z0 + 1.6), (2.2, 0.06, 3.2), "pbr_serranda")
    box((0, -P / 2 - 0.02, z0 + 0.35), (2.2, 0.05, 0.7), "vetro")                     # il buio sotto la serranda
    for m in (-1, 1):
        box((m * 1.25, -P / 2 - 0.12, z0 + 1.7), (0.3, 0.26, 3.4), "pbr_cemento")
    box((0, -P / 2 - 0.12, z0 + 3.5), (2.8, 0.26, 0.3), "pbr_cemento")
    box((0, -P / 2 - 0.12, z0 + 3.346), (2.8, 0.26, 0.01), "ombra")
    box((0, -P / 2 - 0.06, z0 + 4.6), (1.6, 0.04, 0.5), "pbr_ruggine")
    box((0, -P / 2 - 0.6, z0 / 2 - 0.05), (2.6, 1.2, z0 - 0.1), "pbr_cemento")      # gradino
    # cabina elettrica sul fianco
    cx = L / 2 + 1.3
    box((cx, 0.6, 2.0), (2.2, 2.2, 4.0), "pbr_intonaco")
    box((cx, 0.6, 4.1), (2.5, 2.5, 0.22), "pbr_cemento")
    box((cx, 0.6, 3.986), (2.5, 2.5, 0.01), "ombra")
    box((cx, 0.6 - 1.11, 1.15), (0.9, 0.05, 2.1), "pbr_serranda")
    solido((cx, 0.6, 2.1), (2.5, 2.5, 4.2))
    for k in range(3):                                                               # isolatori sul tetto della cabina
        tubo((cx - 0.6 + k * 0.6, 0.6, 4.2), (cx - 0.6 + k * 0.6, 0.6, 4.65), 0.07, "pbr_cemento", seg=8)
    # condotte: escono dal retro, piegano e scendono nella vasca
    vy0, vy1 = P / 2 + 1.2, P / 2 + 3.6
    vm = (vy0 + vy1) / 2
    for k in range(3):
        x = -1.9 + k * 1.9
        r = 0.32
        tubo((x, P / 2 - 0.1, 2.1), (x, P / 2 + 1.5, 2.1), r, "pbr_ruggine")
        tubo((x, P / 2 + 1.5, 2.1 + r * 0.6), (x, P / 2 + 2.0, 0.3), r, "pbr_ruggine")
        for yy in (P / 2 + 0.25, P / 2 + 1.2):                                        # flange
            tubo((x, yy, 2.1), (x, yy + 0.08, 2.1), r + 0.08, "pbr_ruggine")
        box((x, P / 2 + 1.0, 0.9), (0.3, 0.3, 1.8), "pbr_cemento")                    # sella di sostegno
    # vasca bassa (bordo a 45 cm): l'acqua verde si vede da chi passa; a ovest si apre nel canale
    xw = -(L / 2 + 0.2)
    box((L / 2 + 0.2, vm, 0.225), (0.3, vy1 - vy0, 0.45), "pbr_cemento")
    for yy in (vy0, vy1):
        box((0, yy, 0.225), (L + 0.7, 0.3, 0.45), "pbr_cemento")
    for yy in (vy0 + 0.325, vy1 - 0.325):                                             # spalle dell'imbocco del canale
        box((xw, yy, 0.225), (0.3, 0.35, 0.45), "pbr_cemento")
    box((0, vm, 0.33), (L + 0.1, vy1 - vy0 - 0.3, 0.02), "acqua")
    solido((0.15, vm, 0.225), (L + 0.4, vy1 - vy0 + 0.3, 0.45))
    # paratoia mezza alzata sull'imbocco, con il telaio e le due viti
    box((xw, vm, 0.85), (0.08, 1.2, 0.8), "pbr_ruggine")
    for yy in (vm - 0.66, vm + 0.66):
        box((xw, yy, 0.95), (0.18, 0.12, 1.9), "pbr_cemento")
        tubo((xw, yy, 1.25), (xw, yy, 2.3), 0.035, "pbr_ruggine", seg=6)
    box((xw, vm, 1.95), (0.22, 1.5, 0.18), "pbr_cemento")
    # canale di scolo verso ovest, tra due cordoli di cemento
    cl = 5.0
    for yy in (vm - 0.85, vm + 0.85):
        box((xw - 0.15 - cl / 2, yy, 0.15), (cl, 0.25, 0.3), "pbr_cemento")
    box((xw - 0.15 - cl / 2, vm, 0.2), (cl, 1.45, 0.02), "acqua")


# ---------------------------------------------------------------- texture dipinte nella ricetta (niente file esterni)
def _h(*a):
    """Rumore di valore deterministico in [0, 1)."""
    x = 0
    for v in a:
        x = (x * 1103515245 + int(v) * 2654435761 + 12345) & 0xFFFFFFFF
    x ^= x >> 13
    x = (x * 1274126177) & 0xFFFFFFFF
    return ((x ^ (x >> 16)) & 0xFFFF) / 65536.0


def rumore(x, y, per=0):
    """Rumore di valore bilineare liscio; per > 0 lo rende periodico in x (la buccia gira attorno all'asse)."""
    xi, yi = math.floor(x), math.floor(y)
    fx, fy = x - xi, y - yi
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    w = (lambda i: i % per) if per else (lambda i: i)
    a, b = _h(w(xi), yi), _h(w(xi + 1), yi)
    c, d = _h(w(xi), yi + 1), _h(w(xi + 1), yi + 1)
    return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy


def fbm(x, y, per=0, ott=3):
    s, a, t = 0.0, 0.5, 0.0
    for k in range(ott):
        s += rumore(x, y, per) * a
        t += a
        x, y, per, a = x * 2, y * 2, per * 2, a * 0.5
    return s / t


def immagine(nome, w, h, pixel):
    """pixel(x, y) -> (r, g, b, a) in sRGB 0..1; riga 0 in basso (convenzione di Blender)."""
    im = bpy.data.images.new(nome, w, h, alpha=True)
    buf = [0.0] * (w * h * 4)
    i = 0
    for y in range(h):
        for x in range(w):
            buf[i:i + 4] = pixel(x, y)
            i += 4
    im.pixels.foreach_set(buf)
    im.update()
    im.pack()
    return im


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(len(a)))


def liscio(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


# atlante delle bucce (512 x 512): u = giro attorno all'asse, v = lungo l'asse dentro la fascia.
# fasce: 0 scura (tipo Sugar Baby), 1 chiara a strisce larghe (tipo Crimson), 2 a strisce strette (allungata),
# 3 marcia; in cima la polpa del frutto spaccato (u = angolo, v = raggio dal centro alla buccia).
FASCE = [(0, 128), (128, 256), (256, 384), (384, 448), (448, 512)]


def _buccia(x, y):
    u = x / 512.0
    for k, (a, b) in enumerate(FASCE):
        if a <= y < b:
            t = (y - a) / (b - a)
            break
    if k == 4:   # polpa: rosso scuro al centro, rosa verso la buccia, anello bianco, verde; semi neri su un anello
        r = t
        n = fbm(u * 24, r * 6, 24)
        rosso = mix((0.48, 0.07, 0.07), (0.62, 0.16, 0.13), n)
        c = mix(rosso, (0.78, 0.55, 0.45), liscio(0.62, 0.8, r))
        c = mix(c, (0.82, 0.83, 0.68), liscio(0.8, 0.86, r))
        c = mix(c, (0.13, 0.2, 0.08), liscio(0.9, 0.95, r))
        sx, sy = u * 40, r * 9
        if 0.3 < r < 0.62 and _h(int(sx), int(sy), 7) > 0.7:
            fx, fy = sx % 1 - 0.5, (sy % 1 - 0.5) * 2.2
            if fx * fx + fy * fy < 0.09:
                c = (0.05, 0.03, 0.02)
        marcio = liscio(0.58, 0.75, fbm(u * 6, r * 3, 6, 2))   # chiazze scure di polpa andata
        c = mix(c, (0.16, 0.06, 0.04), marcio * (1 - liscio(0.85, 0.9, r)))
        return (*c, 1.0)
    # macchia di terra: la faccia che poggia (u ~ 0,75 nella geometria) è giallina
    terra = liscio(0.16, 0.05, abs(u - 0.75)) * liscio(0.05, 0.3, t) * liscio(0.95, 0.7, t)
    wob = (fbm(u * 18, t * 4, 18) - 0.5) * 0.08 + math.sin(t * 7.0 + u * 30) * 0.004
    n = fbm(u * 40, t * 12, 40)
    if k == 0:
        base = mix((0.13, 0.21, 0.09), (0.18, 0.27, 0.12), n)      # scuro ma non nero: nella nebbia diventava un sasso
        s = 0.5 + 0.5 * math.sin((u + wob) * 2 * math.pi * 16)
        c = mix(base, (0.08, 0.14, 0.05), liscio(0.6, 0.9, s) * 0.6)
    elif k == 1:
        base = mix((0.36, 0.45, 0.22), (0.45, 0.53, 0.28), n)
        s = 0.5 + 0.5 * math.sin((u + wob * 1.6) * 2 * math.pi * 14)
        frangia = (fbm(u * 120, t * 30, 120) - 0.5) * 0.35   # bordi seghettati delle strisce
        c = mix(base, mix((0.1, 0.19, 0.07), (0.13, 0.23, 0.09), n), liscio(0.45, 0.55, s + frangia))
    elif k == 2:
        base = mix((0.42, 0.5, 0.28), (0.52, 0.58, 0.34), n)
        s = 0.5 + 0.5 * math.sin((u + wob) * 2 * math.pi * 22)
        rete = liscio(0.55, 0.75, fbm(u * 90, t * 25, 90)) * 0.35
        c = mix(base, (0.12, 0.22, 0.08), max(liscio(0.72, 0.85, s), rete))
    else:      # marcia: verde spento che vira al giallo e al bruno, muffa biancastra a chiazze
        base = mix((0.3, 0.32, 0.14), (0.42, 0.36, 0.16), n)
        s = 0.5 + 0.5 * math.sin((u + wob) * 2 * math.pi * 14)
        c = mix(base, (0.18, 0.2, 0.08), liscio(0.5, 0.6, s) * 0.5)
        m = fbm(u * 10, t * 3, 10)
        c = mix(c, (0.2, 0.13, 0.06), liscio(0.45, 0.62, m))
        c = mix(c, (0.62, 0.6, 0.5), liscio(0.7, 0.78, fbm(u * 30 + 7, t * 8, 30)) * 0.8)
    c = mix(c, (0.62, 0.56, 0.3) if k != 3 else (0.35, 0.25, 0.12), terra * 0.85)
    c = mix(c, (0.3, 0.24, 0.12), liscio(0.94, 1.0, t) * 0.7)   # attacco del picciolo
    return (*c, 1.0)


# atlante delle foglie (512 x 512, 2 x 2 celle): sana scura, sana chiara, ingiallita, secca. Foglia del cocomero:
# tre lobi profondi, ognuno a sua volta lobato, verde grigio opaco con nervature chiare e macchie argentee.
FOGLIE = [((0.2, 0.26, 0.13), (0.27, 0.33, 0.17)), ((0.27, 0.33, 0.17), (0.35, 0.4, 0.22)),
          ((0.38, 0.36, 0.18), (0.45, 0.41, 0.2)), ((0.32, 0.24, 0.13), (0.42, 0.33, 0.18))]
LOBI = [(0.0, 1.0, 0.5), (1.18, 0.74, 0.44), (-1.18, 0.74, 0.44), (2.2, 0.42, 0.38), (-2.2, 0.42, 0.38)]


def _raggio(a):
    """Contorno della foglia: distanza dal centro all'angolo a (0 = verso la punta)."""
    R = 0.0
    for th, L, w in LOBI:
        e = (a - th + math.pi) % (2 * math.pi) - math.pi
        if abs(e) < w:   # lobi arrotondati con seni profondi fino quasi alla nervatura
            x = e / w
            sub = 1.0 - 0.28 * (0.5 - 0.5 * math.cos(x * math.pi * 3.0)) * abs(x) ** 0.5   # lobi secondari tondi sui fianchi
            R = max(R, L * 1.35 * math.sqrt(max(0.0, 1.0 - x * x)) ** 0.8 * sub)
    return max(R, 0.2)


def _foglia(x, y):
    cx, cy = x // 256, y // 256
    k = cy * 2 + cx
    px, py = (x % 256) / 128.0 - 1.0, (y % 256) / 128.0 - 1.0     # -1..1; il picciolo arriva in (0, -0,9)
    dx, dy = px, py + 0.45                                         # centro della foglia
    a = math.atan2(dx, dy)                                          # 0 = verso la punta
    d = math.hypot(dx, dy)
    R = _raggio(a)
    if k == 3:
        R *= 0.85 + 0.15 * rumore(a * 3 + 5, 1)                       # secca: bordi mangiati
    picciolo = abs(px) < 0.035 and -1.0 < py < -0.4
    fuori = d > R * (0.96 + 0.08 * rumore(a * 12, d * 4)) and not picciolo
    c0, c1 = FOGLIE[k]
    if fuori:   # la foglia è un poligono opaco un po' più largo del disegno: fuori dal bordo, il colore del bordo
        return (c0[0] * 0.6, c0[1] * 0.6, c0[2] * 0.55, 0.0)
    n = fbm(px * 5 + k * 13, py * 5, 0, 3)
    c = mix(c0, c1, n)
    # nervature: sugli assi dei lobi
    ven = 0.0
    for th, L, w in LOBI:
        e = (a - th + math.pi) % (2 * math.pi) - math.pi
        ven = max(ven, liscio(0.06, 0.0, abs(e) * d))
    c = mix(c, (0.5, 0.53, 0.38) if k < 2 else (0.6, 0.52, 0.3), ven * 0.45)
    c = mix(c, (0.44, 0.48, 0.38), liscio(0.6, 0.75, fbm(px * 14 + 3, py * 14, 0, 2)) * 0.25 * (k < 2))   # argentato
    c = mix(c, (c[0] * 0.6, c[1] * 0.6, c[2] * 0.5), liscio(R * 0.7, R, d) * 0.5)                  # bordo più scuro
    if k >= 2:   # macchie brune piccole e il bordo bruciato
        c = mix(c, (0.25, 0.16, 0.08), liscio(0.68, 0.74, fbm(px * 11 + 9, py * 11, 0, 2)) * 0.8)
        c = mix(c, (0.22, 0.15, 0.08), liscio(R * 0.75, R, d) * 0.7)
    if picciolo:
        c = (0.25, 0.3, 0.14)
    return (*c, 1.0)


def mat_dipinto(nome, pix, ruvido, alfa=False):
    if nome in bpy.data.materials:
        return bpy.data.materials[nome]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    pb = nt.nodes["Principled BSDF"]
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = immagine(nome, 512, 512, pix)
    nt.links.new(t.outputs["Color"], pb.inputs["Base Color"])
    pb.inputs["Roughness"].default_value = ruvido
    m.use_backface_culling = True
    if alfa:   # alpha a ritaglio: il glTF lo esporta come MASK (nodo Round), Godot come alpha scissor
        r = nt.nodes.new("ShaderNodeMath")
        r.operation = "ROUND"
        nt.links.new(t.outputs["Alpha"], r.inputs[0])
        nt.links.new(r.outputs[0], pb.inputs["Alpha"])
        m.use_backface_culling = False
    return m


def mesh_uv(nome, verts, facce, uvs, mat, chiuso=False):
    """Una variante da vertici, facce (indici) e UV per angolo di faccia (stessa forma di facce)."""
    me = bpy.data.meshes.new(nome)
    b = bmesh.new()
    vv = [b.verts.new(v) for v in verts]
    lay = b.loops.layers.uv.new("UVMap")
    for f, fu in zip(facce, uvs):
        try:
            g = b.faces.new([vv[i] for i in f])
        except ValueError:
            continue
        for l, uv in zip(g.loops, fu):
            l[lay].uv = uv
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=0.0005)
    if chiuso:
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
    b.normal_update()
    b.to_mesh(me)
    b.free()
    me.materials.append(mat)
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    return o


def _frutto(nome, fascia, L, r, schiaccia=1.0, taglio=1.0, seme=0, accascia=0.0):
    """Cocomero sdraiato: asse lungo X (lungo L, raggio r), 14 spicchi e 8 anelli; base appoggiata e un po' schiacciata.
    taglio < 1: il frutto finisce a quella frazione dell'asse e lì c'è la polpa (spaccato). accascia: marcio, il fianco alto cede."""
    rr = random.Random(seme)
    NS, NA = 14, 8
    a0, a1 = FASCE[fascia]
    V, F, U = [], [], []
    tmax = taglio
    def punto(t, j):
        ang = 2 * math.pi * j / NS
        prof = math.sin(math.pi * t) ** 0.62
        rad = r * prof * (1 + (rumore(j * 1.7 + seme, t * 3) - 0.5) * 0.08)
        y, z = math.cos(ang) * rad, math.sin(ang) * rad * schiaccia
        if accascia and z > 0:
            z *= 1 - accascia * (0.6 + 0.4 * rumore(j + seme, t * 4))
        x = (t - 0.5) * L
        return Vector((x, y, z))
    def uv(t, j):
        # z = sin(ang): giù (ang = 3/2 pi) cade a u = 0,75, dove la fascia ha la macchia di terra
        return (j / NS, (a0 + 1 + (b0 - 2) * t) / 512.0)
    b0 = a1 - a0
    righe = [i / NA * tmax for i in range(NA + 1)]
    for i in range(NA):
        t0, t1 = righe[i], righe[i + 1]
        for j in range(NS):
            p = [punto(t0, j), punto(t0, j + 1), punto(t1, j + 1), punto(t1, j)]
            q = [uv(t0, j), uv(t0, j + 1), uv(t1, j + 1), uv(t1, j)]
            if i == 0:        # polo: un triangolo
                p, q = [p[0], p[2], p[3]], [((j + 0.5) / NS, q[0][1]), q[2], q[3]]
            elif t1 >= 0.999 and taglio >= 1.0:
                p, q = [p[0], p[1], p[2]], [q[0], q[1], ((j + 0.5) / NS, q[2][1])]
            base = len(V)
            V.extend(p)
            F.append(list(range(base, base + len(p))))
            U.append(q)
    if taglio < 1.0:          # faccia della polpa: centro un po' scavato, anello intermedio
        pa, pb = FASCE[4]
        c = Vector(((taglio - 0.5) * L - r * 0.12, 0, 0))
        for j in range(NS):
            e0, e1 = punto(taglio, j), punto(taglio, j + 1)
            m0, m1 = c.lerp(e0, 0.6), c.lerp(e1, 0.6)
            m0.x -= r * 0.03; m1.x -= r * 0.03
            vr = lambda f: (pa + 1 + (pb - pa - 2) * f) / 512.0
            for p, q in (([c, m0, m1], [((j + 0.5) / NS, vr(0)), (j / NS, vr(0.6)), ((j + 1) / NS, vr(0.6))]),
                         ([m0, e0, e1, m1], [(j / NS, vr(0.6)), (j / NS, vr(0.97)), ((j + 1) / NS, vr(0.97)), ((j + 1) / NS, vr(0.6))])):
                base = len(V)
                V.extend(p)
                F.append(list(range(base, base + len(p))))
                U.append(q)
    # in piedi sulla base: la faccia giù a terra, appena schiacciata
    zmin = min(v.z for v in V)
    for v in V:
        v.z = max(v.z, zmin + r * 0.1)
    return V, F, U


def cocomeri():
    """Cinque cocomeri dell'Agro Pontino: tondo scuro, tondo a strisce larghe, lungo a strisce strette, uno spaccato
    con la polpa scura e uno marcio che cede. Una sola texture dipinta qui (512 px), budget per variante."""
    m = mat_dipinto("buccia_cocomero", _buccia, 0.5)
    out = []
    for k, (fascia, L, r, sch, tg, acc) in enumerate([(0, 0.27, 0.13, 0.9, 1.0, 0.0), (1, 0.4, 0.17, 0.9, 1.0, 0.0),
                                                       (2, 0.55, 0.15, 0.88, 1.0, 0.0), (1, 0.38, 0.17, 0.92, 0.58, 0.0),
                                                       (3, 0.36, 0.16, 0.75, 1.0, 0.45)]):
        V, F, U = _frutto(f"var{k}", fascia, L, r, sch, tg, 7 + k, acc)
        o = mesh_uv(f"var{k}", V, F, U, m, chiuso=True)
        if tg < 1.0:     # lo spaccato giace con la polpa rivolta in su, di traverso
            o.rotation_euler = (0, math.radians(-62), 0)
        out.append(o)
    return out


# contorno della foglia per il poligono opaco (angolo, raggio relativo): punte e spalle dei lobi, seni profondi
def _contorno():
    ang = []
    for i, (th, L, w) in enumerate(LOBI):
        if i == 0:     # punte arrotondate: due vertici vicini invece di uno (una punta sola faceva la foglia a stella)
            ang += [th - w * 0.65, th - w * 0.2, th + w * 0.2, th + w * 0.65]
        elif i < 3:
            ang += [th - w * 0.2, th + w * 0.2, th + math.copysign(w * 0.62, th)]
        else:
            ang += [th]
    ang += [0.62, -0.62, 1.72, -1.72, math.pi]                     # seni tra i lobi e il dietro, dove entra il picciolo
    pts = []
    for a in ang:
        r = _raggio(a) * (1.06 if _raggio(a) > 0.25 else 1.0)
        pts.append((math.sin(a) * r, -0.45 + math.cos(a) * r))
    return sorted(pts, key=lambda q: math.atan2(q[1] + 0.45, q[0]))


CONTORNO = None


def _foglia_quad(V, F, U, base, fwd, su, size, cella, piega, rr):
    """Una foglia opaca (niente alpha: sull'Iris il ritaglio costava 7 FPS nel campo): poligono lobato a ventaglio
    dal centro rialzato, più il picciolo. base = attacco del picciolo, fwd = verso la punta (orizzontale)."""
    global CONTORNO
    if CONTORNO is None:
        CONTORNO = _contorno()
    lato = fwd.cross(Vector((0, 0, 1))).normalized()
    alza = math.radians(su)
    asse = (fwd * math.cos(alza) + Vector((0, 0, 1)) * math.sin(alza)).normalized()
    nrm = lato.cross(asse).normalized()
    cu, cv = (cella % 2) * 0.5, (cella // 2) * 0.5
    def P(lx, ly, alto=0.0):
        cad = max(0.0, ly - 0.2) ** 2 * 0.35 * (piega > 0.3)          # la foglia secca piega in giù la punta
        return base + lato * lx * size + asse * (ly + 0.9) * size + nrm * (alto - cad) * size
    def T(lx, ly):
        return (cu + (lx + 1) * 0.25, cv + (ly + 1) * 0.25)
    c = P(0, -0.45, piega)
    for i in range(len(CONTORNO)):
        (x0, y0), (x1, y1) = CONTORNO[i], CONTORNO[(i + 1) % len(CONTORNO)]
        b0 = len(V)
        V.extend([c, P(x0, y0), P(x1, y1)])
        F.append([b0, b0 + 1, b0 + 2])
        U.append([T(0, -0.45), T(x0, y0), T(x1, y1)])
    b0 = len(V)   # picciolo
    V.extend([P(-0.04, -0.9), P(0.04, -0.9), P(0.04, -0.6), P(-0.04, -0.6)])
    F.append([b0, b0 + 1, b0 + 2, b0 + 3])
    U.append([T(-0.02, -0.9), T(0.02, -0.9), T(0.02, -0.6), T(-0.02, -0.6)])


def _pianta(seme, tralci, lungo, passo, celle, piega, size):
    rr = random.Random(seme)
    V, F, U = [], [], []
    a0 = rr.uniform(0, math.tau)
    for t in range(tralci):
        ang = a0 + math.tau * t / tralci + rr.uniform(-0.35, 0.35)
        L = lungo * rr.uniform(0.6, 1.0)
        p = Vector((0, 0, 0.03))
        d = Vector((math.cos(ang), math.sin(ang), 0))
        curva = rr.uniform(-0.5, 0.5)
        s = 0.0
        lato = 1
        while s < L:
            st = passo * rr.uniform(0.8, 1.2)
            d = Matrix.Rotation(curva * st + rr.uniform(-0.25, 0.25) * st, 3, "Z") @ d
            q = p + d * st
            q.z = 0.01 + 0.03 * rumore(s * 3 + t, seme)
            # tralcio: nastro largo 1,4 cm appoggiato a terra, colore del picciolo in mezzo alla cella sana
            n = d.cross(Vector((0, 0, 1))).normalized() * 0.007
            b0 = len(V)
            V.extend([p - n, p + n, q + n, q - n])
            F.append([b0, b0 + 1, b0 + 2, b0 + 3])
            U.append([(0.248, 0.03), (0.252, 0.03), (0.252, 0.1), (0.248, 0.1)])
            # foglia al nodo, alternata, rivolta in fuori e verso l'alto
            fd = (Matrix.Rotation(lato * rr.uniform(0.5, 1.1), 3, "Z") @ d)
            sz = size * rr.uniform(0.75, 1.15) * (1.0 - 0.35 * s / L)
            _foglia_quad(V, F, U, q.copy(), fd, rr.uniform(25, 60), sz, rr.choice(celle), piega * rr.uniform(0.6, 1.3), rr)
            if rr.random() < 0.15:   # a volte due foglie allo stesso nodo
                fd2 = Matrix.Rotation(-lato * rr.uniform(0.6, 1.2), 3, "Z") @ d
                _foglia_quad(V, F, U, q.copy(), fd2, rr.uniform(20, 50), sz * 0.85, rr.choice(celle), piega, rr)
            lato = -lato
            p = q
            s += st
    for k in range(4):   # foglie al colletto, più alte
        fd = Vector((math.cos(a0 + k * 1.57), math.sin(a0 + k * 1.57), 0))
        _foglia_quad(V, F, U, Vector((0, 0, 0.02)), fd, rr.uniform(45, 70), size * 1.15, celle[0], piega, rr)
    return V, F, U


def piante_cocomero():
    """Piante di cocomero sdraiate nel solco: tralci che strisciano a terra con foglie lobate opache a ventaglio (texture dipinta qui).
    Tre varianti: rigogliosa, media un po' ingiallita, sofferente (gialla e secca, foglie accartocciate)."""
    m = mat_dipinto("foglie_cocomero", _foglia, 0.85)
    m.use_backface_culling = False
    out = []
    for k, (tr, lg, ps, ce, pg, sz) in enumerate([(5, 1.4, 0.3, [0, 1, 0, 1, 2], 0.22, 0.3), (5, 1.2, 0.27, [1, 0, 2, 1], 0.25, 0.27),
                                                   (4, 1.0, 0.27, [2, 3, 3, 2, 1], 0.45, 0.23)]):
        V, F, U = _pianta(31 + k, tr, lg, ps, ce, pg, sz)
        out.append(mesh_uv(f"var{k}", V, F, U, m))
    return out


# ---------------------------------------------------------------- eucalipti (M2.1): Eucalyptus camaldulensis dei frangivento della bonifica
# Una superficie di legno (corteccia CC0 bark_bluegum, u attorno al ramo, v = metri / 1,6) e una di foglie su piani
# con alpha a ritaglio (texture dipinta qui, u spostato di +2: nel gioco un solo materiale sceglie la texture dall'UV).
def _tela_foglie():
    """Atlante 512 px, 2 x 2 celle: rametti pendenti di foglie lanceolate verde-grigio oliva (mai verde acceso, ART_BIBLE 3).
    Celle 0-1 sane, 2 più fitta e scura, 3 rada con foglie secche. Fuori dalle foglie il colore medio con alfa 0 (niente aloni nei mipmap)."""
    W = 512
    bg = (0.36, 0.39, 0.31)
    buf = [0.0] * (W * W * 4)
    for i in range(W * W):
        buf[i * 4:i * 4 + 3] = bg
    rr = random.Random(23)

    def put(x, y, c, cx, cy):
        if cx + 2 <= x < cx + 254 and cy + 2 <= y < cy + 254:
            j = (y * W + x) * 4
            buf[j:j + 4] = (c[0], c[1], c[2], 1.0)

    def segmento(x0, y0, x1, y1, sp0, sp1, col, cx, cy):
        L = max(1, int(math.hypot(x1 - x0, y1 - y0)))
        for s in range(L + 1):
            t = s / L
            x, y, r = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, sp0 + (sp1 - sp0) * t
            for yy in range(int(y - r - 1), int(y + r + 2)):
                for xx in range(int(x - r - 1), int(x + r + 2)):
                    if (xx + 0.5 - x) ** 2 + (yy + 0.5 - y) ** 2 <= r * r:
                        put(xx, yy, col, cx, cy)

    def foglia(bx, by, ang, L, Wd, curva, col, cx, cy):
        dx, dy = math.cos(ang), math.sin(ang)
        nx, ny = -dy, dx
        ex = abs(curva) * L + Wd
        xs, ys = (bx, bx + dx * L), (by, by + dy * L)
        for y in range(int(min(ys) - ex - 2), int(max(ys) + ex + 2)):
            for x in range(int(min(xs) - ex - 2), int(max(xs) + ex + 2)):
                px, py = x + 0.5 - bx, y + 0.5 - by
                s = (px * dx + py * dy) / L
                if s < 0.0 or s > 1.0:
                    continue
                lat = px * nx + py * ny - curva * L * s * s
                if s < 0.08:
                    hw = 0.9                                    # picciolo
                elif s < 0.32:
                    hw = Wd * 0.5 * ((s - 0.08) / 0.24) ** 0.55
                else:
                    hw = Wd * 0.5 * ((1.0 - s) / 0.68) ** 0.85  # punta lunga e sottile
                if abs(lat) > hw:
                    continue
                c = col
                if s >= 0.08:
                    k = 1.08 if lat > 0 else 0.9                # la foglia è piegata sulla nervatura
                    k *= 0.88 + 0.22 * s
                    k *= 0.92 + 0.16 * _h(x, y, 7)
                    if abs(lat) < 0.7:
                        k *= 1.15                               # nervatura chiara
                    if abs(lat) > hw - 1.0:
                        k *= 0.82                               # bordo
                    c = (col[0] * k, col[1] * k, col[2] * k)
                else:
                    c = (0.42, 0.26, 0.18)                      # picciolo rossiccio
                put(x, y, c, cx, cy)

    sane = [(0.40, 0.45, 0.35), (0.35, 0.40, 0.31), (0.46, 0.49, 0.39), (0.31, 0.36, 0.28), (0.43, 0.45, 0.33)]
    secche = [(0.55, 0.45, 0.29), (0.48, 0.36, 0.22), (0.6, 0.53, 0.36)]
    for cell in range(4):
        cx, cy = (cell % 2) * 256, (cell // 2) * 256
        n = {0: 30, 1: 26, 2: 38, 3: 17}[cell]
        # rametto: dall'alto della cella (y alta) in giù, un po' curvo, con due rametti laterali
        x0 = cx + 128 + rr.uniform(-25, 25)
        punti = [(x0, cy + 252)]
        for k in range(1, 6):
            punti.append((x0 + rr.uniform(-18, 18) + k * rr.uniform(-6, 6), cy + 252 - k * 40))
        rami = [punti]
        for k in (1, 3):
            sx, sy = punti[k]
            d = rr.choice((-1, 1))
            rami.append([(sx, sy), (sx + d * 40, sy - 35), (sx + d * 70, sy - 85)])
        for rm in rami:
            for a, b in zip(rm, rm[1:]):
                segmento(a[0], a[1], b[0], b[1], 2.2 if rm is punti else 1.5, 1.2, (0.38, 0.27, 0.2), cx, cy)
        for i in range(n):
            rm = rr.choice(rami)
            j = rr.randrange(len(rm) - 1)
            t = rr.random()
            bx = rm[j][0] + (rm[j + 1][0] - rm[j][0]) * t
            by = rm[j][1] + (rm[j + 1][1] - rm[j][1]) * t
            ang = -math.pi / 2 + rr.choice((-1, 1)) * rr.uniform(0.15, 0.95)   # pendenti
            L = rr.uniform(48, 82) * (0.85 if cell == 2 else 1.0)
            col = rr.choice(secche) if (cell == 3 and rr.random() < 0.45) or rr.random() < 0.04 else rr.choice(sane)
            if cell == 2:
                col = tuple(c * 0.88 for c in col)
            foglia(bx, by, ang, L, rr.uniform(10, 15), rr.uniform(-0.18, 0.18), col, cx, cy)
    im = bpy.data.images.new("foglie_eucalipto", W, W, alpha=True)
    im.pixels.foreach_set(buf)
    im.update()
    im.pack()
    return im


def _mat_foglie_eucalipto():
    if "foglie_eucalipto" in bpy.data.materials:
        return bpy.data.materials["foglie_eucalipto"]
    m = bpy.data.materials.new("foglie_eucalipto")
    m.use_nodes = True
    nt = m.node_tree
    pb = nt.nodes["Principled BSDF"]
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = _tela_foglie()
    nt.links.new(t.outputs["Color"], pb.inputs["Base Color"])
    r = nt.nodes.new("ShaderNodeMath")
    r.operation = "ROUND"
    nt.links.new(t.outputs["Alpha"], r.inputs[0])
    nt.links.new(r.outputs[0], pb.inputs["Alpha"])
    pb.inputs["Roughness"].default_value = 0.85
    m.use_backface_culling = False
    return m


def _tubo_uv(G, punti, raggi, lati, giro):
    """Tubo lungo una polilinea (materiale 0): anelli con la cucitura doppia per l'UV, v in metri / 1,6."""
    V, F, U, M = G
    anelli, v, pn = [], 0.0, None
    for i, p in enumerate(punti):
        t = (punti[min(i + 1, len(punti) - 1)] - punti[max(i - 1, 0)]).normalized()
        if pn is None:
            a = Vector((1, 0, 0)) if abs(t.z) > 0.9 else Vector((0, 0, 1))
            n = t.cross(a).normalized()
        else:
            n = (pn - t * pn.dot(t)).normalized()
        b = t.cross(n)
        pn = n
        if i:
            v += (p - punti[i - 1]).length / 1.6
        b0 = len(V)
        for k in range(lati + 1):
            an = math.tau * k / lati
            V.append(p + (n * math.cos(an) + b * math.sin(an)) * raggi[i])
        anelli.append((b0, v))
    for (b0, va), (b1, vb) in zip(anelli, anelli[1:]):
        for k in range(lati):
            F.append([b0 + k, b0 + k + 1, b1 + k + 1, b1 + k])
            U.append([(giro * k / lati, va), (giro * (k + 1) / lati, va), (giro * (k + 1) / lati, vb), (giro * k / lati, vb)])
            M.append(0)


def _carta(G, a, fuori, lungo, largo, inclina, cella, rr):
    """Un piano di foglie appeso al punto a: pende verso il basso, inclinato in fuori di `inclina` radianti (materiale 1)."""
    V, F, U, M = G
    fuori = Vector((fuori.x, fuori.y, 0)).normalized() if Vector((fuori.x, fuori.y, 0)).length > 1e-4 else Vector((1, 0, 0))
    giu = (Vector((0, 0, -1)) * math.cos(inclina) + fuori * math.sin(inclina)).normalized()
    lato = Matrix.Rotation(rr.uniform(-0.6, 0.6), 3, "Z") @ fuori.cross(Vector((0, 0, 1))).normalized()
    a = a + Vector((0, 0, lungo * 0.15))
    b0 = len(V)
    V.extend([a - lato * largo * 0.5, a + lato * largo * 0.5, a + lato * largo * 0.5 + giu * lungo, a - lato * largo * 0.5 + giu * lungo])
    cu, cv = 2.0 + (cella % 2) * 0.5, (cella // 2) * 0.5
    F.append([b0, b0 + 1, b0 + 2, b0 + 3])
    U.append([(cu + 0.01, cv + 0.49), (cu + 0.49, cv + 0.49), (cu + 0.49, cv + 0.01), (cu + 0.01, cv + 0.01)])
    M.append(1)


def _ramo_punti(o, d, L, su, piega, n, rr):
    """Punti di un ramo: parte verso d inclinato di `su` sull'orizzontale e a metà piega in giù (punte pendenti)."""
    pts = [o]
    p = o.copy()
    dirz = su
    for k in range(n):
        dirz -= piega / n
        dv = Vector((d.x * math.cos(dirz), d.y * math.cos(dirz), math.sin(dirz)))
        dv = (Matrix.Rotation(rr.uniform(-0.25, 0.25), 3, "Z") @ dv).normalized()
        p = p + dv * (L / n)
        pts.append(p)
    return pts


def _eucalipto(seme, H, r0, rami, carte, forcella=False, secchi=0, lontano=False):
    rr = random.Random(seme)
    G = ([], [], [], [])
    # tronco: un po' storto, piede allargato, si assottiglia fino alla cima
    ns = 4 if lontano else 10
    fase, amp, curva = rr.uniform(0, math.tau), rr.uniform(0.12, 0.3), Vector((rr.uniform(-1, 1), rr.uniform(-1, 1), 0)).normalized() * rr.uniform(0.4, 1.0)
    tr, rg = [], []
    alto = H * (0.62 if forcella else 0.9)
    for i in range(ns + 1):
        s = i / ns
        z = alto * s
        off = curva * s * s + Vector((math.sin(s * 5 + fase), math.cos(s * 4 + fase), 0)) * amp * s
        tr.append(Vector((off.x, off.y, z)))
        rg.append(r0 * (1.0 + 0.55 * max(0.0, 1.0 - z / 0.9) ** 2) * (1.0 - 0.62 * s))
    _tubo_uv(G, tr, rg, 5 if lontano else 8, 1.0)
    capi = [(tr[-1], rg[-1], Vector((curva.x, curva.y, 0)) + Vector((0.01, 0, 0)))]
    if forcella:   # due fusti dalla forcella, come i vecchi eucalipti dei frangivento
        capi = []
        for k in range(2):
            d = Vector((math.cos(fase + k * math.pi), math.sin(fase + k * math.pi), 0))
            p = _ramo_punti(tr[-1], d, H * 0.4, math.radians(72), 0.35, 3 if lontano else 5, rr)
            _tubo_uv(G, p, [rg[-1] * (0.85 - 0.6 * j / (len(p) - 1)) for j in range(len(p))], 5 if lontano else 7, 1.0)
            capi.append((p[-1], rg[-1] * 0.25, d))
    # rami principali: dalla metà alta, salgono e poi pendono; due rametti ciascuno
    cime = []
    for i in range(rami):
        s = rr.uniform(0.42, 0.95)
        if forcella and s > 0.85:
            s = 0.85
        j = min(len(tr) - 2, int(s * ns))
        o = tr[j].lerp(tr[j + 1], s * ns - j)
        if forcella and rr.random() < 0.5:
            cp = capi[i % 2]
            o = o.lerp(cp[0], rr.uniform(0.3, 0.8))
        an = fase + i * 2.39996 + rr.uniform(-0.4, 0.4)
        d = Vector((math.cos(an), math.sin(an), 0))
        L = H * rr.uniform(0.17, 0.28) * (1.15 - 0.4 * s)
        p = _ramo_punti(o, d, L, math.radians(rr.uniform(35, 62)), rr.uniform(0.5, 1.0), 2 if lontano else 4, rr)
        rb = r0 * rr.uniform(0.28, 0.4) * (1.1 - 0.5 * s)
        secco = i < secchi
        if not lontano:
            _tubo_uv(G, p, [rb * (1.0 - 0.8 * k / (len(p) - 1)) for k in range(len(p))], 5, 0.5)
            for k in range(2):
                q = p[rr.randint(1, len(p) - 2)]
                d2 = Matrix.Rotation(rr.choice((-1, 1)) * rr.uniform(0.5, 1.1), 3, "Z") @ d
                p2 = _ramo_punti(q, d2, L * rr.uniform(0.35, 0.55), math.radians(rr.uniform(20, 45)), 0.8, 2, rr)
                _tubo_uv(G, p2, [rb * 0.45, rb * 0.3, rb * 0.12], 4, 0.4)
                if not secco:
                    cime.append((p2[-1], d2, 0.8))
        if not secco:
            cime.append((p[-1], d, 1.0))
            cime.append((p[len(p) // 2], d, 0.6))
    for c in capi:
        cime.append((c[0], c[2], 1.0))
    # foglie: grappoli di piani pendenti attorno alle cime, i più grandi in fuori; la chioma resta rada
    pesi = sum(w for _, _, w in cime)
    for (c, d, w) in cime:
        m = max(1, round(carte * w / pesi))
        for k in range(m):
            off = Vector((rr.gauss(0, 1), rr.gauss(0, 1), rr.gauss(0, 0.7))) * (H * 0.045 * (1.6 if lontano else 1.0))
            fuori = d + Vector((off.x, off.y, 0)) * 0.6
            sz = (rr.uniform(1.0, 1.5) if not lontano else rr.uniform(2.6, 3.4)) * (H / 18.0) ** 0.5
            _carta(G, c + off, fuori, sz * 1.1, sz, rr.uniform(0.15, 0.6), rr.choice((0, 0, 1, 1, 2, 2, 3)), rr)
    return G


def _oggetto_eucalipto(nome, G, mats):
    V, F, U, M = G
    me = bpy.data.meshes.new(nome)
    b = bmesh.new()
    vv = [b.verts.new(v) for v in V]
    lay = b.loops.layers.uv.new("UVMap")
    for f, fu, mi in zip(F, U, M):
        try:
            g = b.faces.new([vv[i] for i in f])
        except ValueError:
            continue
        g.material_index = mi
        for l, uv in zip(g.loops, fu):
            l[lay].uv = uv
    b.normal_update()
    b.to_mesh(me)
    b.free()
    for m in mats:
        me.materials.append(m)
    o = bpy.data.objects.new(nome, me)
    o["origine_al_piede"] = 1   # costruisci_varianti non la ricentra: il piede del tronco resta in (0, 0)
    bpy.context.collection.objects.link(o)
    return o


def eucalipto():
    """Eucalipti dei frangivento (Eucalyptus camaldulensis): tronco alto e un po' storto, corteccia CC0 bark_bluegum,
    rami che salgono e pendono in punta, chioma rada di foglie pendenti su piani. var0 dritto, var1 a forcella,
    var2 più basso e storto con due rami secchi; var3 è la versione lontana (oltre ~120 m: tronco a 5 lati e pochi piani grandi)."""
    corteccia = materiale("pbr_corteccia")
    for n in corteccia.node_tree.nodes:   # nel GLB basta una miniatura: il gioco usa godot/assets/textures/bark_bluegum_*
        if n.type == "TEX_IMAGE" and n.image and n.image.size[0] > 256:
            n.image.scale(256, 256)
    mats = [corteccia, _mat_foglie_eucalipto()]
    out = []
    for k, args in enumerate([dict(seme=41, H=19.0, r0=0.34, rami=7, carte=520),
                              dict(seme=42, H=21.0, r0=0.38, rami=8, carte=560, forcella=True),
                              dict(seme=43, H=16.0, r0=0.3, rami=6, carte=430, secchi=2),
                              dict(seme=41, H=19.0, r0=0.34, rami=7, carte=34, lontano=True)]):
        out.append(_oggetto_eucalipto(f"var{k}", _eucalipto(**args), mats))
    return out


# ---------------------------------------------------------------- moduli delle case di Bella Farnia (M2.1)
# Convenzione: piano del muro y = 0, fuori verso -y (in Godot +z), x lungo il muro, origine al centro in basso
# dell'apertura (finestre e porta) o sulla linea di gronda / di colmo. Le varianti tengono l'origine (origine_fissa).
def box_m(M, s, mat):
    tmp = bmesh.new()
    bmesh.ops.create_cube(tmp, size=1.0)
    bmesh.ops.scale(tmp, vec=s, verts=tmp.verts)
    bmesh.ops.transform(tmp, matrix=M, verts=tmp.verts)
    unisci(tmp, mat)


def quad_m(M, w, h, mat):
    """Un rettangolo w x h nel piano XZ locale (una faccia: in gioco il materiale è a due facce)."""
    tmp = bmesh.new()
    vs = [tmp.verts.new(M @ Vector(p)) for p in ((-w / 2, 0, -h / 2), (w / 2, 0, -h / 2), (w / 2, 0, h / 2), (-w / 2, 0, h / 2))]
    tmp.faces.new(vs)
    unisci(tmp, mat)


def _anta(M, larg, alt):
    """Anta di persiana alla romana: telaio, traverso e lamelle inclinate. M = cerniera, l'anta va verso +x locale."""
    T = Matrix.Translation
    leg = "pbr_persiana"
    for x in (0.03, larg - 0.03):
        box_m(M @ T((x, 0, alt / 2)), (0.06, 0.03, alt), leg)
    for z, hz in ((0.04, 0.08), (alt - 0.04, 0.08), (alt * 0.5, 0.05)):
        box_m(M @ T((larg / 2, 0, z)), (larg - 0.12, 0.03, hz), leg)
    n = 12
    for k in range(n):
        z = 0.08 + (k + 0.5) * (alt - 0.16) / n
        if abs(z - alt * 0.5) < 0.04:
            continue
        quad_m(M @ T((larg / 2, 0, z)) @ Matrix.Rotation(math.radians(40), 4, "X"), larg - 0.12, 0.1, leg)


def _finestra(tipo):
    """Finestra 1,1 x 1,4 m: vetro scuro, telaio a croce, riquadro d'intonaco in rilievo, davanzale, persiane.
    tipo: aperta, chiusa, rotta (un'anta aperta e una storta, mezza staccata)."""
    W, H = 1.1, 1.4
    T = Matrix.Translation
    leg, into = "pbr_persiana", "pbr_intonaco_bianco"
    box((0, -0.012, H / 2), (W - 0.04, 0.004, H - 0.04), "vetro")
    for x in (-W / 2 + 0.03, W / 2 - 0.03, 0.0):
        box((x, -0.03, H / 2), (0.06 if x else 0.05, 0.05, H), leg)
    for z in (0.03, H - 0.03, H * 0.68):
        box((0, -0.03, z), (W, 0.05, 0.06 if z != H * 0.68 else 0.045), leg)
    for x in (-W / 2 - 0.08, W / 2 + 0.08):   # riquadro (mazzette e architrave)
        box((x, -0.015, H / 2 + 0.04), (0.16, 0.03, H + 0.08), into)
    box((0, -0.015, H + 0.16), (W + 0.32, 0.03, 0.16), into)
    box((0, -0.11, -0.03), (W + 0.36, 0.22, 0.06), into, smusso=0.01)   # davanzale
    a = W / 2
    if tipo == "aperta":
        _anta(T((-a - 0.02, -0.05, -0.01)) @ Matrix.Rotation(math.pi, 4, "Z"), a, H + 0.02)
        _anta(T((a + 0.02, -0.05, -0.01)), a, H + 0.02)
    elif tipo == "chiusa":
        _anta(T((-a, -0.075, -0.01)), a, H + 0.02)
        _anta(T((a, -0.075, -0.01)) @ Matrix.Rotation(math.pi, 4, "Z"), a, H + 0.02)
    else:   # rotta: la sinistra aperta, la destra storta fuori dal muro, appesa a un cardine solo
        _anta(T((-a - 0.02, -0.05, -0.01)) @ Matrix.Rotation(math.pi, 4, "Z"), a, H + 0.02)
        _anta(T((a + 0.02, -0.07, -0.09)) @ Matrix.Rotation(math.radians(-62), 4, "Z") @ Matrix.Rotation(math.radians(5), 4, "Y"), a, H + 0.02)


def _porta():
    """Porta d'ingresso 1,0 x 2,2 m a tavole con due traverse, stipiti, riquadro d'intonaco e gradino di 17 cm."""
    W, H, z0 = 1.0, 2.2, 0.17
    leg, into = "pbr_persiana", "pbr_intonaco_bianco"
    box((0, -0.2, z0 / 2), (W + 0.5, 0.4, z0), into, smusso=0.015)
    rr = random.Random(5)
    n = 5
    for k in range(n):
        x = -W / 2 + (k + 0.5) * W / n
        box((x, -0.03 - rr.uniform(0, 0.006), z0 + H / 2), (W / n - 0.008, 0.04, H), leg)
    for z in (z0 + 0.35, z0 + H - 0.4):
        box((0, -0.06, z), (W - 0.1, 0.025, 0.14), leg)
    for x in (-W / 2 - 0.035, W / 2 + 0.035):
        box((x, -0.04, z0 + H / 2 + 0.035), (0.07, 0.07, H + 0.07), leg)
    box((0, -0.04, z0 + H + 0.035), (W + 0.14, 0.07, 0.07), leg)
    for x in (-W / 2 - 0.16, W / 2 + 0.16):
        box((x, -0.015, z0 + H / 2 + 0.06), (0.18, 0.03, H + 0.12), into)
    box((0, -0.015, z0 + H + 0.2), (W + 0.5, 0.03, 0.2), into)
    box((W / 2 - 0.12, -0.08, z0 + 1.05), (0.03, 0.04, 0.12), leg)   # maniglia


def _colmo():
    """Colmo: 1 m di coppi a canale rovesciati sulla linea di colmo, sovrapposti, sopra un letto di malta."""
    box((0, 0, -0.03), (1.0, 0.2, 0.05), "pbr_intonaco_bianco")
    for k in range(3):
        x0 = -0.5 + k * 0.33
        tmp = bmesh.new()
        segs = 6
        anelli = []
        for e, (x, r) in enumerate(((x0, 0.105), (x0 + 0.42, 0.088))):
            anelli.append([tmp.verts.new((x, math.cos(math.pi * i / segs) * r, -0.025 + math.sin(math.pi * i / segs) * r * 0.9 + 0.012 * e))
                           for i in range(segs + 1)])
        for i in range(segs):
            tmp.faces.new([anelli[0][i], anelli[0][i + 1], anelli[1][i + 1], anelli[1][i]])
        unisci(tmp, "pbr_coppi")


def _cornicione():
    """Cornicione sotto la gronda: tre fasce d'intonaco a gradini (1 m, origine sulla linea di gronda)."""
    for y, z, s in ((-0.04, -0.29, (1.0, 0.08, 0.1)), (-0.075, -0.18, (1.0, 0.15, 0.12)), (-0.12, -0.06, (1.0, 0.24, 0.12))):
        box((0, y, z), s, "pbr_intonaco_bianco")


def _variante_moduli(fn, *a):
    BM.clear()
    COLL.clear()
    fn(*a)
    obs = crea_oggetti()
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o["origine_fissa"] = 1
    return o


def _miniature():
    """Nel GLB bastano miniature: il gioco usa le texture 1k di godot/assets/textures."""
    for im in bpy.data.images:
        if im.size[0] > 256:
            im.scale(256, 256)


def finestra_casa():
    """Finestre e porta delle case di Bella Farnia: var0 persiane aperte, var1 chiuse, var2 rotta, var3 porta."""
    out = [_variante_moduli(_finestra, t) for t in ("aperta", "chiusa", "rotta")] + [_variante_moduli(_porta)]
    _miniature()
    return out


def gronda_casa():
    """Moduli del tetto: var0 colmo di coppi (1 m), var1 cornicione (1 m)."""
    out = [_variante_moduli(_colmo), _variante_moduli(_cornicione)]
    _miniature()
    return out


def crea_oggetti():
    obs = []
    for mat, (b, _) in BM.items():
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=0.002)   # pezzi che si toccano: vertici saldati, niente fessure
        me = bpy.data.meshes.new(mat)
        b.to_mesh(me)
        b.free()
        me.materials.append(materiale(mat))
        o = bpy.data.objects.new(mat, me)
        bpy.context.collection.objects.link(o)
        obs.append(o)
    for i, (c, s) in enumerate(COLL):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=c)
        o = bpy.context.object
        o.scale = s
        o.name = f"blocco{i}-colonly"
    return obs


# ---------------------------------------------------------------- passi comuni
def triangoli(obs):
    dg = bpy.context.evaluated_depsgraph_get()
    t = 0
    for o in obs:
        me = o.evaluated_get(dg).to_mesh()
        t += sum(len(p.vertices) - 2 for p in me.polygons)
        o.evaluated_get(dg).to_mesh_clear()
    return t


def attiva(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def rifinisci(obs, out, prev, ident, budget, altezza=None):
    obs = [o for o in obs if o.type == "MESH" and not o.name.endswith(("-colonly", "-convcolonly"))]
    for o in obs:                                   # trasformazioni applicate
        attiva(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    lo = Vector([min((o.matrix_world @ Vector(c))[i] for o in obs for c in o.bound_box) for i in range(3)])
    hi = Vector([max((o.matrix_world @ Vector(c))[i] for o in obs for c in o.bound_box) for i in range(3)])
    k = (altezza / (hi.z - lo.z)) if altezza else 1.0
    sposta = Vector((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z))
    for o in bpy.data.objects:                      # anche le collisioni seguono
        if o.type == "MESH":
            o.location = (o.location + sposta) * k
            o.scale *= k
            attiva(o)
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    t0 = triangoli(obs)
    if t0 > budget:                                 # ottimizzazione geometrica
        for o in obs:
            md = o.modifiers.new("riduci", "DECIMATE")
            md.ratio = budget / t0 * 0.97
            attiva(o)
            bpy.ops.object.modifier_apply(modifier="riduci")
    t1 = triangoli(obs)
    for o in obs:                                   # UV se mancano
        if not o.data.uv_layers:
            attiva(o)
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.smart_project(angle_limit=math.radians(66))
            bpy.ops.object.mode_set(mode="OBJECT")
    coll = [o for o in bpy.data.objects if o.name.endswith(("-colonly", "-convcolonly"))]
    if not coll and os.environ.get("PAPYRUS_SENZA_COLLISIONE") != "1":   # collisione: involucro convesso semplificato
        tmp = bmesh.new()
        for o in obs:
            for v in o.data.vertices:
                tmp.verts.new(o.matrix_world @ v.co)
        bmesh.ops.convex_hull(tmp, input=tmp.verts)
        bmesh.ops.dissolve_limit(tmp, angle_limit=math.radians(8), verts=tmp.verts, edges=tmp.edges)
        me = bpy.data.meshes.new("coll")
        tmp.to_mesh(me)
        o = bpy.data.objects.new(f"{ident}-convcolonly", me)
        bpy.context.collection.objects.link(o)
        coll = [o]
    lod = []                                        # stima dei LOD (quelli veri li fa Godot all'importazione)
    for r in (0.5, 0.2):
        for o in obs:
            o.modifiers.new("lod", "DECIMATE").ratio = r
        lod.append(triangoli(obs))
        for o in obs:
            o.modifiers.remove(o.modifiers["lod"])
    for o in obs:
        attiva(o)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs + coll:
        o.select_set(True)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    riduci_texture()
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_normals=True, export_texcoords=True,
                              export_materials="EXPORT", export_image_format="JPEG", export_jpeg_quality=88, export_yup=True, export_apply=True)
    for o in coll:
        o.hide_render = True
    anteprima(obs, prev)
    print("FATTO", ident, t1, "triangoli (da", t0, ") lod", *lod, "collisioni", len(coll))


def anteprima(obs, prev):
    """Tre viste (davanti, tre quarti, retro) affiancate in un PNG: Cycles su CPU, luce neutra."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 16
    sc.world = sc.world or bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.45, .47, .5, 1)
    bpy.ops.mesh.primitive_plane_add(size=60)
    t = bpy.data.materials.new("terra")
    t.use_nodes = True
    t.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.14, .13, .1, 1)
    bpy.context.object.data.materials.append(t)
    bpy.ops.object.light_add(type="SUN", rotation=(.8, .25, .6))
    bpy.context.object.data.energy = 3.2
    lo = Vector([min((o.matrix_world @ Vector(c))[i] for o in obs for c in o.bound_box) for i in range(3)])
    hi = Vector([max((o.matrix_world @ Vector(c))[i] for o in obs for c in o.bound_box) for i in range(3)])
    ctr, d = (lo + hi) / 2, (hi - lo).length
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = 420, 340
    parti = []
    for i, off in enumerate([(0, -1.35, .3), (.85, -1.05, .45), (-.8, 1.0, .55)]):
        cam.location = ctr + Vector(off) * d
        cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
        p = prev.replace(".png", f"_{i}.png")
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        parti.append(p)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *sum([["-i", p] for p in parti], []), "-filter_complex", "hstack=inputs=3", prev], check=True)
    for p in parti:
        os.remove(p)


def importa(src, out, prev, ident, budget, altezza=None):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    est = src.lower().rsplit(".", 1)[1]
    if est in ("gltf", "glb"):
        bpy.ops.import_scene.gltf(filepath=src)
    elif est == "obj":
        bpy.ops.wm.obj_import(filepath=src)
    elif est == "fbx":
        bpy.ops.import_scene.fbx(filepath=src)
    else:
        raise RuntimeError("formato non gestito: " + est)
    log("importati", len(bpy.data.objects), "oggetti da", os.path.basename(src))
    if os.environ.get("PAPYRUS_VARIANTI") == "1":
        varianti(out, prev, ident, int(budget))
        return
    rifinisci(list(bpy.data.objects), out, prev, ident, int(budget), float(altezza) if altezza else None)


def varianti(out, prev, ident, budget):
    """Pacchetti di Poly Haven con più varianti affiancate (erbe, fiori): ogni mesh diventa una variante centrata
    nell'origine con la base a terra, ridotta al budget ciascuna, nodi var0..varN. Il gioco le sparge con MultiMesh
    (Props.parti(id)[k]); nessuna collisione: è vegetazione da attraversare."""
    obs = [o for o in bpy.data.objects if o.type == "MESH"]
    for k, o in enumerate(sorted(obs, key=lambda o: o.name)):
        o.parent = None
        attiva(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        lo = Vector([min(v.co[i] for v in o.data.vertices) for i in range(3)])
        hi = Vector([max(v.co[i] for v in o.data.vertices) for i in range(3)])
        o.data.transform(Matrix.Translation(Vector((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z))))
        t0 = triangoli([o])
        if t0 > budget:
            md = o.modifiers.new("riduci", "DECIMATE")
            md.ratio = budget / t0 * 0.97
            bpy.ops.object.modifier_apply(modifier="riduci")
        o.name = f"var{k}"
        o.data.name = f"var{k}"
    for o in [o for o in bpy.data.objects if o.type != "MESH"]:
        bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    riduci_texture()
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_normals=True, export_texcoords=True,
                              export_materials="EXPORT", export_image_format="JPEG", export_jpeg_quality=88, export_yup=True, export_apply=True)
    # anteprima: le varianti in fila, solo per guardarle
    for k, o in enumerate(obs):
        o.location.x = (k - len(obs) / 2) * 0.6
    anteprima(obs, prev)
    print("FATTO", ident, sum(triangoli([o]) for o in obs), "triangoli in", len(obs), "varianti, max", max(triangoli([o]) for o in obs), "lod 0 0 collisioni 0")


def costruisci(ricetta, out, prev, ident, budget):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    if os.environ.get("PAPYRUS_VARIANTI") == "1":
        costruisci_varianti(globals()[ricetta](), out, prev, ident, int(budget))
        return
    globals()[ricetta]()
    rifinisci(crea_oggetti(), out, prev, ident, int(budget))


def costruisci_varianti(obs, out, prev, ident, budget):
    """Ricette a varianti (cocomeri, piante): ogni oggetto restituito diventa varK, base a terra e centrato nell'origine,
    nessuna collisione; un materiale con texture dipinta nella ricetta (PNG con alfa). Il gioco le sparge con MultiMesh."""
    for k, o in enumerate(obs):
        attiva(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        lo = Vector([min(v.co[i] for v in o.data.vertices) for i in range(3)])
        hi = Vector([max(v.co[i] for v in o.data.vertices) for i in range(3)])
        if o.get("origine_fissa"):      # moduli delle case: l'origine è sul piano del muro, non si sposta
            pass
        elif o.get("origine_al_piede"):   # alberi: il piede del tronco resta nell'origine (la chioma non è simmetrica)
            o.data.transform(Matrix.Translation(Vector((0, 0, -lo.z))))
        else:
            o.data.transform(Matrix.Translation(Vector((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z))))
        t0 = triangoli([o])
        if t0 > budget:
            raise RuntimeError(f"var{k}: {t0} triangoli oltre il budget {budget}")
        o.name = o.data.name = f"var{k}"
        attiva(o)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_normals=True, export_texcoords=True,
                              export_materials="EXPORT", export_image_format="AUTO", export_yup=True, export_apply=True)
    x = 0.0
    for o in obs:   # anteprima: in fila
        w = o.dimensions.x
        o.location.x = x + w / 2
        x += w + 0.15
    anteprima(obs, prev)
    tt = [triangoli([o]) for o in obs]
    print("FATTO", ident, sum(tt), "triangoli in", len(obs), "varianti, max", max(tt), "lod 0 0 collisioni 0")


a = sys.argv[sys.argv.index("--") + 1:]
{"importa": importa, "costruisci": costruisci}[a[0]](*a[1:])
