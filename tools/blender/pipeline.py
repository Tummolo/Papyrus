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
       "pbr_cemento": ("concrete_layers", 2.2, 0.0), "pbr_serranda": ("rusted_shutter", 2.4, 0.4)}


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
    globals()[ricetta]()
    rifinisci(crea_oggetti(), out, prev, ident, int(budget))


a = sys.argv[sys.argv.index("--") + 1:]
{"importa": importa, "costruisci": costruisci}[a[0]](*a[1:])
