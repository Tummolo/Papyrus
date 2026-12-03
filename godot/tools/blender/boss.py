# Papyrus — i tre boss rifatti (storia.md cap. 5), chiamato da mostri.py per bufalaro, signora, campanaro.
# Tre momenti, tutti sul corpo MPFB già messo in posa (Blender: Z in alto, il personaggio guarda verso -Y):
#   SHAPE[tipo](objs, J, face, PARTE)  deforma corpo e vestiti: stazza, gobba, gonfiore, magrezza
#   COLOR[tipo](body, J, face, PARTE)  ridipinge la pelle (colori nei vertici, poi cotti in texture)
#   PARTS[tipo](body, J, face, PARTE)  modella le parti che prima erano capsule nel gioco e le unisce al corpo,
#                                       ciascuna legata a un osso (gruppo di vertici) così si anima con il suo pezzo
import bpy, bmesh, math, random
from mathutils import Vector, noise


def lin(c):
    return tuple(max(0.0, x) ** 2.2 for x in c)


def smooth01(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a if b != a else 1e-6)))
    return t * t * (3 - 2 * t)


def owner_map(ob, PARTE):
    """Per ogni vertice: (pezzo del gioco, osso più pesante)."""
    idx = {g.index: g.name for g in ob.vertex_groups}
    out = []
    for v in ob.data.vertices:
        best, bw = None, 0.0
        for e in v.groups:
            n = idx.get(e.group, "")
            if n in PARTE and e.weight > bw:
                best, bw = n, e.weight
        out.append((PARTE.get(best, "spine"), best or "spine_02"))
    return out


def radial(p, a, b, s):
    """Allarga (s > 1) o stringe il punto p attorno al segmento a-b."""
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(1e-9, ab.length_squared)))
    c = a + ab * t
    return c + (p - c) * s, t


def new_obj(name, bm, color_fn, group):
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    col = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for v in me.vertices:
        c = lin(color_fn(v.co))
        col.data[v.index].color = (c[0], c[1], c[2], 1.0)
    groups = {}
    for v in me.vertices:
        g = group(v.co) if callable(group) else group
        groups.setdefault(g, []).append(v.index)
    for g, ids in groups.items():
        ob.vertex_groups.new(name=g).add(ids, 1.0, "REPLACE")
    return ob


def tube(bm, pts, radii, segs=10, cap_end=True):
    """Tubo lungo una curva (sezione che segue la direzione senza torcersi)."""
    rings, prev_n = [], None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        if prev_n is None:
            a = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
            n = t.cross(a).normalized()
        else:
            n = (prev_n - t * prev_n.dot(t)).normalized()
        b = t.cross(n)
        prev_n = n
        rings.append([bm.verts.new(p + (n * math.cos(2 * math.pi * k / segs) + b * math.sin(2 * math.pi * k / segs)) * radii[i]) for k in range(segs)])
    for i in range(len(rings) - 1):
        for k in range(segs):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % segs], rings[i + 1][(k + 1) % segs], rings[i + 1][k]))
    bm.faces.new(list(reversed(rings[0])))
    if cap_end:
        bm.faces.new(rings[-1])


def lathe(bm, profile, center, segs=32, wob=None, keep=None):
    """Solido di rotazione da un profilo [(raggio, z)]. wob(a, z) deforma il raggio; keep(a, z) toglie facce."""
    rings = []
    for r, z in profile:
        ring = []
        for k in range(segs):
            a = 2 * math.pi * k / segs
            rr = r * (1.0 + (wob(a, z) if wob else 0.0))
            ring.append(bm.verts.new(center + Vector((math.cos(a) * rr, math.sin(a) * rr, z))))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(segs):
            a = 2 * math.pi * (k + 0.5) / segs
            if keep and not keep(a, (profile[i][1] + profile[i + 1][1]) * 0.5):
                continue
            bm.faces.new((rings[i][k], rings[i][(k + 1) % segs], rings[i + 1][(k + 1) % segs], rings[i + 1][k]))
    return rings


def ellipsoid(bm, c, r, segs=16, rings=10, cut=None):
    """Ellissoide; cut(p_locale) -> True toglie il vertice (per maschere e gusci)."""
    res = bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
    vs = res["verts"]
    for v in vs:
        v.co = Vector((v.co.x * r.x, v.co.y * r.y, v.co.z * r.z))
    if cut:
        bmesh.ops.delete(bm, geom=[v for v in vs if v.is_valid and cut(v.co)], context="VERTS")
    for v in vs:
        if v.is_valid:
            v.co += c


def join_into(body, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()


def delete_part(body, PARTE, parts):
    own = owner_map(body, PARTE)
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.verts[i] for i, (p, _) in enumerate(own) if p in parts], context="VERTS")
    bm.to_mesh(body.data)
    bm.free()


def recolor(body, PARTE, fn):
    own = owner_map(body, PARTE)
    col = body.data.color_attributes["Col"]
    for v in body.data.vertices:
        c = fn(v.co, own[v.index][0])
        if c is not None:
            cl = lin(c)
            col.data[v.index].color = (cl[0], cl[1], cl[2], 1.0)


# ================================================================== Maze, il Soverchiatore
# Un colosso gobbo con un teschio di bufalo per maschera e corna vere, la criniera sulle spalle,
# le mani enormi con gli artigli, i finimenti di cuoio dipinti sulla pelle, un palo ferrato.
def shape_maze(objs, J, face, PARTE):
    hp, sp, nk, hd = J["hips"], J["spine"], J["neck"], J["head"]
    for ob in objs:
        own = owner_map(ob, PARTE)
        for v in ob.data.vertices:
            p = v.co.copy()
            part = own[v.index][0]
            if part in ("spine", "neck", "arm_l", "arm_r", "head"):
                k = smooth01(hp.z, nk.z, p.z)
                c = Vector((sp.x, sp.y, p.z))
                s = 1.0 + 0.38 * math.sin(k * math.pi * 0.9)          # torace enorme
                d = p - c
                p = c + Vector((d.x * s, d.y * s * 1.1, 0))
                if p.y > sp.y:                                         # gobba sulla schiena
                    p.y += 0.11 * math.sin(smooth01(sp.z, nk.z + 0.05, p.z) * math.pi)
                    p.z += 0.03 * math.sin(smooth01(sp.z, nk.z + 0.05, p.z) * math.pi)
            if part in ("neck", "head"):                               # testa bassa, avanti: carica
                p.y -= 0.07
                p.z -= 0.06
            for side in ("l", "r"):
                a, f = J["arm_" + side], J["fore_" + side]
                hand = f + (f - a).normalized() * 0.27
                if part == "arm_" + side:
                    p, _ = radial(p, a, f, 1.4)
                elif part == "fore_" + side:
                    p, t = radial(p, f, hand, 1.45)
                    if (p - f).dot((f - a).normalized()) > 0.2:      # mani enormi
                        p = hand + (p - hand) * 1.45
            if part in ("leg_l", "leg_r", "shin_l", "shin_r"):
                side = part[-1]
                p, _ = radial(p, J["leg_" + side], J["shin_" + side] + Vector((0, 0, -0.45)), 1.3)
            v.co = p


