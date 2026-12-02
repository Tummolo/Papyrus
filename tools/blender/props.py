# Papyrus — ricette procedurali degli oggetti di scena (Asset Factory).
#   blender -b --factory-startup --python tools/blender/props.py -- RICETTA uscita.glb anteprima.png
# Z in alto, davanti = -Y (in Godot: davanti = +Z). Colore e occlusione cotti nei vertici: niente texture da caricare.
# Materiali per nome: opaco, metallo, luce, vetro (godot/scripts/props.gd li traduce).
import bpy, bmesh, math, random, sys
from mathutils import Vector, Matrix, noise

R = random.Random(7)
BM = {}


def bm_di(mat):
    if mat not in BM:
        b = bmesh.new()
        BM[mat] = (b, b.verts.layers.float_color.new("Col"))
    return BM[mat]


def tinta(v, col, var=0.18, sporco=0.35, base_z=None):
    n = noise.noise(v * 3.1) * 0.6 + noise.noise(v * 17.0) * 0.4
    k = 1.0 + n * var
    c = [max(0.0, x * k) for x in col]
    if base_z is not None:                      # fango e umidità che salgono da terra
        s = max(0.0, 1.0 - (v.z - base_z) / 0.5) * sporco * (0.7 + 0.5 * noise.noise(v * 5.0))
        c = [x * (1 - s) + m * s for x, m in zip(c, (0.07, 0.06, 0.04))]
    return (*[x ** 2.2 for x in c], 1.0)


def tono(col, a, b):
    """Stesso colore, più chiaro o più scuro (un fattore solo: uno per canale darebbe assi arcobaleno)."""
    k = R.uniform(a, b)
    return [c * k for c in col]


def colora(b, lay, verts, col, var, base_z=0.0):
    for v in verts:
        v[lay] = tinta(v.co, col, var, base_z=base_z)


def box(c, s, col, mat="opaco", rot=(0, 0, 0), bevel=0.008, seg=1, var=0.18, div=0, jit=0.0):
    b, lay = bm_di(mat)
    tmp = bmesh.new()
    bmesh.ops.create_cube(tmp, size=1.0)
    bmesh.ops.scale(tmp, vec=s, verts=tmp.verts)
    if div:
        lungo = max(range(3), key=lambda i: s[i])
        es = [e for e in tmp.edges if abs((e.verts[0].co - e.verts[1].co)[lungo]) > s[lungo] * 0.9]
        bmesh.ops.subdivide_edges(tmp, edges=es, cuts=div, use_grid_fill=True)
    if bevel and min(s) > bevel * 2.5:
        bmesh.ops.bevel(tmp, geom=[e for e in tmp.edges if e.calc_face_angle(0) > 0.5], offset=bevel, segments=seg, affect="EDGES")
    m = Matrix.Translation(Vector(c)) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
    for v in tmp.verts:
        v.co = m @ (v.co + Vector((R.uniform(-jit, jit), R.uniform(-jit, jit), R.uniform(-jit, jit))))
    fondi(tmp, b, lay, col, var)


def fondi(tmp, b, lay, col, var):
    mappa = {}
    for v in tmp.verts:
        w = b.verts.new(v.co)
        w[lay] = tinta(w.co, col, var, base_z=0.0)
        mappa[v] = w
    for f in tmp.faces:
        b.faces.new([mappa[v] for v in f.verts])
    tmp.free()


def cil(a, c, r1, r2, col, mat="opaco", seg=12, var=0.18, anelli=1):
    """Cilindro o cono tra due punti."""
    b, lay = bm_di(mat)
    a, c = Vector(a), Vector(c)
    d = (c - a).normalized()
    n = d.cross(Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))).normalized()
    t = d.cross(n)
    tmp = bmesh.new()
    giri = []
    for k in range(anelli + 1):
        f = k / anelli
        r = max(r1 + (r2 - r1) * f, 0.0004)
        giri.append([tmp.verts.new(a.lerp(c, f) + (n * math.cos(i * 2 * math.pi / seg) + t * math.sin(i * 2 * math.pi / seg)) * r) for i in range(seg)])
    for k in range(anelli):
        for i in range(seg):
            tmp.faces.new((giri[k][i], giri[k][(i + 1) % seg], giri[k + 1][(i + 1) % seg], giri[k + 1][i]))
    tmp.faces.new(list(reversed(giri[0])))
    tmp.faces.new(giri[-1])
    bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces)
    fondi(tmp, b, lay, col, var)


