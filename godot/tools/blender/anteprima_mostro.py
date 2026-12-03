# Anteprima di un mostro esportato: rimonta i pezzi sulle giunture (come creatures.gd) e fa tre render.
#   blender -b --python godot/tools/blender/anteprima_mostro.py -- tipo cartella_uscita
import bpy, os, sys, json, math
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
tipo, out = args[0], args[1]
D = os.environ.get("PAPYRUS_MOSTRI_OUT", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "mostri"))
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
J = json.load(open(os.path.join(D, tipo + ".json")))
bpy.ops.import_scene.gltf(filepath=os.path.join(D, tipo + ".glb"))
mat = bpy.data.materials.new("pelle")
mat.use_nodes = True
nt = mat.node_tree
tex = nt.nodes.new("ShaderNodeTexImage")
alb = os.path.join(D, tipo + "_albedo.png")
if os.path.exists(alb):
    tex.image = bpy.data.images.load(alb)
    nt.links.new(tex.outputs["Color"], nt.nodes["Principled BSDF"].inputs["Base Color"])
nt.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.7
for ob in list(bpy.context.scene.objects):
    if ob.type != "MESH":
        continue
    name = ob.name.split(".")[0]
    if ob.parent is not None and ob.parent.type == "EMPTY":
        name = ob.parent.name.split(".")[0] if name not in J else name
    if name in J:
        g = J[name]
        ob.matrix_world.translation = Vector((g[0], -g[2], g[1]))
    ob.data.materials.clear()
    ob.data.materials.append(mat)
sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE_NEXT"
sc.render.resolution_x, sc.render.resolution_y = 600, 740
sc.eevee.taa_render_samples = 4
sc.world = bpy.data.worlds.new("w")
sc.world.use_nodes = True
sc.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.35, 0.36, 0.38, 1)
for e, rot in ((3.0, (0.9, 0.2, -0.6)), (1.5, (1.2, -0.3, 2.4))):
    bpy.ops.object.light_add(type="SUN", rotation=rot)
    bpy.context.object.data.energy = e
h = J["head"][1] * 1.08
cam_d = bpy.data.cameras.new("c")
cam = bpy.data.objects.new("c", cam_d)
sc.collection.objects.link(cam)
sc.camera = cam
for nome, ang, dist, z, foc in (("fronte", 0.0, 4.2, h * 0.55, 50), ("tre_quarti", 0.75, 4.2, h * 0.55, 50), ("volto", 0.25, 1.6, h * 0.92, 50)):
    tgt = Vector((0, 0, z))
    cam.location = tgt + Vector((math.sin(ang) * dist, math.cos(ang) * dist, 0.15))   # il mostro esportato guarda verso +Y
    cam.rotation_euler = (tgt - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam_d.lens = foc
    sc.render.filepath = os.path.join(out, f"{tipo}_{nome}.png")
    bpy.ops.render.render(write_still=True)
print("ANTEPRIMA", tipo)
