# Papyrus — genera la chela (modalità 1, "naturale") in Blender e la esporta per Godot.
#   blender -b --python godot/tools/blender/chela.py
# Tre pezzi con gli stessi perni di viewmodel.gd: carpo (polso), propodo (corpo + dito fisso), dattilo (dito mobile).
# Le forme sono tubi lungo curve, con spine e denti, fusi in un'unica superficie (remesh), poi alleggeriti.
# Il colore è dipinto nei vertici (rosso scuro sopra, arancio sotto, punte nere, denti avorio).
# Coordinate: si ragiona in quelle di Godot (Y su, -Z avanti) e si convertono in Blender (Z su).
import bpy, bmesh, math, os, random
from mathutils import Vector, noise

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "chela")
os.makedirs(OUT, exist_ok=True)
random.seed(7)


def G(x, y, z):
    """Punto in coordinate Godot -> Blender."""
    return Vector((x, -z, y))


def bent(L, A, t):
    if abs(A) < 1e-4:
        return (0.0, 0.0, -L * t)
    R = L / A
    th = t * A
    return (0.0, R * (1.0 - math.cos(th)), -R * math.sin(th))


def profile(vals, t):
    f = max(0.0, min(1.0, t)) * (len(vals) - 1)
    i = int(math.floor(f))
    if i >= len(vals) - 1:
        return vals[-1]
    return vals[i] + (vals[i + 1] - vals[i]) * (f - i)


def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()


def capped(radius, start=0.08):
    """Chiude dolcemente l'inizio del tubo: niente basi piatte."""
    return lambda t: radius(t) * (math.sqrt(max(0.0, t / start)) if t < start else 1.0)


def tube(name, path, radius, n=48, seg=40, sx=1.0, sy=1.0):
    """Tubo chiuso lungo path(t) (Godot) con raggio radius(t). sx/sy schiacciano la sezione."""
    bm = bmesh.new()
    rings = []
    for i in range(n + 1):
        t = i / n
        p = Vector(path(t))
        p2 = Vector(path(min(1.0, t + 0.01))) - Vector(path(max(0.0, t - 0.01)))
        fwd = p2.normalized()
        up = Vector((0, 1, 0))
        side = fwd.cross(up).normalized()
        up = side.cross(fwd).normalized()
        r = radius(t)
        ring = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            q = p + side * math.cos(a) * r * sx + up * math.sin(a) * r * sy
            ring.append(bm.verts.new(G(q.x, q.y, q.z)))
        rings.append(ring)
    for i in range(n):
        for k in range(seg):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % seg], rings[i + 1][(k + 1) % seg], rings[i + 1][k]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def cone(name, base, direction, length, r0, bend=0.0, seg=10):
    """Spina o dente: cono curvo da base (Godot) lungo direction."""
    d = Vector(direction).normalized()
    side = d.cross(Vector((1, 0, 0)))
    if side.length < 0.1:
        side = d.cross(Vector((0, 1, 0)))
    side.normalize()
    curl = side.cross(d).normalized()
    def path(t):
        return Vector(base) + d * length * t + curl * bend * length * t * t
    return tube(name, path, lambda t: r0 * (1.0 - t) ** 1.2 + 0.0004, n=8, seg=seg)