def color_maze(body, J, face, PARTE):
    sp, nk = J["spine"], J["neck"]
    def fn(p, part):
        if part in ("hips", "leg_l", "leg_r") or (part in ("shin_l", "shin_r") and p.z > 0.14):
            n = noise.noise(p * 30.0) * 0.5 + 0.5
            c = Vector((0.13, 0.11, 0.09)) * (0.75 + 0.4 * n)                    # brache di cuoio scuro, sporche
            if noise.noise(p * 8.0 + Vector((4, 1, 1))) > 0.3:
                c = c.lerp(Vector((0.2, 0.02, 0.02)), 0.6)
            return c
        if part in ("shin_l", "shin_r"):
            return Vector((0.09, 0.07, 0.05))                                       # stivali neri di fango
        n1 = noise.noise(p * 9.0) * 0.5 + 0.5
        n2 = noise.noise(p * 45.0) * 0.5 + 0.5
        c = Vector((0.24, 0.2, 0.16)) * (0.7 + 0.5 * n1) * (0.85 + 0.3 * n2)       # cuoio di bestia, grigio-bruno
        scar = abs(noise.noise(p * 14.0 + Vector((2, 5, 1))))
        if scar < 0.018:
            c = Vector((0.36, 0.27, 0.22))                                          # cicatrici
        if part == "spine":                                                          # finimenti incrociati sul petto
            for sgn in (1, -1):
                if abs((p.x - sp.x) * sgn + (p.z - (sp.z + 0.2)) * 0.9) < 0.028 and p.z > sp.z - 0.05:
                    c = Vector((0.16, 0.09, 0.04)) * (0.8 + 0.4 * n2)
                    if (int(p.z * 60) % 5) == 0:
                        c = Vector((0.55, 0.5, 0.42))                                # borchie
        blood = max(0.0, noise.noise(p * 11.0 + Vector((1, 2, 9))) - 0.25) * 2.0
        if part in ("fore_l", "fore_r", "spine", "head"):
            c = c.lerp(Vector((0.22, 0.02, 0.02)), min(0.8, blood))
        return c
    recolor(body, PARTE, fn)


def head_box(body, PARTE):
    """Misure vere della testa (dopo le deformazioni): minimo e massimo dei vertici della testa."""
    own = owner_map(body, PARTE)
    vs = [v.co for v in body.data.vertices if own[v.index][0] == "head"]
    mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    return mn, mx