def anello(c, r, sp, col, mat="metallo", asse="X", seg=24, sez=6):
    b, lay = bm_di(mat)
    tmp = bmesh.new()
    g = []
    for i in range(seg):
        a = i * 2 * math.pi / seg
        ring = []
        for k in range(sez):
            q = k * 2 * math.pi / sez
            rr = r + math.cos(q) * sp
            p = (math.sin(q) * sp, math.cos(a) * rr, math.sin(a) * rr) if asse == "X" else (math.cos(a) * rr, math.sin(q) * sp, math.sin(a) * rr)
            ring.append(tmp.verts.new(Vector(c) + Vector(p)))
        g.append(ring)
    for i in range(seg):
        for k in range(sez):
            tmp.faces.new((g[i][k], g[(i + 1) % seg][k], g[(i + 1) % seg][(k + 1) % sez], g[i][(k + 1) % sez]))
    bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces)
    fondi(tmp, b, lay, col, 0.2)


def coppi(x0, x1, y0, z0, y1, z1, col, passo=0.2):
    """Falda di coppi laziali: file di mezzi tubi sovrapposti da (y0,z0) in gronda a (y1,z1) in colmo."""
    n = max(1, round((x1 - x0) / passo))
    L = math.hypot(y1 - y0, z1 - z0)
    righe = max(1, round(L / 0.56))
    for i in range(n):
        x = x0 + (i + 0.5) * (x1 - x0) / n
        for k in range(righe):
            f0, f1 = k / righe, min(1.0, (k + 1.18) / righe)
            j = R.uniform(-0.012, 0.012)
            c = tono(col, 0.78, 1.15)
            cil((x + j, y0 + (y1 - y0) * f0, z0 + (z1 - z0) * f0 + 0.015), (x + j, y0 + (y1 - y0) * f1, z0 + (z1 - z0) * f1 + 0.04), 0.085, 0.07, c, seg=6, var=0.3)


LEGNO, LEGNO_V, RUGGINE, FERRO, CALCE, COTTO, TUFO = (0.42, 0.33, 0.24), (0.33, 0.3, 0.26), (0.4, 0.2, 0.11), (0.24, 0.24, 0.25), (0.78, 0.74, 0.66), (0.52, 0.27, 0.17), (0.58, 0.5, 0.36)


