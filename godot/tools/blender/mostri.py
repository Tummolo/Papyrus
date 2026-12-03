# Papyrus — corpi realistici di zombie e boss da MPFB (output CC0), divisi in pezzi per giuntura.
#   blender -b --python godot/tools/blender/mostri.py [-- tipo1 tipo2 ...]
# Per ogni tipo esporta godot/assets/mostri/<tipo>.glb con un oggetto per giuntura (hips, spine, neck, head,
# arm_l/r, fore_l/r, leg_l/r, shin_l/r), ognuno con l'origine sulla giuntura, e <tipo>.json con le posizioni
# delle giunture (coordinate Godot, personaggio rivolto verso -Z). creatures.gd li monta sulle giunture
# animate da codice al posto delle capsule. Colori nei vertici (lineari): pelle livida, vestiti strappati, sangue.
import bpy, bmesh, math, os, sys, json, random
from mathutils import Vector, Matrix, noise
from bl_ext.blender_org.mpfb.services.humanservice import HumanService
from bl_ext.blender_org.mpfb.services.targetservice import TargetService
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boss   # i tre boss: deformazioni, pelle e parti modellate (boss.py)

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "mostri")
# Proposte che non toccano il gioco: PAPYRUS_MOSTRI_OUT=cartella PAPYRUS_VARIANTE=scarno (Mattew di storia.md BOSS-02)
OUT = os.environ.get("PAPYRUS_MOSTRI_OUT", OUT)
VARIANTE = os.environ.get("PAPYRUS_VARIANTE", "")
os.makedirs(OUT, exist_ok=True)

# tipo: macro MPFB, triangoli, pelle, maglia, pantaloni
TIPI = {
    "contadino":  ({"gender": 1.0, "age": 0.7, "muscle": 0.45, "weight": 0.5}, 3500, (0.55, 0.55, 0.47), (0.42, 0.12, 0.08), (0.18, 0.22, 0.3)),
    "annegato":   ({"gender": 1.0, "age": 0.5, "muscle": 0.3, "weight": 0.6}, 3500, (0.52, 0.6, 0.6), (0.55, 0.55, 0.5), (0.12, 0.2, 0.3)),
    "corridore":  ({"gender": 0.0, "age": 0.35, "muscle": 0.5, "weight": 0.25}, 3500, (0.55, 0.5, 0.45), (0.12, 0.14, 0.22), (0.1, 0.11, 0.15)),
    "gonfio":     ({"gender": 1.0, "age": 0.6, "muscle": 0.1, "weight": 1.0}, 3500, (0.45, 0.52, 0.38), (0.3, 0.33, 0.25), (0.2, 0.18, 0.14)),
    "bufalaro":   ({"gender": 1.0, "age": 0.55, "muscle": 1.0, "weight": 1.0, "height": 1.0}, 16000, (0.45, 0.52, 0.38), (0.3, 0.33, 0.25), (0.2, 0.18, 0.14)),
    "signora":    ({"gender": 1.0, "age": 0.8, "muscle": 0.15, "weight": 1.0, "height": 1.0}, 16000, (0.42, 0.47, 0.36), (0.28, 0.1, 0.08), (0.14, 0.12, 0.09)),
    "campanaro":  ({"gender": 1.0, "age": 0.9, "muscle": 0.3, "weight": 0.0, "height": 1.0}, 16000, (0.4, 0.42, 0.42), (0.07, 0.065, 0.06), (0.12, 0.1, 0.1)),
    # bestie del Bosco del Circeo: corpo coperto di pelo (pelle = maglia = pantaloni), la testa è un accessorio del gioco
    "lupo":       ({"gender": 1.0, "age": 0.4, "muscle": 0.9, "weight": 0.35}, 6500, (0.2, 0.19, 0.18), (0.2, 0.19, 0.18), (0.16, 0.15, 0.14)),
    "daino":      ({"gender": 1.0, "age": 0.5, "muscle": 0.3, "weight": 0.0, "height": 1.0}, 5500, (0.36, 0.25, 0.16), (0.36, 0.25, 0.16), (0.3, 0.2, 0.12)),
    "sasquatch":  ({"gender": 1.0, "age": 0.5, "muscle": 1.0, "weight": 0.9, "height": 1.0}, 7500, (0.26, 0.18, 0.11), (0.26, 0.18, 0.11), (0.22, 0.15, 0.09)),
}