def parts_maze(body, J, face, PARTE):
    hd, sp, nk = J["head"], J["spine"], J["neck"]
    mn, mx = head_box(body, PARTE)
    hw = (mx.x - mn.x) * 0.5                      # mezza larghezza della testa
    hc = Vector(((mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5, mn.z + (mx.z - mn.z) * 0.55))
    objs = []
    rnd = random.Random(7)
    # teschio di bufalo come maschera: guscio allungato che sporge davanti al volto, orbite e narici scure, crepe
    bm = bmesh.new()
    skull_c = Vector((hc.x, mn.y + 0.05, hc.z - 0.02))   # il davanti della testa è mn.y (-Y)
    rz = (mx.z - mn.z) * 0.42
    ellipsoid(bm, skull_c, Vector((hw * 1.0, 0.14, rz)), 26, 18, cut=lambda q: q.y > 0.05)
    # da uovo a cranio di bufalo: muso lungo che scende e si stringe, arcata, orbite scavate
    for v in bm.verts:
        q = v.co - skull_c
        lo = max(0.0, -q.z / rz)                      # 0 in alto, 1 in fondo al muso
        q.z *= 1.0 + 0.9 * lo                         # muso lungo
        q.x *= 1.0 - 0.45 * lo                        # che si stringe verso le narici
        q.y -= 0.06 * lo                              # e sporge in avanti
        if q.z > rz * 0.15 and q.y < 0:
            q.y -= 0.025 * math.exp(-((q.z - rz * 0.35) / (rz * 0.18)) ** 2)   # arcata sopraccigliare
        for sx in (-1, 1):
            d = Vector((q.x - sx * hw * 0.5, (q.z - rz * 0.1) * 1.2)).length
            if d < hw * 0.32 and q.y < 0:
                q.y += 0.045 * (1.0 - d / (hw * 0.32))   # orbite scavate
        v.co = skull_c + q
    def skull_col(p):
        q = p - skull_c
        c = Vector((0.8, 0.75, 0.62)) * (0.8 + 0.25 * (noise.noise(p * 30) * 0.5 + 0.5))
        for sx in (-1, 1):
            if Vector((q.x - sx * hw * 0.5, (q.z - rz * 0.1) * 1.2)).length < hw * 0.24 and q.y < -0.02:
                return Vector((0.03, 0.0, 0.0))                       # dentro le orbite
        if abs(q.x) < hw * 0.3 and q.z < -rz * 1.25 and q.y < -0.1:
            return Vector((0.05, 0.02, 0.01))                         # narici in fondo al muso
        c = c * (0.75 + 0.25 * min(1.0, max(0.0, q.z / rz + 0.6)))     # più scuro e sporco verso il muso
        if abs(noise.noise(p * 25 + Vector((7, 1, 3)))) < 0.03:
            c = c * 0.45                                              # crepe
        return c
    objs.append(new_obj("maze_teschio", bm, skull_col, "head"))
    # corna da bufalo: escono di lato, scendono, poi salgono in avanti; anelli di crescita, punte nere
    for sx in (-1, 1):
        bm = bmesh.new()
        base = Vector((hc.x + sx * hw * 0.85, hc.y - 0.02, mx.z - 0.05))
        pts, rad = [], []
        for i in range(16):
            t = i / 15.0
            pts.append(base + Vector((sx * (0.42 * t ** 0.85), 0.06 * t - 0.12 * t ** 3, -0.07 * math.sin(math.pi * t * 0.85) + 0.2 * t * t)))
            rad.append((0.055 * (1 - t) + 0.005) * (1.0 + 0.08 * math.sin(t * 46) * (1 - t)))
        tube(bm, pts, rad, 12)
        def horn_col(p, base=base):
            t = min(1.0, (p - base).length / 0.5)
            return Vector((0.82, 0.76, 0.62)).lerp(Vector((0.1, 0.08, 0.06)), smooth01(0.55, 0.95, t)) * (0.85 + 0.2 * (noise.noise(p * 60) * 0.5 + 0.5))
        objs.append(new_obj("maze_corno", bm, horn_col, "head"))
    bm = bmesh.new()   # la "corona" ossea che unisce le corna sulla fronte
    ellipsoid(bm, Vector((hc.x, hc.y - 0.02, mx.z - 0.03)), Vector((hw * 1.1, 0.07, 0.045)), 16, 8)
    objs.append(new_obj("maze_corona", bm, lambda p: Vector((0.7, 0.64, 0.52)), "head"))
    # criniera: ciuffi di pelo duro su spalle e gobba
    own = owner_map(body, PARTE)
    me = body.data
    cand = [v for v in me.vertices if own[v.index][0] == "spine" and v.co.z > sp.z + 0.22 and v.co.y > sp.y - 0.04]
    bm = bmesh.new()
    for v in rnd.sample(cand, min(260, len(cand))):
        n = (v.normal + Vector((0, 0.5, 0.6))).normalized()
        L = rnd.uniform(0.06, 0.16)
        tube(bm, [v.co - n * 0.01, v.co + n * L * 0.5, v.co + n * L + Vector((0, 0.02, -0.01))], [0.014, 0.008, 0.001], 4)
    objs.append(new_obj("maze_criniera", bm, lambda p: Vector((0.12, 0.09, 0.06)) * (0.7 + 0.6 * (noise.noise(p * 50) * 0.5 + 0.5)), "spine_03"))
    # artigli neri sulle dita
    for side in ("l", "r"):
        a, f = J["arm_" + side], J["fore_" + side]
        dirv = (f - a).normalized()
        hand = f + dirv * 0.33
        bm = bmesh.new()
        for k in range(4):
            off = Vector(((k - 1.5) * 0.025 * (1 if side == "l" else -1), -0.03, 0))
            s = hand + off
            tube(bm, [s, s + dirv * 0.05 + Vector((0, -0.03, 0)), s + dirv * 0.09 + Vector((0, -0.05, 0))], [0.009, 0.006, 0.0005], 5)
        objs.append(new_obj("maze_artigli", bm, lambda p: Vector((0.06, 0.05, 0.04)), "lowerarm_" + side))
    # palo ferrato nella destra: legno scuro, fasce e punte di ferro
    f, a = J["fore_r"], J["arm_r"]
    hand = f + (f - a).normalized() * 0.3
    bm = bmesh.new()
    top = hand + Vector((0, -0.05, 0.75))
    bot = hand + Vector((0, -0.2, -0.95))
    tube(bm, [bot + (top - bot) * (i / 6.0) for i in range(7)], [0.035] * 7, 8)
    for k in range(5):
        a2 = k * math.pi * 2 / 5
        s = top + Vector((math.cos(a2) * 0.035, math.sin(a2) * 0.035, -0.04))
        tube(bm, [s, s + Vector((math.cos(a2) * 0.07, math.sin(a2) * 0.07, 0.05))], [0.012, 0.001], 4)
    def pole_col(p):
        if (p - top).length < 0.15 or (p - bot).length < 0.08 or abs(((p - bot).dot((top - bot).normalized())) % 0.4 - 0.2) < 0.015:
            return Vector((0.2, 0.19, 0.18))
        return Vector((0.24, 0.15, 0.08)) * (0.8 + 0.3 * (noise.noise(p * 80) * 0.5 + 0.5))
    objs.append(new_obj("maze_palo", bm, pole_col, "lowerarm_r"))
    join_into(body, objs)


# ================================================================== Mattew, l'Immondo
# Gonfio e bitorzoluto, la pelle grigioverde lucida di melma, pustole gialle, colature che pendono dalle braccia
# e dal mento, la pancia che trabocca dalla vestaglia, la bocca che cede.
def shape_mattew(objs, J, face, PARTE):
    hp, sp, nk, hd = J["hips"], J["spine"], J["neck"], J["head"]
    for ob in objs:
        own = owner_map(ob, PARTE)
        for v in ob.data.vertices:
            p = v.co.copy()
            part = own[v.index][0]
            lump = max(0.0, noise.noise(p * 7.0)) * 0.035 + 0.012
            if part in ("arm_l", "arm_r", "fore_l", "fore_r"):
                lump += 0.015
            p += v.normal * lump                                                    # gonfio, bitorzoli
            if part in ("spine", "hips") and p.y < sp.y + 0.02:                     # pancia che trabocca
                k = math.sin(smooth01(hp.z - 0.12, sp.z + 0.3, p.z) * math.pi)
                p.y -= 0.17 * k
                p.x = sp.x + (p.x - sp.x) * (1.0 + 0.2 * k)
                p.z -= 0.04 * k
            if part == "head" and p.y < hd.y - 0.02 and p.z < hd.z + 0.05:          # bocca che cede, guance flosce
                p.z -= 0.03 * smooth01(hd.z + 0.05, hd.z - 0.02, p.z)
                p.x = hd.x + (p.x - hd.x) * 1.12
            v.co = p


def shape_mattew_scarno(objs, J, face, PARTE):
    """Proposta (non nel gioco): Mattew come in storia.md BOSS-02, «altissimo e scarno, braccia allungate».
    Niente pancia: ventre incavato e costole, collo lungo, braccia e avambracci stirati, mani con dita lunghe;
    la melma resta come bitorzoli sottili. La statura viene dalla macro MPFB (height 1, weight 0)."""
    hp, sp, nk, hd = J["hips"], J["spine"], J["neck"], J["head"]
    for ob in objs:
        own = owner_map(ob, PARTE)
        for v in ob.data.vertices:
            p = v.co.copy()
            part = own[v.index][0]
            p += v.normal * (max(0.0, noise.noise(p * 9.0)) * 0.012)                  # melma rappresa, non gonfiore
            if part in ("spine", "hips") and p.y < sp.y + 0.03:                        # ventre incavato
                k = math.sin(smooth01(hp.z - 0.05, sp.z + 0.25, p.z) * math.pi)
                p.y += 0.06 * k
            for side in ("l", "r"):                                                    # braccia allungate e sottili
                a, f = J["arm_" + side], J["fore_" + side]
                d = (f - a).normalized()
                if part == "arm_" + side:
                    p, _ = radial(p, a, f, 0.7)
                    p = p + d * 0.08 * smooth01(0.0, 0.3, (p - a).dot(d))
                elif part == "fore_" + side:
                    p, _ = radial(p, f, f + d * 0.27, 0.68)
                    p = p + d * (0.08 + 0.1 * smooth01(0.1, 0.3, (p - f).dot(d)))      # avambraccio e dita lunghe
            if part in ("neck", "head"):                                                # collo lungo, testa in avanti
                p.z += 0.05
                p.y -= 0.03 * smooth01(nk.z, hd.z, p.z)
            v.co = p


def color_mattew(body, J, face, PARTE):
    def fn(p, part):
        if part == "head":   # occhi e bocca del volto zombie restano
            for k in ("eye_l", "eye_r", "mouth"):
                e = face.get(k)
                if e is not None and (p - e).length < (0.035 if k != "mouth" else 0.05):
                    return None
        n1 = noise.noise(p * 8.0) * 0.5 + 0.5
        n2 = noise.noise(p * 50.0) * 0.5 + 0.5
        c = Vector((0.36, 0.42, 0.3)) * (0.7 + 0.45 * n1) * (0.85 + 0.3 * n2)        # grigioverde
        vein = abs(noise.noise(p * 18.0 + Vector((5, 1, 2))))
        if vein < 0.035:
            c = Vector((0.12, 0.1, 0.18))                                             # vene livide
        if noise.noise(p * 6.0 + Vector((9, 9, 9))) > 0.2:
            c = c.lerp(Vector((0.55, 0.52, 0.16)), 0.55)                              # chiazze giallastre
        if noise.noise(p * 10.0 + Vector((3, 3, 3))) > 0.25:
            c = Vector((0.18, 0.26, 0.05)) * (0.8 + 0.4 * n2)                         # melma
        if part in ("spine", "arm_l", "arm_r") and noise.noise(p * 9.0 + Vector((7, 0, 0))) > -0.15 and p.z > J["hips"].z + 0.05:
            c = c.lerp(Vector((0.3, 0.08, 0.06)), 0.7)                                # vestaglia bordeaux lurida a brandelli
        return c
    recolor(body, PARTE, fn)


def parts_mattew(body, J, face, PARTE):
    rnd = random.Random(11)
    own = owner_map(body, PARTE)
    me = body.data
    objs = []
    skin_v = [v for v in me.vertices if own[v.index][0] in ("head", "arm_l", "arm_r", "fore_l", "fore_r", "spine", "neck")]
    # pustole: gialle al centro, rosse attorno
    by_bone = {}
    for v in rnd.sample(skin_v, min(90, len(skin_v))):
        by_bone.setdefault(own[v.index][1], []).append(v)
    for bone, vs in by_bone.items():
        bm = bmesh.new()
        centers = []
        for v in vs:
            r = rnd.uniform(0.007, 0.02)
            ellipsoid(bm, v.co + v.normal * r * 0.3, Vector((r, r, r)), 8, 5)
            centers.append((v.co + v.normal * r * 0.3, r))
        def pcol(p, centers=centers):
            for c, r in centers:
                d = (p - c).length / r
                if d < 1.3:
                    return Vector((0.85, 0.8, 0.3)).lerp(Vector((0.5, 0.35, 0.1)), smooth01(0.5, 1.2, d))
            return Vector((0.6, 0.5, 0.2))
        objs.append(new_obj("mattew_pustole", bm, pcol, bone))
    # colature di melma: pendono dal mento, dalle braccia e dalla pancia, con la goccia in fondo
    hdz = J["head"].z
    drip_v = [v for v in me.vertices if v.normal.z < -0.2 and (
        (own[v.index][0] == "head" and v.co.z < hdz + 0.04 and v.co.y < J["head"].y - 0.04) or   # mento
        (own[v.index][0] == "spine" and v.co.y < J["spine"].y - 0.1))]                          # pancia
    by_bone = {}
    for v in rnd.sample(drip_v, min(22, len(drip_v))):
        by_bone.setdefault(own[v.index][1], []).append(v)
    for bone, vs in by_bone.items():
        bm = bmesh.new()
        for v in vs:
            L = rnd.uniform(0.06, 0.3)
            s = v.co + v.normal * 0.004
            pts = [s + Vector((rnd.uniform(-0.01, 0.01) * i, rnd.uniform(-0.01, 0.01) * i, -L * i / 5.0)) for i in range(6)]
            rad = [0.022, 0.017, 0.013, 0.01, 0.012, 0.02]
            tube(bm, pts, rad, 6)
        objs.append(new_obj("mattew_melma", bm, lambda p: Vector((0.16, 0.24, 0.04)) * (0.8 + 0.4 * (noise.noise(p * 40) * 0.5 + 0.5)), bone))
    join_into(body, objs)


# ================================================================== Lino, il Divoratore di Mondi
# Il campanaro della Torre: alto e scarno, una campana di bronzo vera al posto della testa (con il battacchio
# che pende dentro), la tonaca nera a brandelli lunga fino a terra e aperta sul petto squarciato,
# una catena che pende dal polso con un battacchio di ferro chiodato come mazza.
def shape_lino(objs, J, face, PARTE):
    for ob in objs:
        own = owner_map(ob, PARTE)
        for v in ob.data.vertices:
            p = v.co.copy()
            part = own[v.index][0]
            for side in ("l", "r"):
                a, f = J["arm_" + side], J["fore_" + side]
                hand = f + (f - a).normalized() * 0.27
                if part == "arm_" + side:
                    p, _ = radial(p, a, f, 0.78)
                elif part == "fore_" + side:
                    p, _ = radial(p, f, hand, 0.75)
                    if (p - f).dot((f - a).normalized()) > 0.18:       # dita lunghe
                        p = p + (f - a).normalized() * 0.05
            v.co = p


def color_lino(body, J, face, PARTE):
    sp = J["spine"]
    def fn(p, part):
        n2 = noise.noise(p * 50.0) * 0.5 + 0.5
        c = Vector((0.42, 0.43, 0.42)) * (0.8 + 0.3 * n2)                       # pelle cinerea
        if part == "spine" and p.y < sp.y:
            d = Vector(((p.x - sp.x) / 0.085, (p.z - sp.z - 0.19) / 0.15)).length
            if d < 1.0:
                c = Vector((1.0, 0.4, 0.1)).lerp(Vector((0.3, 0.02, 0.02)), smooth01(0.15, 1.0, d))   # squarcio ovale col cuore acceso
        return c
    recolor(body, PARTE, fn)


def parts_lino(body, J, face, PARTE):
    hd, nk, sp, hp = J["head"], J["neck"], J["spine"], J["hips"]
    delete_part(body, PARTE, ("head",))   # la testa è la campana
    objs = []
    rnd = random.Random(23)
    # campana tornita: orlo spesso, spalla, corona; dentro scura con il battacchio
    z0 = nk.z - 0.03   # la campana poggia sulle spalle e copre il collo
    outer = [(0.28, 0.0), (0.285, 0.018), (0.255, 0.04), (0.205, 0.075), (0.17, 0.12), (0.152, 0.18), (0.147, 0.24), (0.142, 0.29), (0.125, 0.33), (0.085, 0.355), (0.035, 0.365), (0.0, 0.367)]
    inner = [(0.0, 0.335), (0.08, 0.325), (0.115, 0.29), (0.125, 0.23), (0.13, 0.17), (0.15, 0.11), (0.19, 0.06), (0.24, 0.025), (0.265, 0.008)]
    def outer_r(z):
        for (r1, z1), (r2, z2) in zip(outer, outer[1:]):
            if z1 <= z <= z2:
                return r1 + (r2 - r1) * (z - z1) / max(1e-6, z2 - z1)
        return 0.0
    bm = bmesh.new()
    c0 = Vector((hd.x, hd.y, z0))
    lathe(bm, outer + inner + [(0.25, 0.0)], c0, 36)
    for k in range(4):   # anse della corona
        a = k * math.pi / 2
        pts = []   # ansa vera: un anello di bronzo (tubo chiuso), non un cerchio senza facce (M3-02)
        for i in range(13):
            t = i * 2 * math.pi / 12
            x, y = math.cos(t) * 0.035, math.sin(t) * 0.035
            pts.append(c0 + Vector((math.cos(a) * 0.04, math.sin(a) * 0.04, 0.37)) + Vector((x * math.cos(a), x * math.sin(a), y)))
        tube(bm, pts, [0.009] * len(pts), 6, cap_end=False)
    def bell_col(p):
        q = p - c0
        r = Vector((q.x, q.y)).length
        n = noise.noise(p * 14.0)
        c = Vector((0.36, 0.24, 0.1)) * (0.75 + 0.35 * (noise.noise(p * 60) * 0.5 + 0.5))   # bronzo scuro
        if n > 0.05:
            c = c.lerp(Vector((0.2, 0.4, 0.32)), min(0.85, (n - 0.05) * 2.5))               # verderame
        if abs(noise.noise(p * 20 + Vector((4, 4, 4)))) < 0.05:
            c = c * 0.5                                                                      # colature scure
        if 0.05 < q.z < 0.075 and abs(noise.noise(p * 120)) < 0.25:
            c = c * 0.4                                                                      # iscrizione consumata
        if r < outer_r(q.z) - 0.012:
            c = Vector((0.06, 0.04, 0.03))                                                   # interno
        if q.z < 0.05 and noise.noise(p * 30 + Vector((2, 2, 2))) > 0.3:
            c = c.lerp(Vector((0.3, 0.02, 0.02)), 0.6)                                       # sangue sull'orlo
        return c
    objs.append(new_obj("lino_campana", bm, bell_col, "head"))
    bm = bmesh.new()   # battacchio dentro la campana
    tube(bm, [c0 + Vector((0, 0, 0.3)), c0 + Vector((0, 0, 0.08))], [0.012, 0.012], 6)
    ellipsoid(bm, c0 + Vector((0, 0, 0.05)), Vector((0.045, 0.045, 0.06)), 10, 6)
    objs.append(new_obj("lino_battacchio", bm, lambda p: Vector((0.12, 0.11, 0.1)), "head"))
    # tonaca: dalle spalle a terra, pieghe, orlo stracciato, aperta davanti sul petto squarciato
    zt = nk.z - 0.04
    prof = [(0.17 + 0.25 * (1 - z / zt) ** 1.4, z) for z in [zt * (1 - i / 14.0) for i in range(15)]]
    prof[-1] = (prof[-1][0], 0.03)
    def wob(a, z):
        return 0.07 * math.sin(a * 9 + z * 3) + 0.04 * noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, z * 4)))
    def keep(a, z):
        front = math.cos(a + math.pi / 2)   # -Y è il davanti: angolo 3/2 pi
        if ((a - 1.5 * math.pi) / 0.42) ** 2 + ((z - sp.z - 0.19) / 0.17) ** 2 < 1.0:
            return False                                                   # squarcio ovale sul petto
        if z < 0.12 and noise.noise(Vector((math.cos(a) * 4, math.sin(a) * 4, 0.3))) > 0.25:
            return False                                                   # brandelli sull'orlo
        return True
    bm = bmesh.new()
    lathe(bm, prof, Vector((sp.x, sp.y + 0.02, 0)), 30, wob, keep)
    for v in bm.verts:   # orlo frastagliato
        if v.co.z < 0.05:
            v.co.z += rnd.uniform(0.0, 0.1)
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:])   # il profilo scende: senza girarle le facce guardano dentro
    def robe_col(p):
        n2 = noise.noise(p * 40.0) * 0.5 + 0.5
        c = Vector((0.07, 0.065, 0.06)) * (0.8 + 0.5 * n2)
        if abs(p.x - sp.x) < 0.12 and p.y < sp.y and noise.noise(p * 9 + Vector((1, 1, 1))) > -0.1 and p.z < sp.z + 0.1:
            c = c.lerp(Vector((0.25, 0.02, 0.02)), 0.75)                   # sangue colato dal petto
        if p.z < 0.25:
            c = c.lerp(Vector((0.3, 0.27, 0.22)), (0.25 - p.z) * 1.6)      # polvere sull'orlo
        return c
    objs.append(new_obj("lino_tonaca", bm, robe_col, lambda p: "spine_02" if p.z > hp.z + 0.05 else "pelvis"))
    # catena dal polso destro, con il battacchio chiodato come mazza
    f, a = J["fore_r"], J["arm_r"]
    hand = f + (f - a).normalized() * 0.28
    bm = bmesh.new()
    for k in range(9):
        cpt = hand + Vector((0, 0, -0.06 - k * 0.055))
        pts = []   # maglia vera: ellisse di tondino di ferro, piani alternati (M3-02)
        for i in range(11):
            t = i * 2 * math.pi / 10
            q = Vector((math.cos(t) * 0.028, 0.0, math.sin(t) * 0.028 * 1.6))
            if k % 2:
                q = Vector((0.0, q.x, q.z))
            pts.append(cpt + q)
        tube(bm, pts, [0.0075] * len(pts), 5, cap_end=False)
    mace = hand + Vector((0, 0, -0.62))
    ellipsoid(bm, mace, Vector((0.075, 0.075, 0.1)), 12, 8)
    for k in range(10):
        d = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))).normalized()
        tube(bm, [mace + d * 0.07, mace + d * 0.14], [0.018, 0.001], 4)
    objs.append(new_obj("lino_catena", bm, lambda p: Vector((0.16, 0.15, 0.14)) * (0.8 + 0.4 * (noise.noise(p * 60) * 0.5 + 0.5)), "lowerarm_r"))
    # moccoli accesi sulle spalle
    bm = bmesh.new()
    for k in range(3):
        cpt = Vector((sp.x + (k - 1) * 0.1, sp.y + 0.12, nk.z - 0.04))
        tube(bm, [cpt, cpt + Vector((0, 0, 0.09 + 0.03 * k))], [0.02, 0.018], 8)
    objs.append(new_obj("lino_moccoli", bm, lambda p: Vector((0.82, 0.78, 0.66)), "spine_03"))
    join_into(body, objs)


