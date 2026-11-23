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

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "mostri")
os.makedirs(OUT, exist_ok=True)

# tipo: macro MPFB, triangoli, pelle, maglia, pantaloni
TIPI = {
    "contadino":  ({"gender": 1.0, "age": 0.7, "muscle": 0.45, "weight": 0.5}, 3500, (0.55, 0.55, 0.47), (0.42, 0.12, 0.08), (0.18, 0.22, 0.3)),
    "annegato":   ({"gender": 1.0, "age": 0.5, "muscle": 0.3, "weight": 0.6}, 3500, (0.52, 0.6, 0.6), (0.55, 0.55, 0.5), (0.12, 0.2, 0.3)),
    "corridore":  ({"gender": 0.0, "age": 0.35, "muscle": 0.5, "weight": 0.25}, 3500, (0.55, 0.5, 0.45), (0.12, 0.14, 0.22), (0.1, 0.11, 0.15)),
    "gonfio":     ({"gender": 1.0, "age": 0.6, "muscle": 0.1, "weight": 1.0}, 3500, (0.45, 0.52, 0.38), (0.3, 0.33, 0.25), (0.2, 0.18, 0.14)),
    "bufalaro":   ({"gender": 1.0, "age": 0.55, "muscle": 1.0, "weight": 1.0, "height": 1.0}, 9000, (0.45, 0.52, 0.38), (0.3, 0.33, 0.25), (0.2, 0.18, 0.14)),
    "signora":    ({"gender": 1.0, "age": 0.8, "muscle": 0.15, "weight": 0.0, "height": 1.0}, 9000, (0.42, 0.47, 0.36), (0.28, 0.1, 0.08), (0.14, 0.12, 0.09)),
    "campanaro":  ({"gender": 1.0, "age": 0.6, "muscle": 0.8, "weight": 0.6, "height": 1.0}, 9000, (0.4, 0.42, 0.42), (0.07, 0.065, 0.06), (0.12, 0.1, 0.1)),
}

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


def build(tipo):
    macro_extra, tris, skin, shirt, pants = TIPI[tipo]
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    macro = TargetService.get_default_macro_info_dict()
    macro.update(macro_extra)
    body = HumanService.create_human(macro_detail_dict=macro, scale=0.1)
    rig = HumanService.add_builtin_rig(body, "game_engine", import_weights=True)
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
    for m in list(body.modifiers):
        if m.type == "ARMATURE":
            bpy.ops.object.modifier_apply(modifier=m.name)
    # giunture nella posa nuova
    joints = {}
    for part, bone in GIUNTURA.items():
        pb = rig.pose.bones[bone]
        joints[part] = (rig.matrix_world @ pb.head).copy()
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
        c = c * (1.0 - dirt * 0.35) * 1.35   # più chiaro: nel gioco le luci sono deboli e c'è nebbia
        if part == "head" and p.y < joints["head"].y - 0.05 and abs(p.x) < 0.03 and p.z < joints["head"].z + 0.06:
            c = c * 0.4   # bocca scura
        cl = lin(c)
        col.data[v.index].color = (cl.x, cl.y, cl.z, 1.0)
    # alleggerisci tutto il corpo
    dec = body.modifiers.new("dec", "DECIMATE")
    dec.ratio = min(1.0, tris / max(1, len(me.polygons) * 2))
    bpy.ops.object.modifier_apply(modifier="dec")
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
    if tipo == "campanaro":
        pieces.pop("head", None)   # la testa è la sua campana (accessorio del gioco)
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
    with open(os.path.join(OUT, tipo + ".json"), "w") as fh:
        json.dump(data, fh, indent=1)
    print("MOSTRO", tipo, sum(len(o.data.polygons) for o in objs), "facce,", len(objs), "pezzi")


args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for t in (args or list(TIPI)):
    build(t)
print("MOSTRI FATTI")