# vestiti veri dai pacchetti CC0 di MakeHuman (in ~/Library/.../mpfb/data/clothes), con una tinta (moltiplicatore)
UDATA = os.path.expanduser("~/Library/Application Support/Blender/4.5/extensions/.user/blender_org/mpfb/data/clothes")
VESTITI = {
    "contadino": (["male_worksuit01", "culturalibre_male_boots"], (0.75, 0.7, 0.6)),
    "annegato": (["toigo_fisherman_sweater", "toigo_wool_pants"], (0.55, 0.62, 0.6)),
    "corridore": (["elvs_crude_t-shirt_male", "cortu_cargo_pants", "shoes01"], (0.8, 0.8, 0.85)),
    "gonfio": (["male_worksuit01"], (0.6, 0.65, 0.5)),
    "bufalaro": (["culturalibre_male_boots"], (0.3, 0.25, 0.2)),   # a torso nudo: i finimenti sono dipinti
    "signora": (["toigo_fisherman_sweater", "toigo_wool_pants"], (0.34, 0.1, 0.09)),   # vestaglia bordeaux lurida
    "campanaro": ([], (1, 1, 1)),   # la tonaca è un accessorio del gioco
}


def add_clothes(body, tipo):
    """Aggiunge i vestiti a MPFB e ne ricava i colori dalle loro texture (sporcati). Ritorna gli oggetti."""
    names, tint = VESTITI.get(tipo, ([], (1, 1, 1)))
    out = []
    for n in names:
        f = os.path.join(UDATA, n, n + ".mhclo")
        if not os.path.exists(f):
            print("manca il vestito", n)
            continue
        before = set(bpy.context.scene.objects)
        HumanService.add_mhclo_asset(f, body, asset_type="Clothes", subdiv_levels=0, material_type="MAKESKIN")
        new = [o for o in bpy.context.scene.objects if o not in before and o.type == "MESH"]
        for ob in new:
            texcol(ob, tint)
            out.append(ob)
    # capelli veri dai pacchetti CC0 (a ciocche, sporchi), così gli zombie non sono tutti calvi
    hair, htint = CAPELLI.get(tipo, (None, (1, 1, 1)))
    if hair:
        f = os.path.join(os.path.dirname(UDATA), "hair", hair, hair + ".mhclo")
        if os.path.exists(f):
            before = set(bpy.context.scene.objects)
            HumanService.add_mhclo_asset(f, body, asset_type="Hair", subdiv_levels=0, material_type="MAKESKIN")
            for ob in [o for o in bpy.context.scene.objects if o not in before and o.type == "MESH"]:
                texcol(ob, htint)
                out.append(ob)
        else:
            print("mancano i capelli", hair)
    return out


CAPELLI = {
    "contadino": ("short02", (0.55, 0.52, 0.48)),   # grigi, radi
    "corridore": ("bob02", (0.35, 0.25, 0.18)),
    "annegato": ("long01", (0.28, 0.3, 0.26)),      # lunghi e bagnati, con le alghe
}


def texcol(ob, tint):
    """Colore nei vertici preso dalla texture del vestito (o grigio), poi tinta, sporco, fango e sangue."""
    import numpy as np
    me = ob.data
    img = None
    for m in me.materials:
        if m and m.use_nodes:
            for nd in m.node_tree.nodes:
                if nd.type == "TEX_IMAGE" and nd.image and "norm" not in nd.image.name.lower() and "_ao" not in nd.image.name.lower():
                    img = nd.image
                    break
        if img:
            break
    px = None
    if img and img.size[0] > 0:
        w, h = img.size
        px = np.empty(w * h * 4, dtype=np.float32)
        img.pixels.foreach_get(px)
        px = px.reshape(h, w, 4)
    col = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    me.color_attributes.active_color = col
    uv = me.uv_layers.active.data if me.uv_layers.active else None
    vuv = {}
    if uv:
        for poly in me.polygons:
            for li in poly.loop_indices:
                vuv[me.loops[li].vertex_index] = uv[li].uv
    for v in me.vertices:
        c = Vector((0.4, 0.4, 0.4))
        if px is not None and v.index in vuv:
            u, w2 = vuv[v.index]
            x = int((u % 1.0) * (px.shape[1] - 1))
            y = int((w2 % 1.0) * (px.shape[0] - 1))
            c = Vector(px[y, x, :3].tolist())   # già lineare
        c = Vector((c.x * tint[0], c.y * tint[1], c.z * tint[2]))
        p = v.co
        dirt = max(0.0, noise.noise(p * 14.0 + Vector((2, 5, 1)))) * 0.8
        c = c.lerp(Vector((0.05, 0.035, 0.02)), min(0.7, dirt))
        blood = max(0.0, noise.noise(p * 10.0 + Vector((9, 1, 4))) - 0.25) * 2.2
        c = c.lerp(Vector((0.09, 0.0, 0.0)), min(0.8, blood))
        col.data[v.index].color = (c.x, c.y, c.z, 1.0)