def rimessa():
    """Rimessa agricola aperta: pali, assi sconnesse, tetto di coppi su travi, banco, attrezzi, sacchi, paglia, lanterna."""
    for x in (-2.45, 0.0, 2.45):
        for y in (-2.0, 2.0):
            if x == 0.0 and y < 0:
                continue
            cil((x, y, 0), (x + R.uniform(-.03, .03), y, 2.75 + (y + 2) * 0.06), 0.1, 0.085, LEGNO_V, seg=8, anelli=4)
    def parete(p0, p1, alt, nasc=0.16):
        d = Vector(p1) - Vector(p0)
        n = int(d.length / nasc)
        for i in range(n):
            if R.random() < 0.05:
                continue                                           # un'asse manca
            q = Vector(p0) + d * ((i + .5) / n)
            h = alt - R.uniform(0, .12)
            box((q.x, q.y, h / 2 + R.uniform(0, .05)), (0.145, 0.028, h), tono((LEGNO_V if R.random() < .7 else LEGNO), .75, 1.12), rot=(0, R.uniform(-.012, .012), math.atan2(d.y, d.x) + R.uniform(-.02, .02)), bevel=0, div=1, jit=.004)
    parete((-2.5, 2.05, 0), (2.5, 2.05, 0), 2.75)
    parete((-2.52, -2.0, 0), (-2.52, 2.0, 0), 2.6)
    parete((2.52, -2.0, 0), (2.52, 2.0, 0), 2.6)
    for z in (0.5, 1.9):
        box((0, 1.98, z), (4.9, .07, .1), LEGNO, div=4)
        for sx in (-1, 1):
            box((sx * 2.46, 0, z), (.07, 4.0, .1), LEGNO, div=4)
    for x in (-2.5, -1.25, 0, 1.25, 2.5):                                        # travi e tetto
        box((x, 0, 2.86), (.1, 4.7, .14), LEGNO, rot=(0.06, 0, 0), div=4)
    for y in (-2.2, -1.1, 0, 1.1, 2.2):
        box((0, y, 2.97 + y * .06), (5.5, .08, .05), LEGNO_V, div=5)
    box((0, .02, 3.0), (5.4, 4.7, .02), LEGNO_V, rot=(0.06, 0, 0), bevel=0, div=4)          # tavolato: senza, il sole passa a righe tra i coppi
    coppi(-2.75, 2.75, -2.35, 2.9, 2.4, 3.18, COTTO, .36)
    # banco da lavoro sul fondo, morsa e ferri
    box((-1.2, 1.6, .86), (1.9, .62, .07), LEGNO, div=3, jit=.003)
    for x in (-2.05, -.35):
        for y in (1.38, 1.82):
            box((x, y, .42), (.09, .09, .84), LEGNO_V)
    box((-1.2, 1.6, .25), (1.8, .5, .04), LEGNO_V, div=2)
    box((-1.75, 1.36, 1.0), (.14, .2, .2), FERRO, "metallo")
    cil((-1.75, 1.2, .98), (-1.75, 1.0, .98), .02, .02, FERRO, "metallo", 8)
    cil((-1.86, 1.02, .98), (-1.64, 1.02, .98), .009, .009, FERRO, "metallo", 6)
    for k in range(3):
        cil((-1.1 + k * .22, 1.62, .93), (-1.02 + k * .22, 1.5, .93), .02, .02, RUGGINE, "metallo", 8)
    box((-.6, 1.65, .99), (.34, .22, .18), (.28, .1, .08), "metallo")
    # attrezzi appesi alla parete: forca, rastrello, falce
    for k, x in enumerate((.5, .95, 1.4)):
        cil((x, 1.93, .35), (x + .04, 1.9, 1.95), .02, .018, LEGNO, seg=8, anelli=3)
        if k == 0:
            for t in (-.09, -.03, .03, .09):
                cil((x + t, 1.9, 1.98), (x + t * 1.2, 1.86, 2.3), .008, .004, RUGGINE, "metallo", 6)
            box((x, 1.9, 1.97), (.22, .02, .03), RUGGINE, "metallo", bevel=0)
        elif k == 1:
            box((x, 1.88, 1.99), (.42, .03, .04), RUGGINE, "metallo", bevel=0)
            for t in range(9):
                cil((x - .18 + t * .045, 1.88, 1.98), (x - .18 + t * .045, 1.8, 1.95), .005, .002, RUGGINE, "metallo", 5)
        else:
            for t in range(7):
                a0, a1 = t * .16, (t + 1) * .16
                cil((x + math.sin(a0) * .55 - .02, 1.86, 1.95 + math.cos(a0) * .2 - .2), (x + math.sin(a1) * .55 - .02, 1.86, 1.95 + math.cos(a1) * .2 - .2), .022 - t * .0025, .02 - t * .0025, RUGGINE, "metallo", 6)
    # sacchi, balla di paglia sfatta, cassette
    for k, (x, y, z) in enumerate(((2.0, 1.5, .16), (1.55, 1.6, .16), (1.8, 1.52, .42))):
        box((x, y, z), (.52, .38, .28), (.5, .42, .28), rot=(R.uniform(-.1, .1), R.uniform(-.1, .1), R.uniform(-.4, .4)), bevel=.11, seg=3, var=.15)
    for k in range(60):
        x, y = R.gauss(1.9, .35), R.gauss(-.2, .5)
        if abs(x) < 2.35:
            a = R.uniform(0, 6.28)
            cil((x, y, .02 + R.random() * .12), (x + math.cos(a) * .28, y + math.sin(a) * .28, .02 + R.random() * .2), .006, .003, (.62, .52, .26), seg=4)
    for k in range(2):
        for w in range(4):
            box((-2.05, -.6 + k * .62, .06 + w * .085), (.5, .02, .06), LEGNO, bevel=0, jit=.004)
            box((-2.05, -.3 + k * .62, .06 + w * .085), (.5, .02, .06), LEGNO, bevel=0, jit=.004)
        box((-2.05, -.45 + k * .62, .02), (.5, .3, .02), LEGNO_V, bevel=0)
    # lanterna spenta appesa alla trave
    cil((.0, -.4, 2.8), (.0, -.4, 2.4), .004, .004, FERRO, "metallo", 5)
    cil((.0, -.4, 2.14), (.0, -.4, 2.2), .075, .07, RUGGINE, "metallo", 10)
    cil((.0, -.4, 2.2), (.0, -.4, 2.34), .055, .045, (.55, .58, .5), "vetro", 10)
    cil((.0, -.4, 2.34), (.0, -.4, 2.42), .07, .02, RUGGINE, "metallo", 10)