def fuse(name, objs, voxel=0.0022, target=6000, bumps=0.0012, seed=1):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    ob = bpy.context.active_object
    ob.name = name
    # superficie unica: niente pezzi compenetrati
    m = ob.modifiers.new("remesh", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = voxel
    m.use_smooth_shade = True
    bpy.ops.object.modifier_apply(modifier="remesh")
    # placche e tubercoli del guscio
    tex = bpy.data.textures.new(name + "_vor", "VORONOI")
    tex.noise_scale = 0.018
    tex.distance_metric = "DISTANCE"
    d = ob.modifiers.new("disp", "DISPLACE")
    d.texture = tex
    d.strength = bumps
    d.mid_level = 0.35
    bpy.ops.object.modifier_apply(modifier="disp")
    s = ob.modifiers.new("smooth", "SMOOTH")
    s.factor = 0.5
    s.iterations = 2
    bpy.ops.object.modifier_apply(modifier="smooth")
    # copia ad alta definizione per le texture (baking): rilievi fini che il modello leggero non ha
    hi = ob.copy()
    hi.data = ob.data.copy()
    hi.name = name + "_hi"
    bpy.context.collection.objects.link(hi)
    tex2 = bpy.data.textures.new(name + "_fine", "VORONOI")
    tex2.noise_scale = 0.006
    d2 = hi.modifiers.new("fine", "DISPLACE")
    d2.texture = tex2
    d2.strength = 0.0009
    d2.mid_level = 0.5
    bpy.context.view_layer.objects.active = hi
    bpy.ops.object.modifier_apply(modifier="fine")
    bpy.context.view_layer.objects.active = ob
    HIGH[name] = hi
    dec = ob.modifiers.new("dec", "DECIMATE")
    dec.ratio = min(1.0, target / max(1, len(ob.data.polygons)))
    bpy.ops.object.modifier_apply(modifier="dec")
    bpy.ops.object.shade_smooth()
    return ob


HIGH = {}


def bake(low, name):
    """Texture dal modello ad alta definizione a quello leggero: normali + colore con crepe e sporco nelle pieghe."""
    hi = HIGH[name]
    paint_copy(low, hi)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 16
    # coordinate per le texture del modello leggero
    bpy.ops.object.select_all(action="DESELECT")
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.01)
    bpy.ops.object.mode_set(mode="OBJECT")
    # materiale dell'alta definizione: colore dei vertici x crepe tra le placche x ombra nelle pieghe
    mh = bpy.data.materials.new(name + "_hi")
    mh.use_nodes = True
    nt = mh.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    tc = nt.nodes.new("ShaderNodeTexCoord")
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "DISTANCE_TO_EDGE"
    vor.inputs["Scale"].default_value = 140.0
    crack = nt.nodes.new("ShaderNodeMapRange")
    crack.inputs["From Min"].default_value = 0.0
    crack.inputs["From Max"].default_value = 0.06
    crack.inputs["To Min"].default_value = 0.45
    crack.inputs["To Max"].default_value = 1.0
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 0.02
    m1 = nt.nodes.new("ShaderNodeMix")
    m1.data_type = "RGBA"
    m1.blend_type = "MULTIPLY"
    m1.inputs["Factor"].default_value = 1.0
    m2 = nt.nodes.new("ShaderNodeMix")
    m2.data_type = "RGBA"
    m2.blend_type = "MULTIPLY"
    m2.inputs["Factor"].default_value = 0.85
    nt.links.new(tc.outputs["Object"], vor.inputs["Vector"])
    nt.links.new(vor.outputs["Distance"], crack.inputs["Value"])
    nt.links.new(vc.outputs["Color"], m1.inputs["A"])
    nt.links.new(crack.outputs["Result"], m1.inputs["B"])
    nt.links.new(m1.outputs["Result"], m2.inputs["A"])
    nt.links.new(ao.outputs["AO"], m2.inputs["B"])
    nt.links.new(m2.outputs["Result"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    hi.data.materials.clear()
    hi.data.materials.append(mh)
    # materiale del modello leggero con le immagini da riempire
    ml = bpy.data.materials.new(name + "_low")
    ml.use_nodes = True
    imgs = {}
    for kind in ("albedo", "normal"):
        img = bpy.data.images.new(f"{name}_{kind}", 1024, 1024, alpha=False)
        if kind == "normal":
            img.colorspace_settings.name = "Non-Color"
        n = ml.node_tree.nodes.new("ShaderNodeTexImage")
        n.image = img
        imgs[kind] = (img, n)
    low.data.materials.clear()
    low.data.materials.append(ml)
    bpy.ops.object.select_all(action="DESELECT")
    hi.select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    for kind, btype in (("normal", "NORMAL"), ("albedo", "EMIT")):
        img, node = imgs[kind]
        ml.node_tree.nodes.active = node
        bpy.ops.object.bake(type=btype, use_selected_to_active=True, cage_extrusion=0.006, max_ray_distance=0.02, margin=8)
        img.filepath_raw = os.path.join(OUT, f"{name}_{kind}.png")
        img.file_format = "PNG"
        img.save()
    low.data.materials.clear()
    bpy.data.objects.remove(hi)
    print("texture", name)


def paint_copy(low, hi):
    """Il modello ad alta definizione prende i colori dai vertici più vicini del modello leggero dipinto."""
    from mathutils.kdtree import KDTree
    lc = low.data.color_attributes["Col"]
    kd = KDTree(len(low.data.vertices))
    for v in low.data.vertices:
        kd.insert(v.co, v.index)
    kd.balance()
    if "Col" not in hi.data.color_attributes:
        hi.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    hc = hi.data.color_attributes["Col"]
    for v in hi.data.vertices:
        _, i, _ = kd.find(v.co)
        hc.data[v.index].color = lc.data[i].color


def lin(c):
    """Colore pensato in sRGB -> lineare (il formato glTF vuole colori lineari)."""
    return Vector(tuple(x ** 2.2 for x in c))


def paint(ob, axis_pts, radius_at, tip_from=0.8, teeth_side=0, teeth_from=0.0):
    """Colore nei vertici: sopra rosso scuro, sotto arancio, punte nere, spine scure, denti avorio, macchie."""
    me = ob.data
    if "Col" not in me.color_attributes:
        me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    col = me.color_attributes["Col"]
    me.color_attributes.active_color = col
    me.calc_normals_split() if hasattr(me, "calc_normals_split") else None
    top = Vector((0.62, 0.15, 0.07))
    under = Vector((0.95, 0.52, 0.22))
    black = Vector((0.04, 0.025, 0.02))
    ivory = Vector((0.88, 0.8, 0.62))
    for v in me.vertices:
        p = v.co   # Blender
        g = Vector((p.x, p.z, -p.y))   # Godot
        n = Vector((v.normal.x, v.normal.z, -v.normal.y))
        # punto più vicino sull'asse
        best_i, best_d = 0, 1e9
        for i, a in enumerate(axis_pts):
            dd = (g - a).length
            if dd < best_d:
                best_i, best_d = i, dd
        t = best_i / (len(axis_pts) - 1)
        excess = best_d - radius_at(t)
        k = max(0.0, min(1.0, (n.y + 0.35) / 0.8))
        c = under.lerp(top, k)
        mott = noise.noise(g * 60.0) * 0.5 + 0.5
        c = c * (0.75 + 0.45 * mott)
        if t > tip_from:
            c = c.lerp(black, min(1.0, (t - tip_from) / (1.0 - tip_from) * 1.4))
        if excess > 0.005:
            a = axis_pts[best_i]
            tooth = teeth_side != 0 and t >= teeth_from and (g.y - a.y) * teeth_side > 0
            if tooth:   # denti verso l'interno della pinza
                c = ivory * (0.85 + 0.2 * mott)
            else:       # spine: base del guscio, punta nera
                c = c.lerp(black, min(0.9, max(0.0, (excess - 0.012) / 0.025)))
        c = lin(c)
        col.data[v.index].color = (c.x, c.y, c.z, 1.0)


def export(ob, fname):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, fname), export_format="GLB", use_selection=True,
                              export_vertex_color="ACTIVE", export_normals=True, export_materials="NONE",
                              export_yup=True)
    print("esportato", fname, len(ob.data.polygons), "facce")