def joint_center(body, group):
    g = body.vertex_groups.get(group)
    if g is None:
        return None
    pts = [v.co for v in body.data.vertices if any(e.group == g.index for e in v.groups)]
    if not pts:
        return None
    return sum(pts, Vector()) / len(pts)


PARTE = {"pelvis": "hips", "spine_01": "spine", "spine_02": "spine", "spine_03": "spine",
         "clavicle_l": "spine", "clavicle_r": "spine", "neck_01": "neck", "head": "head",
         "upperarm_l": "arm_l", "upperarm_r": "arm_r", "lowerarm_l": "fore_l", "lowerarm_r": "fore_r",
         "hand_l": "fore_l", "hand_r": "fore_r", "thigh_l": "leg_l", "thigh_r": "leg_r",
         "calf_l": "shin_l", "calf_r": "shin_r", "foot_l": "shin_l", "foot_r": "shin_r", "ball_l": "shin_l", "ball_r": "shin_r"}
for f in ("index", "middle", "ring", "pinky", "thumb"):
    for i in (1, 2, 3):
        PARTE[f"{f}_0{i}_l"] = "fore_l"
        PARTE[f"{f}_0{i}_r"] = "fore_r"
# osso la cui testa è la giuntura di ogni pezzo
GIUNTURA = {"hips": "pelvis", "spine": "spine_01", "neck": "neck_01", "head": "head", "arm_l": "upperarm_l",
            "arm_r": "upperarm_r", "fore_l": "lowerarm_l", "fore_r": "lowerarm_r", "leg_l": "thigh_l",
            "leg_r": "thigh_r", "shin_l": "calf_l", "shin_r": "calf_r"}


def godot(v):
    """Blender -> Godot, con il personaggio girato verso -Z (MPFB guarda verso -Y di Blender = +Z di Godot)."""
    return Vector((-v.x, v.z, v.y))


def lin(c):
    return Vector(tuple(max(0.0, x) ** 2.2 for x in c))