# ================================================================== le bestie di Circe (Bosco del Circeo)
def fur(body, PARTE, rnd, parts, count, length, col, up=0.3, rad=0.012):
    """Ciuffi di pelo duro (coni) sulla pelle dei pezzi indicati, legati all'osso del vertice."""
    own = owner_map(body, PARTE)
    cand = [v for v in body.data.vertices if own[v.index][0] in parts]
    by_bone = {}
    for v in rnd.sample(cand, min(count, len(cand))):
        by_bone.setdefault(own[v.index][1], []).append(v)
    objs = []
    for bone, vs in by_bone.items():
        bm = bmesh.new()
        for v in vs:
            n = (v.normal + Vector((0, 0.25, -up))).normalized()
            L = length * rnd.uniform(0.6, 1.3)
            tube(bm, [v.co - n * 0.006, v.co + n * L * 0.55, v.co + n * L + Vector((0, 0.01, -L * 0.3))], [rad, rad * 0.55, 0.0008], 4)
        objs.append(new_obj("pelo", bm, lambda p: col * (0.7 + 0.6 * (noise.noise(p * 45) * 0.5 + 0.5)), bone))
    return objs


def claws(J, side, n, length, col, bone, spread=0.022):
    a, f = J["arm_" + side], J["fore_" + side]
    dirv = (f - a).normalized()
    hand = f + dirv * 0.3
    bm = bmesh.new()
    for k in range(n):
        s = hand + Vector(((k - (n - 1) / 2) * spread, -0.03, 0))
        tube(bm, [s, s + dirv * length * 0.5 + Vector((0, -length * 0.3, 0)), s + dirv * length + Vector((0, -length * 0.55, 0))], [0.008, 0.005, 0.0005], 5)
    return new_obj("artigli", bm, lambda p: col, bone)