def disegno():
    """Il cilindro a carboncino sul muro: tavola d'intonaco con il disegno inciso (solo la tavola)."""
    box((0, 0, .5), (1.4, .03, 1.0), CALCE, bevel=.01, div=4, jit=.004)


def radio_valvole():
    """Radio a valvole anni '40 su un tavolo contadino, con una sedia impagliata."""
    box((0, 0, .74), (1.1, .68, .045), LEGNO, div=3, jit=.003)
    for x in (-.46, .46):
        for y in (-.26, .26):
            box((x, y, .36), (.065, .065, .72), LEGNO_V, div=2)
    for y in (-.26, .26):
        box((0, y, .66), (.9, .025, .1), LEGNO_V)
    W = (.3, .16, .08)
    box((0, .05, .955), (.56, .25, .37), W, bevel=.045, seg=3, var=.1)
    box((0, -.078, .99), (.46, .012, .2), (.5, .42, .28), bevel=0, var=.3)                      # tela dell'altoparlante
    for k in range(7):
        box((-.18 + k * .06, -.087, .99), (.012, .012, .2), (.22, .11, .06), bevel=0)
    box((0, -.083, .835), (.36, .012, .07), (.95, .72, .32), "luce", bevel=0, var=.04)           # scala parlante accesa
    for x in (-.22, .22):
        cil((x, -.07, .835), (x, -.115, .835), .027, .024, (.09, .06, .05), seg=12)
    cil((.2, .12, 1.14), (.32, .16, 1.75), .004, .002, FERRO, "metallo", 5)
    cil((-.3, .16, .9), (-.62, .34, .05), .006, .006, (.06, .05, .05), seg=5, anelli=4)         # filo che finisce nel nulla
    # sedia impagliata
    cx, cy = .25, -.75
    for x in (-.19, .19):
        for y in (-.18, .18):
            cil((cx + x, cy + y, 0), (cx + x * .97, cy + y, .45 if y > 0 else .92), .02, .017, LEGNO, seg=8)
    box((cx, cy, .45), (.42, .4, .035), (.6, .5, .28), bevel=.012, seg=2, div=2, jit=.006, var=.35)
    for z in (.62, .74, .86):
        box((cx, cy - .18, z), (.36, .018, .05), LEGNO)
    for z in (.18, .28):
        for y in (-.18, .18):
            cil((cx - .19, cy + y, z), (cx + .19, cy + y, z), .01, .01, LEGNO_V, seg=6)