def bake_body(low, hi, tipo, size=1024):
    """Texture (normali + colore con ombre nelle pieghe) dal corpo dettagliato a quello leggero."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 16
    bpy.ops.object.select_all(action="DESELECT")
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.006)
    bpy.ops.object.mode_set(mode="OBJECT")
    mh = bpy.data.materials.new(tipo + "_hi")
    mh.use_nodes = True
    nt = mh.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 0.06
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 300.0
    nzr = nt.nodes.new("ShaderNodeMapRange")
    nzr.inputs["To Min"].default_value = 0.8
    nzr.inputs["To Max"].default_value = 1.1
    m1 = nt.nodes.new("ShaderNodeMix")
    m1.data_type = "RGBA"
    m1.blend_type = "MULTIPLY"
    m1.inputs["Factor"].default_value = 0.9
    m2 = nt.nodes.new("ShaderNodeMix")
    m2.data_type = "RGBA"
    m2.blend_type = "MULTIPLY"
    m2.inputs["Factor"].default_value = 1.0
    nt.links.new(vc.outputs["Color"], m1.inputs["A"])
    nt.links.new(ao.outputs["AO"], m1.inputs["B"])
    nt.links.new(nz.outputs["Fac"], nzr.inputs["Value"])
    nt.links.new(m1.outputs["Result"], m2.inputs["A"])
    nt.links.new(nzr.outputs["Result"], m2.inputs["B"])
    nt.links.new(m2.outputs["Result"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    hi.data.materials.clear()
    hi.data.materials.append(mh)
    ml = bpy.data.materials.new(tipo + "_low")
    ml.use_nodes = True
    imgs = {}
    for kind in ("albedo", "normal"):
        img = bpy.data.images.new(f"{tipo}_{kind}", size, size, alpha=False)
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
        bpy.ops.object.bake(type=btype, use_selected_to_active=True, cage_extrusion=0.01, max_ray_distance=0.03, margin=6)
        img.filepath_raw = os.path.join(OUT, f"{tipo}_{kind}.png")
        img.file_format = "PNG"
        img.save()
    low.data.materials.clear()
    bpy.data.objects.remove(hi)
    print("texture", tipo)


def build(tipo):
    macro_extra, tris, skin, shirt, pants = TIPI[tipo]
    if VARIANTE == "scarno" and tipo == "signora":
        macro_extra = {"gender": 1.0, "age": 0.75, "muscle": 0.05, "weight": 0.0, "height": 1.0}
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    macro = TargetService.get_default_macro_info_dict()
    macro.update(macro_extra)
    body = HumanService.create_human(macro_detail_dict=macro, scale=0.1)
    rig = HumanService.add_builtin_rig(body, "game_engine", import_weights=True)
    clothes = add_clothes(body, tipo)
    # punti del volto (cubi delle giunture di MPFB), presi prima di togliere la geometria di aiuto
    face = {k: joint_center(body, g) for k, g in (("eye_l", "joint-l-eye"), ("eye_r", "joint-r-eye"), ("mouth", "joint-mouth"), ("jaw", "joint-jaw"))}
    bpy.context.view_layer.objects.active = body
    body.select_set(True)
    if body.data.shape_keys:
        bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
    for m in list(body.modifiers):
        if m.type == "MASK":
            bpy.ops.object.modifier_apply(modifier=m.name)
    # braccia lungo i fianchi (MPFB parte a "A"): ruota le spalle finché il braccio punta in basso
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    for side in ("l", "r"):
        pb = rig.pose.bones[f"upperarm_{side}"]
        b = rig.data.bones[f"upperarm_{side}"]
        v = (b.tail_local - b.head_local).normalized()
        down = Vector((0, 0, -1))
        q = v.rotation_difference(down)
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (b.matrix_local.to_quaternion().inverted() @ q @ b.matrix_local.to_quaternion())
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.update()
    bpy.context.view_layer.objects.active = body
    for ob in [body] + clothes:
        bpy.context.view_layer.objects.active = ob
        for m in list(ob.modifiers):
            if m.type in ("ARMATURE", "SUBSURF"):
                bpy.ops.object.modifier_apply(modifier=m.name)
        if ob.data.shape_keys:
            bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
    bpy.context.view_layer.objects.active = body
    # i punti del volto seguono la posa (la testa non si muove con la posa delle braccia)
    # giunture nella posa nuova
    joints = {}
    for part, bone in GIUNTURA.items():
        pb = rig.pose.bones[bone]
        joints[part] = (rig.matrix_world @ pb.head).copy()
    if VARIANTE == "scarno" and tipo == "signora":
        boss.shape_mattew_scarno([body] + clothes, joints, face, PARTE)
    elif tipo in boss.SHAPE:
        boss.SHAPE[tipo]([body] + clothes, joints, face, PARTE)
    # colori: pelle livida, maglia e pantaloni strappati, scarpe, sangue, sporco
    me = body.data
    col = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    me.color_attributes.active_color = col
    idx = {g.index: g.name for g in body.vertex_groups}
    owner = {}
    deform_layer = None
    bm = bmesh.new()
    bm.from_mesh(me)
    deform_layer = bm.verts.layers.deform.active
    for v in bm.verts:
        best, bw = None, 0.0
        for gi, w in v[deform_layer].items():
            n = idx.get(gi, "")
            if n in PARTE and w > bw:
                best, bw = n, w
        owner[v.index] = PARTE.get(best, "spine")
    bm.free()
    rnd = random.Random(hash(tipo) & 0xffff)
    for v in me.vertices:
        p = v.co
        part = owner[v.index]
        nz = noise.noise(p * 7.0 + Vector((rnd.random() * 9, 0, 0)))
        c = Vector(skin) * (0.85 + 0.25 * (noise.noise(p * 40.0) * 0.5 + 0.5))
        torn = noise.noise(p * 9.0 + Vector((3, 7, 1))) > 0.25   # strappi: lì si vede la pelle
        if part in ("spine", "arm_l", "arm_r") and not torn and tipo != "corridore" or (tipo == "corridore" and part in ("spine", "arm_l", "arm_r", "fore_l", "fore_r") and not torn):
            c = Vector(shirt)
            if tipo == "contadino" and (int(p.x * 40) + int(p.z * 40)) % 2 == 0:
                c = c * 0.55   # quadri della camicia
            c = c * (0.8 + 0.3 * (noise.noise(p * 60.0) * 0.5 + 0.5))
        elif part in ("hips", "leg_l", "leg_r") or (part in ("shin_l", "shin_r") and p.z > 0.12):
            if not torn or part == "hips":
                c = Vector(pants) * (0.8 + 0.3 * (noise.noise(p * 50.0) * 0.5 + 0.5))
        if part in ("shin_l", "shin_r") and p.z <= 0.12:
            c = Vector((0.06, 0.05, 0.04))   # scarpe
        # sangue: colature dal mento, chiazze sul petto e sulle mani
        blood = max(0.0, noise.noise(p * 12.0 + Vector((1, 2, 9))) - 0.2) * 2.0
        if part in ("spine", "fore_l", "fore_r", "head"):
            c = c.lerp(Vector((0.25, 0.02, 0.02)), min(0.85, blood))
        dirt = max(0.0, noise.noise(p * 18.0 + Vector((4, 4, 4)))) * 0.5
        c = c * (1.0 - dirt * 0.35)
        hj = joints["head"]
        # bocca: piccola zona scura davanti, sotto il naso (MPFB guarda verso -Y in Blender)
        if part == "head" and abs(p.x) < 0.022 and hj.z + 0.035 < p.z < hj.z + 0.06 and p.y < hj.y - 0.08:
            c = c * 0.45
        if tipo == "signora" and noise.noise(p * 9.0 + Vector((5, 5, 5))) > 0.15:
            c = Vector((0.22, 0.3, 0.06)) * (0.8 + 0.4 * (noise.noise(p * 70.0) * 0.5 + 0.5))   # melma delle piscine
        cl = lin(c)
        col.data[v.index].color = (cl.x, cl.y, cl.z, 1.0)
    # volto: orbite scure e insanguinate, occhi lattiginosi, bocca spalancata e nera, sangue colato dal mento
    col = me.color_attributes["Col"]
    mouth = face.get("mouth")
    for v in me.vertices:
        p = v.co
        c = Vector(col.data[v.index].color[:3])
        for k in ("eye_l", "eye_r"):
            e = face.get(k)
            if e is None:
                continue
            d = (p - e).length
            if d < 0.028:
                c = c.lerp(Vector((0.03, 0.0, 0.0)), min(1.0, (0.028 - d) / 0.012))   # orbita
            if d < 0.012:
                c = Vector((0.55, 0.55, 0.48))   # occhio lattiginoso
        if mouth is not None:
            dm = Vector(((p.x - mouth.x) / 0.03, (p.z - mouth.z) / 0.018, 0)).length
            if dm < 1.0 and p.y < mouth.y + 0.01:
                c = Vector((0.01, 0.0, 0.0))
                v.co.z -= (1.0 - dm) * 0.012   # mascella che cede: bocca aperta
            elif dm < 2.6 and p.z < mouth.z and abs(p.x - mouth.x) < 0.02 + 0.01 * noise.noise(p * 80.0):
                c = c.lerp(Vector((0.12, 0.0, 0.0)), 0.75)   # sangue colato
        col.data[v.index].color = (c.x, c.y, c.z, 1.0)
    if tipo in boss.COLOR:
        boss.COLOR[tipo](body, joints, face, PARTE)
    if tipo in boss.CLOTH:
        for ob in clothes:
            boss.CLOTH[tipo](ob)
    # vestiti uniti al corpo: le ossa (gruppi di vertici) hanno gli stessi nomi
    if clothes:
        bpy.ops.object.select_all(action="DESELECT")
        for ob in clothes:
            for m in list(ob.modifiers):
                ob.modifiers.remove(m)
            ob.select_set(True)
        body.select_set(True)
        bpy.context.view_layer.objects.active = body
        bpy.ops.object.join()
        me = body.data
    if tipo in boss.PARTS:
        boss.PARTS[tipo](body, joints, face, PARTE)
        me = body.data
    if tipo in boss.ZPARTS:
        boss.ZPARTS[tipo](body, joints, face, PARTE)
        me = body.data
    # copia ad alta definizione con rughe e pori, per le texture
    hi = body.copy()
    hi.data = body.data.copy()
    bpy.context.collection.objects.link(hi)
    for g in list(hi.vertex_groups):
        hi.vertex_groups.remove(g)
    bpy.context.view_layer.objects.active = hi
    sub = hi.modifiers.new("sub", "SUBSURF")
    sub.levels = 1
    bpy.ops.object.modifier_apply(modifier="sub")
    wr = bpy.data.textures.new(tipo + "_rughe", "CLOUDS")
    wr.noise_scale = 0.008
    dd = hi.modifiers.new("rughe", "DISPLACE")
    dd.texture = wr
    dd.strength = 0.0025
    bpy.ops.object.modifier_apply(modifier="rughe")
    bpy.context.view_layer.objects.active = body
    # alleggerisci tutto il corpo
    dec = body.modifiers.new("dec", "DECIMATE")
    dec.ratio = min(1.0, tris / max(1, len(me.polygons) * 2))
    bpy.ops.object.modifier_apply(modifier="dec")
    bake_body(body, hi, tipo)
    # dividi in pezzi per giuntura (rigidi: li muove il codice del gioco)
    owner2 = {}
    bm = bmesh.new()
    bm.from_mesh(body.data)
    dl = bm.verts.layers.deform.active
    idx = {g.index: g.name for g in body.vertex_groups}
    pieces = {}
    for f in bm.faces:
        votes = {}
        for v in f.verts:
            best, bw = None, 0.0
            for gi, w in v[dl].items():
                n = idx.get(gi, "")
                if n in PARTE and w > bw:
                    best, bw = n, w
            pp = PARTE.get(best, "spine")
            votes[pp] = votes.get(pp, 0) + 1
        part = max(votes, key=votes.get)
        pieces.setdefault(part, []).append(f.index)
    bm.free()
    if "head" in pieces and not pieces["head"]:
        pieces.pop("head")   # la testa è la sua campana (accessorio del gioco)
    objs = []
    for part, faces in pieces.items():
        cp = body.copy()
        cp.data = body.data.copy()
        bpy.context.collection.objects.link(cp)
        bm = bmesh.new()
        bm.from_mesh(cp.data)
        keep = set(faces)
        bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index not in keep], context="FACES")
        # origine sulla giuntura, coordinate Godot (rivolto a -Z): x -> -x, y <-> z
        j = joints[part]
        for v in bm.verts:
            g = godot(v.co) - godot(j)
            v.co = Vector((g.x, -g.z, g.y))   # torna in Blender: l'esportatore glTF rifà (x, z, -y)
        bm.to_mesh(cp.data)
        bm.free()
        for g in list(cp.vertex_groups):
            cp.vertex_groups.remove(g)
        cp.modifiers.clear()
        cp.name = part
        cp.location = (0, 0, 0)
        objs.append(cp)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.shade_smooth()
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, tipo + ".glb"), export_format="GLB", use_selection=True,
                              export_vertex_color="ACTIVE", export_normals=True, export_materials="NONE", export_yup=True)
    data = {k: list(godot(v)) for k, v in joints.items()}
    if tipo in boss.PARTS:
        data["boss_v2"] = [1, 1, 1]   # modello completo: niente accessori a capsule nel gioco   # il gioco non aggiunge più gli accessori fatti a capsule
    with open(os.path.join(OUT, tipo + ".json"), "w") as fh:
        json.dump(data, fh, indent=1)
    print("MOSTRO", tipo, sum(len(o.data.polygons) for o in objs), "facce,", len(objs), "pezzi")


args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for t in (args or list(TIPI)):
    build(t)
print("MOSTRI FATTI")