def beast_body(objs, J, PARTE, torso, arm_len, arm_th, leg_th):
    hp, sp, nk = J["hips"], J["spine"], J["neck"]
    for ob in objs:
        own = owner_map(ob, PARTE)
        for v in ob.data.vertices:
            p = v.co.copy()
            part = own[v.index][0]
            if part in ("spine", "neck", "arm_l", "arm_r"):
                k = smooth01(hp.z, nk.z, p.z)
                c = Vector((sp.x, sp.y, p.z))
                s = 1.0 + torso * math.sin(k * math.pi * 0.95)
                p = c + Vector(((p - c).x * s, (p - c).y * s, 0))
            for side in ("l", "r"):
                a, f = J["arm_" + side], J["fore_" + side]
                dirv = (f - a).normalized()
                if part == "arm_" + side:
                    p, _ = radial(p, a, f, arm_th)
                elif part == "fore_" + side:
                    p, t = radial(p, f, f + dirv * 0.27, arm_th)
                    p = p + dirv * (p - f).dot(dirv) * (arm_len - 1.0)       # avambracci più lunghi
            if part in ("leg_l", "leg_r", "shin_l", "shin_r"):
                side = part[-1]
                p, _ = radial(p, J["leg_" + side], J["shin_" + side] + Vector((0, 0, -0.45)), leg_th)
            v.co = p


