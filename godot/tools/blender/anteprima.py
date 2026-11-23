# Anteprima della chela esportata: la monta con i perni del gioco e fa un render.
#   blender -b --python godot/tools/blender/anteprima.py -- USCITA.png [apertura]
import bpy, os, sys, math
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
out = args[0] if args else "/tmp/chela.png"
open_a = float(args[1]) if len(args) > 1 else 0.35
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "chela")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()


def G(x, y, z):
    return Vector((x, -z, y))


mat = bpy.data.materials.new("guscio")
mat.use_nodes = True
nt = mat.node_tree
bsdf = nt.nodes["Principled BSDF"]
vc = nt.nodes.new("ShaderNodeVertexColor")
vc.layer_name = ""   # impostato dopo l'import con il nome vero
nt.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.32
bsdf.inputs["Coat Weight"].default_value = 0.5   # guscio bagnato


def load(name, pos, parent=None, rot=None):
    bpy.ops.import_scene.gltf(filepath=os.path.join(D, name + ".glb"))
    ob = bpy.context.selected_objects[0]
    if ob.data.color_attributes:
        vc.layer_name = ob.data.color_attributes[0].name
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    e = bpy.data.objects.new(name + "_perno", None)
    bpy.context.collection.objects.link(e)
    e.location = pos
    if parent:
        e.parent = parent
    if rot:
        e.rotation_euler = rot
    ob.parent = e
    ob.location = (0, 0, 0)
    return e


c = load("carpo", G(0, 0, -0.03))
p = load("propodo", G(0, 0, -0.128), c)
d = load("dattilo", G(0, 0.05, -0.19), p, rot=(open_a, 0, 0))
extra = args[2] if len(args) > 2 else ""
if extra:
    # pezzi meccanici della forma 2 o 3, montati sul propodo
    met = bpy.data.materials.new("metallo")
    met.use_nodes = True
    mb = met.node_tree.nodes["Principled BSDF"]
    mvc = met.node_tree.nodes.new("ShaderNodeVertexColor")
    met.node_tree.links.new(mvc.outputs["Color"], mb.inputs["Base Color"])
    mb.inputs["Metallic"].default_value = 0.55
    mb.inputs["Roughness"].default_value = 0.45
    bpy.ops.import_scene.gltf(filepath=os.path.join(D, extra + ".glb"))
    xo = bpy.context.selected_objects[0]
    if xo.data.color_attributes:
        mvc.layer_name = xo.data.color_attributes[0].name
    xo.data.materials.clear()
    xo.data.materials.append(met)
    xo.parent = p
    xo.location = (0, 0, 0)

cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
bpy.context.collection.objects.link(cam)
cam.location = (0.55, 0.2, 0.28)
look = Vector((0, 0.32, 0.02))
cam.rotation_euler = (look - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.lens = 45
bpy.context.scene.camera = cam
for loc, en in (((1.5, -1.0, 2.0), 900.0), ((-1.5, 1.5, 0.5), 300.0)):
    l = bpy.data.objects.new("luce", bpy.data.lights.new("luce", "AREA"))
    l.data.energy = en
    l.data.size = 1.5
    bpy.context.collection.objects.link(l)
    l.location = loc
    l.rotation_euler = (Vector((0, 0.3, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
w = bpy.data.worlds.new("w")
w.color = (0.18, 0.19, 0.2)
bpy.context.scene.world = w
sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
sc.render.resolution_x = 1000
sc.render.resolution_y = 650
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
print("ANTEPRIMA", out)
