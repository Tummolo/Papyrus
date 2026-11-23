# Papyrus — mano sinistra realistica da MPFB (MakeHuman per Blender, output CC0), con scheletro delle dita.
#   blender -b --python godot/tools/blender/mano.py
# Serve l'estensione MPFB (blender --online-mode --command extension install --enable mpfb).
# Esporta godot/assets/mano/mano.glb: avambraccio corto + mano + dita, pelle sporca nei colori dei vertici,
# ossa lowerarm_l, hand_l e falangi (le anima viewmodel.gd: pugno, gesti, tic).
# Sistema della mano in Godot: polso nell'origine, dita verso -Z, dorso verso +Y, pollice verso +X
# (in Blender: dita +Y, dorso +Z, pollice +X).
import bpy, bmesh, math, os
from mathutils import Vector, Matrix, noise
from bl_ext.blender_org.mpfb.services.humanservice import HumanService
from bl_ext.blender_org.mpfb.services.targetservice import TargetService

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "mano")
os.makedirs(OUT, exist_ok=True)
KEEP_BONES = {"lowerarm_l", "hand_l"} | {f"{f}_0{i}_l" for f in ("index", "middle", "ring", "pinky", "thumb") for i in (1, 2, 3)}

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
macro = TargetService.get_default_macro_info_dict()
macro.update({"gender": 1.0, "age": 0.55, "muscle": 0.6, "weight": 0.45})
body = HumanService.create_human(macro_detail_dict=macro, scale=0.1)
rig = HumanService.add_builtin_rig(body, "game_engine", import_weights=True)

# forma definitiva: applica i target (shape key) e togli la geometria di aiuto
bpy.context.view_layer.objects.active = body
body.select_set(True)
if body.data.shape_keys:
    bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
for m in list(body.modifiers):
    if m.type == "MASK":
        bpy.ops.object.modifier_apply(modifier=m.name)

# ossa nello spazio del mondo
def bone_head(name):
    return rig.matrix_world @ rig.data.bones[name].head_local

wrist = bone_head("hand_l")
fwd = (bone_head("middle_01_l") - wrist).normalized()
across = (bone_head("index_01_l") - bone_head("pinky_01_l")).normalized()
up = across.cross(fwd).normalized()
if up.z < 0:   # il dorso della mano deve guardare in alto (braccio a "A", palmo verso il corpo)
    up = -up
side = fwd.cross(up).normalized()
if side.dot(across) < 0:
    side = -side

# tieni solo i vertici della mano e di un tratto di avambraccio
idx = {g.index: g.name for g in body.vertex_groups}
bm = bmesh.new()
bm.from_mesh(body.data)
deform = bm.verts.layers.deform.active
drop = []
for v in bm.verts:
    best, bw = None, 0.0
    for gi, w in v[deform].items():
        n = idx.get(gi, "")
        if w > bw and n in KEEP_BONES | {"upperarm_l", "spine_03", "clavicle_l"} | {g for g in idx.values() if g.endswith("_r")}:
            best, bw = n, w
    p = body.matrix_world @ v.co
    along = (p - wrist).dot(fwd)
    if best not in KEEP_BONES or along < -0.13:
        drop.append(v)
bmesh.ops.delete(bm, geom=drop, context="VERTS")
bm.to_mesh(body.data)
bm.free()
print("MANO vertici", len(body.data.vertices))

# colori della pelle: incarnato, fango su dorso e nocche, unghie, vene
me = body.data
col = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
me.color_attributes.active_color = col
skin = Vector((0.74, 0.56, 0.45))
mud = Vector((0.24, 0.19, 0.13))
nail = Vector((0.86, 0.74, 0.68))
vein = Vector((0.5, 0.48, 0.55))
tips = {f"{f}_03_l" for f in ("index", "middle", "ring", "pinky", "thumb")}
tip_heads = {t: bone_head(t) for t in tips}
for v in me.vertices:
    p = body.matrix_world @ v.co
    n = (body.matrix_world.to_3x3() @ v.normal).normalized()
    c = skin * (0.9 + 0.2 * (noise.noise(p * 80.0) * 0.5 + 0.5))
    back = max(0.0, n.dot(up))
    dirt = max(0.0, noise.noise(p * 22.0 + Vector((5, 2, 1)))) * 1.6 + max(0.0, noise.noise(p * 90.0)) * 0.5
    c = c.lerp(mud, min(0.85, dirt * (0.35 + 0.65 * back)))
    if back > 0.4 and abs(noise.noise(p * 35.0 + Vector((1, 9, 3)))) < 0.04 and (p - wrist).dot(fwd) < 0.06:
        c = c.lerp(vein, 0.35)
    for t, h in tip_heads.items():
        if (p - h).dot(fwd) > 0.008 and back > 0.55 and (p - h).length < 0.03:
            c = nail * (0.9 + 0.1 * noise.noise(p * 200.0))
    c = Vector(tuple(x ** 2.2 for x in c))   # lineare per glTF
    col.data[v.index].color = (c.x, c.y, c.z, 1.0)

# togli le ossa che non servono
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for eb in list(rig.data.edit_bones):
    if eb.name not in KEEP_BONES:
        for ch in eb.children:
            ch.use_connect = False
        rig.data.edit_bones.remove(eb)
bpy.ops.object.mode_set(mode="OBJECT")
for g in list(body.vertex_groups):
    if g.name not in KEEP_BONES:
        body.vertex_groups.remove(g)

# porta tutto nel sistema della mano: polso in origine, dita +Y, dorso +Z, pollice +X (Blender)
basis = Matrix((side, fwd, up)).transposed()      # colonne: dove vanno X, Y, Z della mano nel mondo
to_hand = (Matrix.Translation(wrist) @ basis.to_4x4()).inverted()
for ob in (rig, body):
    ob.matrix_world = to_hand @ ob.matrix_world
bpy.ops.object.select_all(action="DESELECT")
for ob in (rig, body):
    ob.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.shade_smooth()

bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "mano.glb"), export_format="GLB", use_selection=True,
                          export_vertex_color="ACTIVE", export_normals=True, export_materials="NONE",
                          export_skins=True, export_animations=False, export_yup=True)
print("MANO FATTA", len(body.data.vertices), "vertici,", len(rig.data.bones), "ossa:", [b.name for b in rig.data.bones])