def shape_lupo(objs, J, face, PARTE):
    beast_body(objs, J, PARTE, 0.22, 1.25, 1.12, 1.05)


def shape_sasquatch(objs, J, face, PARTE):
    beast_body(objs, J, PARTE, 0.42, 1.45, 1.4, 1.3)


def shape_daino(objs, J, face, PARTE):
    beast_body(objs, J, PARTE, -0.08, 1.15, 0.85, 0.85)


def fur_color(base, blood_parts):
    def fn(p, part):
        n1 = noise.noise(p * 10.0) * 0.5 + 0.5
        n2 = noise.noise(p * 70.0) * 0.5 + 0.5
        c = base * (0.65 + 0.5 * n1) * (0.8 + 0.4 * n2)
        if part in blood_parts and noise.noise(p * 9.0 + Vector((2, 7, 1))) > 0.3:
            c = c.lerp(Vector((0.25, 0.02, 0.02)), 0.7)
        return c
    return fn


def color_lupo(body, J, face, PARTE):
    recolor(body, PARTE, fur_color(Vector((0.28, 0.25, 0.22)), ("fore_l", "fore_r", "spine")))


def color_sasquatch(body, J, face, PARTE):
    recolor(body, PARTE, fur_color(Vector((0.22, 0.15, 0.09)), ("fore_l", "fore_r")))


def color_daino(body, J, face, PARTE):
    def fn(p, part):
        c = fur_color(Vector((0.34, 0.24, 0.15)), ("spine", "fore_l", "fore_r"))(p, part)
        if part in ("shin_l", "shin_r") and p.z < 0.1:
            c = Vector((0.05, 0.04, 0.03))                       # piedi neri come zoccoli
        return c
    recolor(body, PARTE, fn)


def head_base(J):
    """Centro della testa da costruire, attaccata al collo."""
    hd = J["head"]
    return Vector((hd.x, hd.y - 0.01, hd.z + 0.06))


def neck_fill(bm, J, c, r):
    """Collo pieno dalla giuntura del collo alla testa: niente teste che galleggiano."""
    n = J["neck"]
    tube(bm, [n + Vector((0, 0.01, -0.02)), (n + c) * 0.5, c + Vector((0, 0.02, -0.02))], [r, r * 0.95, r * 0.9], 10)


def sphere_fur(bm, rnd, c, r, count, length, top_only=True):
    for _ in range(count):
        d = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.2 if top_only else -1, 1))).normalized()
        if d.y < -0.6:
            continue   # niente pelo sul muso
        p = c + Vector((d.x * r.x, d.y * r.y, d.z * r.z))
        n = (d + Vector((0, 0.4, 0.2))).normalized()
        L = length * rnd.uniform(0.6, 1.2)
        tube(bm, [p - n * 0.005, p + n * L * 0.6, p + n * L + Vector((0, 0.01, -L * 0.3))], [0.01, 0.006, 0.0008], 4)