def edicola():
    """Edicola votiva di campagna: basamento in tufo, nicchia ad arco, tettuccio di coppi, croce, lumino, fiori secchi."""
    box((0, 0, .12), (1.35, 1.0, .24), TUFO, bevel=.03, seg=2, div=2, jit=.012)
    box((0, .02, .62), (1.02, .74, .8), CALCE, bevel=.02, div=3, jit=.006)
    box((0, 0, 1.06), (1.16, .86, .09), TUFO, bevel=.02)
    for sx in (-1, 1):
        box((sx * .4, .03, 1.5), (.2, .66, .8), CALCE, bevel=.015, div=3, jit=.005)
    box((0, .3, 1.5), (.64, .12, .82), CALCE, bevel=.0, div=3)
    box((0, .232, 1.45), (.58, .02, .7), (.16, .2, .34), bevel=0, var=.35, div=2)                     # affresco scrostato
    box((0, .215, 1.42), (.2, .02, .46), (.38, .16, .15), bevel=.004, var=.4)                          # la veste
    cil((0, .222, 1.69), (0, .206, 1.69), .075, .075, (.66, .52, .4), seg=14, var=.2)                  # il volto, consumato
    cil((0, .228, 1.69), (0, .218, 1.69), .115, .115, (.62, .5, .2), seg=18, var=.3)
    for k in range(24):                                                                                # arco della nicchia, a conci pieni
        x = -.4 + .8 * (k + .5) / 24
        zz = 1.86 + .18 * math.sqrt(max(0.0, 1 - (x / .34) ** 2))
        box((x, .02, (zz + 2.06) / 2), (.0345, .66, 2.06 - zz), CALCE, bevel=0)
    box((0, .03, 2.09), (1.0, .7, .14), CALCE, bevel=.015, div=2)
    for y0, y1 in ((-.52, .03), (.58, .03)):
        coppi(-.62, .62, y0, 2.15, y1, 2.43, COTTO, .17)
    for k in range(7):
        cil((-.6 + k * .17, .03, 2.47), (-.43 + k * .17, .03, 2.47), .07, .06, tono(COTTO, .8, 1.1), seg=8)
    cil((0, .03, 2.48), (0, .03, 2.9), .012, .012, RUGGINE, "metallo", 6)
    cil((-.11, .03, 2.78), (.11, .03, 2.78), .011, .011, RUGGINE, "metallo", 6)
    cil((.2, -.16, 1.105), (.2, -.16, 1.2), .03, .035, (.5, .06, .05), "vetro", 10)                   # lumino
    cil((.2, -.16, 1.11), (.2, -.16, 1.17), .018, .008, (1.0, .62, .2), "luce", 8)
    cil((-.2, -.14, 1.105), (-.2, -.14, 1.24), .03, .045, (.55, .56, .52), seg=10)                      # vasetto
    for k in range(9):
        a = R.uniform(0, 6.28)
        e = (-.2 + math.cos(a) * .09, -.14 + math.sin(a) * .06, 1.42 + R.random() * .08)
        cil((-.2, -.14, 1.22), e, .003, .003, (.3, .26, .14), seg=4)
        cil(e, (e[0], e[1], e[2] + .025), .022, .004, (.34, .2, .12), seg=6)
    for k in range(40):                                                                                # erbacce al piede
        a = R.uniform(0, 6.28)
        x, y = math.cos(a) * .72, math.sin(a) * .55
        cil((x, y, 0), (x + R.uniform(-.08, .08), y + R.uniform(-.08, .08), R.uniform(.1, .34)), .008, .001, (.24, .27, .12), seg=4)


def seminatrice():
    """Vecchia seminatrice a traino, rossa e arrugginita: cassone, due ruote a raggi, tubi di caduta, stanga."""
    rosso = (.42, .1, .07)
    for sx in (-1, 1):
        x = sx * .92
        anello((x, 0, .42), .4, .03, RUGGINE, seg=26)
        cil((x - .05, 0, .42), (x + .05, 0, .42), .06, .06, RUGGINE, "metallo", 10)
        for k in range(8):
            a = k * math.pi / 4
            cil((x, math.cos(a) * .05, .42 + math.sin(a) * .05), (x, math.cos(a) * .39, .42 + math.sin(a) * .39), .012, .012, RUGGINE, "metallo", 5)
    cil((-.95, 0, .42), (.95, 0, .42), .03, .03, FERRO, "metallo", 8)
    box((0, .02, .86), (1.56, .42, .34), rosso, "metallo", bevel=.02, seg=2, div=4, var=.45)
    box((0, .02, 1.05), (1.62, .48, .035), rosso, "metallo", rot=(.05, 0, 0), div=4, var=.5)
    for k in range(7):
        x = -.66 + k * .22
        cil((x, .02, .7), (x, -.1, .2), .026, .02, FERRO, "metallo", 8)
        cil((x, -.1, .2), (x, -.15, .04), .022, .006, RUGGINE, "metallo", 6)
    for sx in (-1, 1):
        box((sx * .5, -.55, .5), (.06, 1.3, .07), LEGNO_V, rot=(0.06, 0, sx * -.3), div=3)
    box((0, -1.25, .42), (.07, .9, .08), LEGNO_V, div=3)