# ---------------------------------------------------------------- carpo (polso)
clear()
cp = lambda t: (0.0, 0.0, -0.126 * t)
cr = lambda t: profile([0.05, 0.062, 0.068, 0.063, 0.052], t)
parts = [tube("carpo", cp, cr, sx=0.92)]
for i in range(3):
    t = 0.25 + i * 0.25
    parts.append(cone("sp", (0.0, cr(t) * 0.85, -0.126 * t), (0, 1, 0.6), 0.045, 0.014, bend=0.6))
for sxs in (-1, 1):
    parts.append(cone("sp", (sxs * 0.055, 0.03, -0.07), (sxs, 0.6, 0.4), 0.022, 0.008, bend=0.3))
ob = fuse("carpo", parts, target=2500, seed=1)
paint(ob, [Vector(cp(i / 60)) for i in range(61)], cr, tip_from=2.0)
bake(ob, "carpo")
export(ob, "carpo.glb")

# ---------------------------------------------------------------- propodo: corpo + dito fisso + spine + denti
clear()
pp = lambda t: (0.0, 0.0, -0.26 * t)
pr = lambda t: profile([0.04, 0.062, 0.08, 0.088, 0.088, 0.08, 0.062, 0.04, 0.012], t)
parts = [tube("propodo", pp, capped(pr, 0.06), n=60, seg=48, sx=0.78, sy=1.05)]
ffo = Vector((0.0, -0.032, -0.215))
ffp = lambda t: tuple(ffo + Vector(bent(0.35, 0.5, t)))
ffr = lambda t: (0.05 + (0.003 - 0.05) * t ** 1.2) * (1.0 + 0.2 * math.sin(t * math.pi))
# curvature scelte perché, con i perni e gli angoli del gioco (dattilo da -0.06 a +0.12 rad),
# le punte si sfiorino senza incrociarsi: somma delle curvature ~0.26
ffp = lambda t: tuple(ffo + Vector(bent(0.36, 0.16, t)))
parts.append(tube("dito", ffp, capped(ffr, 0.12), n=48, seg=32, sx=0.62))
# fila di spine sul dorso, piegate all'indietro, più grandi verso il centro
for i in range(8):
    t = 0.08 + i * 0.11
    h = 0.04 + 0.03 * math.sin(t * math.pi)
    for sxs in ((-0.35, 0.35) if i % 2 else (0.0,)):
        parts.append(cone("sp", (sxs * pr(t), pr(t) * 0.82, -0.26 * t), (sxs * 0.6, 1, 0.65), h, 0.016, bend=0.7))