def parts_lupo(body, J, face, PARTE):
    rnd = random.Random(31)
    delete_part(body, PARTE, ("head",))
    c = head_base(J) + Vector((0, -0.02, 0.0))
    objs = []
    furc = Vector((0.3, 0.27, 0.23))
    bm = bmesh.new()
    neck_fill(bm, J, c, 0.075)
    ellipsoid(bm, c, Vector((0.105, 0.13, 0.1)), 16, 10)                                       # cranio
    tube(bm, [c + Vector((0, -0.07, -0.01)), c + Vector((0, -0.17, -0.035)), c + Vector((0, -0.28, -0.05))], [0.075, 0.055, 0.032], 12)   # muso lungo
    tube(bm, [c + Vector((0, -0.06, -0.07)), c + Vector((0, -0.16, -0.11)), c + Vector((0, -0.25, -0.13))], [0.05, 0.035, 0.02], 10)       # mandibola aperta
    for sx in (-1, 1):                                                                            # orecchie
        tube(bm, [c + Vector((sx * 0.06, 0.02, 0.07)), c + Vector((sx * 0.075, 0.05, 0.14)), c + Vector((sx * 0.08, 0.07, 0.2))], [0.04, 0.025, 0.002], 6)
    sphere_fur(bm, rnd, c, Vector((0.105, 0.13, 0.1)), 150, 0.06)
    def head_col(p):
        q = p - c
        if q.y < -0.13 and -0.13 < q.z < -0.055:
            return Vector((0.35, 0.04, 0.04))                                                     # bocca e gengive
        return furc * (0.65 + 0.6 * (noise.noise(p * 50) * 0.5 + 0.5))
    objs.append(new_obj("lupo_testa", bm, head_col, "head"))
    bm = bmesh.new()   # occhi gialli, tartufo
    for sx in (-1, 1):
        ellipsoid(bm, c + Vector((sx * 0.05, -0.1, 0.03)), Vector((0.016, 0.012, 0.012)), 8, 6)
    ellipsoid(bm, c + Vector((0, -0.29, -0.04)), Vector((0.025, 0.02, 0.02)), 8, 6)
    objs.append(new_obj("lupo_occhi", bm, lambda p: Vector((1.0, 0.75, 0.1)) if (p - c).y > -0.2 else Vector((0.02, 0.02, 0.02)), "head"))
    bm = bmesh.new()   # zanne su e giù
    for k in range(10):
        sx = -1 if k < 5 else 1
        y = -0.1 - (k % 5) * 0.035
        s1 = c + Vector((sx * 0.03, y, -0.055 - (k % 5) * 0.006))
        tube(bm, [s1, s1 + Vector((0, -0.004, -0.04 if k % 5 == 0 else -0.022))], [0.008, 0.0005], 4)
        s2 = c + Vector((sx * 0.025, y, -0.095 - (k % 5) * 0.008))
        tube(bm, [s2, s2 + Vector((0, 0, 0.025))], [0.006, 0.0005], 4)
    objs.append(new_obj("lupo_zanne", bm, lambda p: Vector((0.85, 0.82, 0.7)), "head"))
    objs += fur(body, PARTE, rnd, ("spine", "neck"), 520, 0.1, furc, up=0.1)
    objs += fur(body, PARTE, rnd, ("arm_l", "arm_r", "fore_l", "fore_r", "leg_l", "leg_r", "shin_l", "shin_r", "hips"), 600, 0.05, furc, rad=0.009)
    for side in ("l", "r"):
        objs.append(claws(J, side, 4, 0.08, Vector((0.05, 0.04, 0.03)), "lowerarm_" + side))
    join_into(body, objs)


def parts_sasquatch(body, J, face, PARTE):
    rnd = random.Random(37)
    delete_part(body, PARTE, ("head",))
    c = head_base(J) + Vector((0, -0.03, 0.02))
    objs = []
    furc = Vector((0.26, 0.17, 0.1))
    bm = bmesh.new()
    neck_fill(bm, J, c, 0.11)
    ellipsoid(bm, c, Vector((0.15, 0.14, 0.15)), 16, 10)                                       # testa larga
    ellipsoid(bm, c + Vector((0, 0.03, 0.12)), Vector((0.035, 0.11, 0.06)), 10, 6)            # cresta sagittale
    sphere_fur(bm, rnd, c, Vector((0.15, 0.14, 0.15)), 260, 0.09, top_only=False)
    objs.append(new_obj("sasquatch_testa", bm, lambda p: furc * (0.65 + 0.6 * (noise.noise(p * 50) * 0.5 + 0.5)), "head"))
    bm = bmesh.new()   # volto di cuoio scuro: arcata, muso prognato, mandibola
    ellipsoid(bm, c + Vector((0, -0.12, 0.035)), Vector((0.12, 0.045, 0.035)), 12, 6)
    ellipsoid(bm, c + Vector((0, -0.13, -0.045)), Vector((0.09, 0.07, 0.07)), 12, 8)
    objs.append(new_obj("sasquatch_volto", bm, lambda p: Vector((0.12, 0.09, 0.08)) * (0.8 + 0.4 * (noise.noise(p * 60) * 0.5 + 0.5)), "head"))
    bm = bmesh.new()   # occhietti ambra sotto l'arcata, denti
    for sx in (-1, 1):
        ellipsoid(bm, c + Vector((sx * 0.045, -0.155, 0.005)), Vector((0.012, 0.008, 0.009)), 8, 6)
    objs.append(new_obj("sasquatch_occhi", bm, lambda p: Vector((0.95, 0.55, 0.1)), "head"))
    bm = bmesh.new()
    for k in range(6):
        s1 = c + Vector(((k - 2.5) * 0.018, -0.195, -0.075))
        tube(bm, [s1, s1 + Vector((0, 0, -0.02 - (0.018 if k in (0, 5) else 0)))], [0.007, 0.001], 4)
    objs.append(new_obj("sasquatch_denti", bm, lambda p: Vector((0.75, 0.7, 0.5)), "head"))
    objs += fur(body, PARTE, rnd, ("spine", "neck", "hips", "arm_l", "arm_r"), 900, 0.13, furc, up=0.5, rad=0.016)
    objs += fur(body, PARTE, rnd, ("fore_l", "fore_r", "leg_l", "leg_r", "shin_l", "shin_r"), 700, 0.1, furc, up=0.7, rad=0.014)
    for side in ("l", "r"):
        objs.append(claws(J, side, 4, 0.05, Vector((0.08, 0.06, 0.04)), "lowerarm_" + side, 0.028))
    join_into(body, objs)