def cassette():
    """Due cassette da frutta impilate, con sopra una tavola: ci si appoggiano gli appunti."""
    for k in range(2):
        z0, a = k * .4, R.uniform(-.06, .06)
        for w in range(3):
            for sy in (-1, 1):
                box((0, sy * .17, z0 + .07 + w * .12), (.48, .014, .085), tono(LEGNO, .8, 1.15), rot=(0, 0, a), bevel=0, div=2, jit=.004)
            for sx in (-1, 1):
                box((sx * .235, 0, z0 + .07 + w * .12), (.014, .34, .085), LEGNO_V, rot=(0, 0, a), bevel=0, jit=.004)
        for sx in (-1, 1):
            for sy in (-1, 1):
                box((sx * .22, sy * .155, z0 + .2), (.035, .035, .39), LEGNO, rot=(0, 0, a), bevel=0)
    box((0, 0, .82), (.5, .38, .03), LEGNO_V, div=2, jit=.003)


def muretto():
    """Modulo di recinzione da 2 m: muretto intonacato con copertina e ringhiera di ferro arrugginito (lotto di villetta)."""
    box((0, 0, .27), (2.0, .2, .54), CALCE, bevel=.012, div=4, jit=.006)
    box((0, 0, .57), (2.02, .26, .06), TUFO, bevel=.012, div=3)
    for z in (.72, 1.2):
        box((0, 0, z), (2.0, .025, .03), RUGGINE, "metallo", bevel=0)
    for k in range(13):
        x = -.96 + k * .16
        cil((x, 0, .6), (x, 0, 1.28), .009, .009, RUGGINE, "metallo", 5)
        cil((x, 0, 1.28), (x, 0, 1.36), .015, .001, RUGGINE, "metallo", 5)


def pilastro():
    """Pilastro di cancello con cappello e cassetta della posta."""
    box((0, 0, .8), (.36, .36, 1.6), CALCE, bevel=.015, div=4, jit=.005)
    box((0, 0, 1.63), (.46, .46, .08), TUFO, bevel=.015)
    box((0, 0, 1.71), (.3, .3, .1), TUFO, bevel=.03, seg=2)
    box((0, -.23, 1.15), (.24, .12, .3), (.16, .2, .17), "metallo", bevel=.01)
    box((0, -.292, 1.22), (.17, .006, .02), (.03, .03, .03), bevel=0)


def cancello():
    """Anta di cancello in ferro, cardine nell'origine, si apre lungo +X."""
    for z in (.18, 1.28):
        box((.62, 0, z), (1.2, .035, .04), RUGGINE, "metallo", bevel=0)
    for x in (.02, 1.22):
        box((x, 0, .75), (.04, .04, 1.2), RUGGINE, "metallo", bevel=0)
    for k in range(9):
        cil((.12 + k * .125, 0, .16), (.12 + k * .125, 0, 1.42), .011, .009, RUGGINE, "metallo", 6)
        cil((.12 + k * .125, 0, 1.42), (.12 + k * .125, 0, 1.5), .02, .001, RUGGINE, "metallo", 6)
    cil((1.18, .03, .0), (1.18, .03, .45), .012, .012, FERRO, "metallo", 6)        # paletto a terra
    box((1.16, .03, .78), (.1, .03, .16), FERRO, "metallo", bevel=0)