# spine laterali più piccole
for sxs in (-1, 1):
    for i in range(4):
        t = 0.25 + i * 0.17
        parts.append(cone("sp", (sxs * pr(t) * 0.8, pr(t) * 0.35, -0.26 * t), (sxs, 0.5, 0.35), 0.018, 0.007, bend=0.3))
# denti sul bordo interno del dito fisso (verso l'alto, contro il dattilo)
for i in range(9):
    t = 0.1 + i * 0.09
    p = Vector(ffp(t))
    parts.append(cone("dente", (p.x, p.y + ffr(t) * 0.55, p.z), (0, 1, -0.35), 0.024 * (1.0 - t * 0.55), 0.009, bend=-0.3))
# spine sul bordo esterno del dito fisso
for i in range(4):
    t = 0.2 + i * 0.17
    p = Vector(ffp(t))
    parts.append(cone("sp", (p.x, p.y - ffr(t) * 0.6, p.z), (0, -1, 0.5), 0.025 * (1.0 - t * 0.5), 0.009, bend=0.6))
axis = [Vector(pp(i / 60)) for i in range(61)] + [Vector(ffp(i / 60)) for i in range(61)]
def prop_r(t):
    return 0.05
ob = fuse("propodo", parts, target=7000, seed=2)
paint(ob, axis, lambda t: (pr(t * 2) if t < 0.5 else ffr((t - 0.5) * 2)), tip_from=0.85, teeth_side=1, teeth_from=0.5)
bake(ob, "propodo")
export(ob, "propodo.glb")

# ---------------------------------------------------------------- dattilo: dito mobile
clear()
dp = lambda t: bent(0.38, -0.10, t)
dr = lambda t: (0.046 + (0.003 - 0.046) * t ** 1.2) * (1.0 + 0.2 * math.sin(t * math.pi))
parts = [tube("dattilo", dp, capped(dr, 0.14), n=48, seg=32, sx=0.62)]
for i in range(6):
    t = 0.1 + i * 0.13
    p = Vector(dp(t))
    parts.append(cone("sp", (p.x, p.y + dr(t) * 0.75, p.z), (0, 1, 0.7), 0.04 * (1.0 - t * 0.6), 0.013, bend=0.7))
for i in range(9):
    t = 0.1 + i * 0.09
    p = Vector(dp(t))
    parts.append(cone("dente", (p.x, p.y - dr(t) * 0.55, p.z), (0, -1, -0.35), 0.022 * (1.0 - t * 0.55), 0.009, bend=-0.3))
ob = fuse("dattilo", parts, target=4000, seed=3)
paint(ob, [Vector(dp(i / 60)) for i in range(61)], dr, tip_from=0.8, teeth_side=-1)
bake(ob, "dattilo")
export(ob, "dattilo.glb")
print("CHELA FATTA")