def parts_daino(body, J, face, PARTE):
    rnd = random.Random(41)
    delete_part(body, PARTE, ("head",))
    c = head_base(J) + Vector((0, -0.01, 0.01))
    objs = []
    bone_c = Vector((0.82, 0.78, 0.66))
    bm = bmesh.new()
    neck_fill(bm, J, c, 0.05)
    objs.append(new_obj("daino_collo", bm, lambda p: Vector((0.3, 0.2, 0.12)) * (0.7 + 0.5 * (noise.noise(p * 40) * 0.5 + 0.5)), "head"))
    bm = bmesh.new()   # cranio di cervide scarnificato: lungo, stretto, con il muso che scende
    ellipsoid(bm, c, Vector((0.085, 0.1, 0.085)), 14, 10)
    tube(bm, [c + Vector((0, -0.06, -0.01)), c + Vector((0, -0.17, -0.06)), c + Vector((0, -0.27, -0.1))], [0.06, 0.042, 0.022], 10)
    def skull_col(p):
        q = p - c
        c2 = bone_c * (0.75 + 0.3 * (noise.noise(p * 40) * 0.5 + 0.5))
        if q.y < -0.24:
            return Vector((0.08, 0.05, 0.04))
        if noise.noise(p * 12 + Vector((3, 3, 3))) > 0.35:
            c2 = c2.lerp(Vector((0.3, 0.03, 0.02)), 0.6)                                       # brandelli di carne
        return c2
    objs.append(new_obj("daino_cranio", bm, skull_col, "head"))
    bm = bmesh.new()   # orbite: occhi rossi incassati di lato
    for sx in (-1, 1):
        ellipsoid(bm, c + Vector((sx * 0.07, -0.06, 0.015)), Vector((0.014, 0.016, 0.014)), 8, 6)
    objs.append(new_obj("daino_occhi", bm, lambda p: Vector((0.75, 0.04, 0.02)), "head"))
    bm = bmesh.new()   # palchi ramificati
    for sx in (-1, 1):
        base = c + Vector((sx * 0.045, 0.02, 0.07))
        pts = [base + Vector((sx * 0.13 * t, 0.06 * t, 0.46 * t - 0.05 * t * t)) for t in [i / 8 for i in range(9)]]
        tube(bm, pts, [0.02 * (1 - i / 10) + 0.003 for i in range(9)], 6)
        for k, t in enumerate((0.3, 0.5, 0.7, 0.9)):
            s1 = pts[int(t * 8)]
            d = Vector((sx * rnd.uniform(0.05, 0.12), rnd.uniform(-0.1, -0.02), rnd.uniform(0.06, 0.12)))
            tube(bm, [s1, s1 + d * 0.6, s1 + d], [0.011, 0.006, 0.001], 5)
    objs.append(new_obj("daino_palchi", bm, lambda p: Vector((0.7, 0.64, 0.5)) * (0.8 + 0.3 * (noise.noise(p * 50) * 0.5 + 0.5)), "head"))
    objs += fur(body, PARTE, rnd, ("spine", "neck", "hips", "leg_l", "leg_r"), 380, 0.05, Vector((0.32, 0.22, 0.13)), up=0.6, rad=0.008)
    join_into(body, objs)


def cloth_mattew(ob):
    """La vestaglia: bordeaux spento, unta, chiazze di melma e sangue."""
    col = ob.data.color_attributes.get("Col") or ob.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for v in ob.data.vertices:
        p = v.co
        n2 = noise.noise(p * 40.0) * 0.5 + 0.5
        c = Vector((0.22, 0.08, 0.07)) * (0.7 + 0.5 * n2)
        if noise.noise(p * 7.0 + Vector((3, 1, 4))) > 0.2:
            c = Vector((0.17, 0.22, 0.05)) * (0.8 + 0.4 * n2)       # melma
        elif noise.noise(p * 9.0 + Vector((8, 2, 2))) > 0.35:
            c = Vector((0.16, 0.02, 0.02))                          # sangue
        cl = lin(c)
        if col.domain == "POINT":
            col.data[v.index].color = (cl[0], cl[1], cl[2], 1.0)
    if col.domain == "CORNER":
        for poly in ob.data.polygons:
            for li in poly.loop_indices:
                vi = ob.data.loops[li].vertex_index
                p = ob.data.vertices[vi].co
                c = Vector((0.22, 0.08, 0.07)) * (0.7 + 0.5 * (noise.noise(p * 40.0) * 0.5 + 0.5))
                if noise.noise(p * 7.0 + Vector((3, 1, 4))) > 0.2:
                    c = Vector((0.17, 0.22, 0.05))
                cl = lin(c)
                col.data[li].color = (cl[0], cl[1], cl[2], 1.0)


# ================================================================== zombie comuni: costole vere sotto uno squarcio
def zombie_ribs(body, J, face, PARTE, side=1.0):
    sp, nk = J["spine"], J["neck"]
    own = owner_map(body, PARTE)
    front = [v.co for v in body.data.vertices if own[v.index][0] == "spine" and v.co.y < sp.y]
    front_y = min(c.y for c in front) if front else sp.y - 0.15
    c0 = Vector((sp.x + side * 0.07, front_y + 0.025, sp.z + 0.2))
    col = body.data.color_attributes["Col"]
    for v in body.data.vertices:   # lo squarcio: carne scura e sangue intorno
        q = v.co - c0
        d = Vector((q.x / 0.085, q.z / 0.13)).length
        if d < 1.25 and v.co.y < sp.y and own[v.index][0] == "spine":
            cc = lin(Vector((0.12, 0.01, 0.01)) if d < 1.0 else Vector((0.3, 0.03, 0.02)))
            col.data[v.index].color = (cc[0], cc[1], cc[2], 1.0)
    bm = bmesh.new()
    for k in range(5):
        z = c0.z + 0.09 - k * 0.045
        pts = [c0 + Vector((side * (-0.07 + 0.14 * t), -0.012 * math.sin(t * math.pi), z - c0.z - 0.02 * t)) for t in [i / 6 for i in range(7)]]
        tube(bm, pts, [0.007] * 7, 5)
    tube(bm, [c0 + Vector((-side * 0.07, -0.005, 0.11)), c0 + Vector((-side * 0.07, -0.005, -0.1))], [0.01, 0.01], 5)   # sterno
    join_into(body, [new_obj("costole", bm, lambda p: Vector((0.8, 0.76, 0.64)) * (0.8 + 0.25 * (noise.noise(p * 70) * 0.5 + 0.5)), "spine_03")])


ZPARTS = {"annegato": lambda b, J, f, P: zombie_ribs(b, J, f, P, 1.0), "gonfio": lambda b, J, f, P: zombie_ribs(b, J, f, P, -1.0)}
CLOTH = {"signora": cloth_mattew}
SHAPE = {"bufalaro": shape_maze, "signora": shape_mattew, "campanaro": shape_lino, "lupo": shape_lupo, "sasquatch": shape_sasquatch, "daino": shape_daino}
COLOR = {"bufalaro": color_maze, "signora": color_mattew, "campanaro": color_lino, "lupo": color_lupo, "sasquatch": color_sasquatch, "daino": color_daino}
PARTS = {"bufalaro": parts_maze, "signora": parts_mattew, "campanaro": parts_lino, "lupo": parts_lupo, "sasquatch": parts_sasquatch, "daino": parts_daino}