def siepe():
    """Modulo di siepe da 2 m: nuvola di foglie su un nucleo scuro, potata male."""
    b, lay = bm_di("opaco")
    for k in range(4):                                                                                 # nucleo a cespi, non una scatola
        tmp = bmesh.new()
        bmesh.ops.create_icosphere(tmp, subdivisions=2, radius=1.0)
        cx, rz = -.75 + k * .5, R.uniform(.42, .5)
        for v in tmp.verts:
            q = v.co * (1 + .12 * noise.noise(v.co * 2.0 + Vector((k * 3.0, 0, 0))))
            v.co = Vector((cx + q.x * .38, q.y * .2, rz + q.z * rz))
        fondi(tmp, b, lay, (.07, .1, .05), .5)
    for k in range(190):
        t, x = R.uniform(-.35, math.pi + .35), R.uniform(-1.05, 1.05)
        g = 1 + .22 * noise.noise(Vector((x * 2.5, t, 0)))
        p = Vector((x, math.cos(t) * .3 * g, max(.04, .52 + math.sin(t) * .56 * g)))
        s, a = R.uniform(.08, .14), R.uniform(0, 6.28)
        c = tono((.15, .21, .09), .6, 1.3)
        d1 = Vector((math.cos(a) * s, math.sin(a) * s * .5, R.uniform(-.04, .04)))
        d2 = Vector((-math.sin(a) * s * .6, math.cos(a) * s * .3, R.uniform(.02, .06)))
        vs = [b.verts.new(q) for q in (p - d1, p + d2, p + d1, p - d2)]
        for v in vs:
            v[lay] = tinta(v.co, c, .3)
        b.faces.new(vs)


def scena(nome, out, prev):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    globals()[nome]()
    obs = []
    for mat, (b, lay) in BM.items():
        me = bpy.data.meshes.new(mat)
        b.to_mesh(me)
        b.free()
        m = bpy.data.materials.new(mat)
        m.use_nodes = True
        nt = m.node_tree
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Col"
        pb = nt.nodes["Principled BSDF"]
        nt.links.new(vc.outputs["Color"], pb.inputs["Base Color"])
        pb.inputs["Roughness"].default_value = .45 if mat == "metallo" else .85
        pb.inputs["Metallic"].default_value = .7 if mat == "metallo" else 0
        if mat == "luce":
            nt.links.new(vc.outputs["Color"], pb.inputs["Emission Color"])
            pb.inputs["Emission Strength"].default_value = 3
        me.materials.append(m)
        o = bpy.data.objects.new(mat, me)
        bpy.context.collection.objects.link(o)
        obs.append(o)
    # occlusione cotta nei vertici (Cycles, CPU), moltiplicata nel colore
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 24
    bpy.ops.mesh.primitive_plane_add(size=30)
    piano = bpy.context.object
    for o in obs:
        if o.name.startswith(("luce", "vetro")):
            continue
        at = o.data.color_attributes.new("AO", "FLOAT_COLOR", "POINT")
        o.data.color_attributes.active_color = at
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        sc.world = sc.world or bpy.data.worlds.new("w")
        sc.world.light_settings.distance = .7
        bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
        col, ao = o.data.color_attributes["Col"], o.data.color_attributes["AO"]
        for i in range(len(o.data.vertices)):
            k = .3 + .7 * ao.data[i].color[0]
            c = col.data[i].color
            col.data[i].color = (c[0] * k, c[1] * k, c[2] * k, 1)
        o.data.color_attributes.remove(o.data.color_attributes["AO"])
    for o in obs:
        o.data.color_attributes.active_color = o.data.color_attributes["Col"]
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_normals=True, export_tangents=False, export_texcoords=False, export_materials="EXPORT", export_yup=True)
    # anteprima
    piano.data.materials.append(bpy.data.materials.new("terra"))
    piano.data.materials[0].use_nodes = True
    piano.data.materials[0].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.16, .15, .12, 1)
    lo = Vector([min((o.matrix_world @ Vector(c))[i] for o in obs for c in o.bound_box) for i in range(3)])
    hi = Vector([max((o.matrix_world @ Vector(c))[i] for o in obs for c in o.bound_box) for i in range(3)])
    ctr, d = (lo + hi) / 2, (hi - lo).length
    bpy.ops.object.light_add(type="SUN", rotation=(.8, .25, .6))
    bpy.context.object.data.energy = 3
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.5, .52, .55, 1)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.location = ctr + Vector((d * .75, -d * 1.15, d * .38))
    cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.cycles.samples = 20
    sc.render.resolution_x, sc.render.resolution_y = 560, 420
    sc.render.filepath = prev
    bpy.ops.render.render(write_still=True)
    print("FATTO", nome, sum(len(p.vertices) - 2 for o in obs for p in o.data.polygons), "triangoli")


a = sys.argv[sys.argv.index("--") + 1:]
scena(*a[:3])
