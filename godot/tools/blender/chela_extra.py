# Papyrus — pezzi meccanici delle forme 2 e 3 della chela (storia.md SYS-CLAW-03), come nel concept.
#   blender -b --python godot/tools/blender/chela_extra.py
# doppietta.glb: due canne d'acciaio arrugginito sopra il guscio, fascette, blocco con viti, pompa, portacartucce.
# lanciafiamme.glb: bombola sul polso, valvola e manometro, tubi fino all'ugello tra le pinze, filo di ferro avvolto.
# Coordinate del propodo in Godot (Y su, -Z avanti), convertite in Blender. Colori nei vertici (lineari).
import bpy, bmesh, math, os
from mathutils import Vector, Matrix, noise

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "chela")
os.makedirs(OUT, exist_ok=True)


def G(x, y, z):
    return Vector((x, -z, y))


def lin(c):
    return tuple(x ** 2.2 for x in c)


STEEL = (0.24, 0.23, 0.22)
RUST = (0.42, 0.19, 0.08)
BRASS = (0.78, 0.6, 0.28)
RED = (0.62, 0.08, 0.06)
WOOD = (0.3, 0.18, 0.1)
RUBBER = (0.08, 0.07, 0.07)
WIRE = (0.25, 0.22, 0.2)
GAUGE = (0.85, 0.83, 0.75)


def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()


def colorize(ob, base, rust=0.0):
    me = ob.data
    col = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    me.color_attributes.active_color = col
    for v in me.vertices:
        p = ob.matrix_world @ v.co
        n = noise.noise(p * 140.0) * 0.5 + 0.5
        c = Vector(base)
        if rust > 0.0:
            # chiazze di ruggine grandi + puntinatura fine
            r = (max(0.0, noise.noise(p * 60.0 + Vector((3, 1, 2)))) * 1.8 + max(0.0, noise.noise(p * 260.0)) * 0.8) * rust
            c = c.lerp(Vector(RUST), min(1.0, r))
        grime = max(0.0, noise.noise(p * 25.0 + Vector((7, 2, 5))))   # sporco scuro
        c = c * (0.7 + 0.4 * n) * (1.0 - 0.45 * grime)
        col.data[v.index].color = (*lin(c), 1.0)


def bevel(ob, w=0.002):
    m = ob.modifiers.new("bev", "BEVEL")
    m.width = w
    m.segments = 2
    m.limit_method = "ANGLE"


def cyl(pos, length, r, axis="z", color=STEEL, rust=0.0, seg=20, r2=None):
    """Cilindro nel sistema Godot, asse lungo X/Y/Z di Godot, centrato su pos."""
    bpy.ops.mesh.primitive_cone_add(vertices=seg, radius1=r, radius2=r if r2 is None else r2, depth=length)
    ob = bpy.context.active_object
    if axis == "z":    # asse Z di Godot = -Y di Blender
        ob.rotation_euler = (math.pi / 2, 0, 0)
    elif axis == "x":
        ob.rotation_euler = (0, math.pi / 2, 0)
    ob.location = G(*pos)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    bevel(ob, min(0.002, r * 0.3))
    colorize(ob, color, rust)
    return ob


def box(pos, size, color=STEEL, rust=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    ob = bpy.context.active_object
    ob.scale = (size[0], size[2], size[1])   # Godot (x, y, z) -> Blender (x, z, y)
    ob.location = G(*pos)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bevel(ob, 0.002)
    colorize(ob, color, rust)
    return ob


def ring(pos, rx, ry, thick, color=STEEL, rust=0.3):
    """Fascetta ellittica attorno all'asse Z di Godot (il guscio)."""
    bpy.ops.mesh.primitive_torus_add(major_radius=1.0, minor_radius=thick, major_segments=32, minor_segments=6)
    ob = bpy.context.active_object
    ob.rotation_euler = (math.pi / 2, 0, 0)
    ob.scale = (rx, ry, 1.0)   # assi locali: il cerchio sta in X/Y locali (Y locale diventa l'alto dopo la rotazione)
    ob.location = G(*pos)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    colorize(ob, color, rust)
    return ob


def hose(points, r, color=RUBBER, seg=10):
    """Tubo morbido lungo una curva (punti Godot)."""
    cu = bpy.data.curves.new("tubo", "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = r
    cu.bevel_resolution = 3
    sp = cu.splines.new("BEZIER")
    sp.bezier_points.add(len(points) - 1)
    for i, p in enumerate(points):
        bp = sp.bezier_points[i]
        bp.co = G(*p)
        bp.handle_left_type = bp.handle_right_type = "AUTO"
    ob = bpy.data.objects.new("tubo", cu)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.convert(target="MESH")
    ob = bpy.context.active_object
    colorize(ob, color)
    return ob


def coil(center, rx, ry, z0, z1, turns, r, color=WIRE):
    """Filo di ferro avvolto attorno al guscio (asse Z di Godot)."""
    pts = []
    n = int(turns * 16)
    for i in range(n + 1):
        t = i / n
        a = t * turns * 2 * math.pi
        pts.append((center[0] + math.cos(a) * rx, center[1] + math.sin(a) * ry, z0 + (z1 - z0) * t))
    return hose(pts, r, color, seg=6)


def export(fname):
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.ops.object.join()
    ob = bpy.context.active_object
    bpy.ops.object.shade_auto_smooth(angle=math.radians(40)) if hasattr(bpy.ops.object, "shade_auto_smooth") else bpy.ops.object.shade_smooth()
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, fname), export_format="GLB", use_selection=True,
                              export_vertex_color="ACTIVE", export_normals=True, export_materials="NONE", export_yup=True)
    print("esportato", fname, len(ob.data.polygons), "facce")


# ---------------------------------------------------------------- doppietta (forma 2)
clear()
Y = 0.13   # sopra la fila di spine del guscio
for sx in (-1, 1):
    cyl((sx * 0.024, Y, -0.24), 0.42, 0.021, color=STEEL, rust=0.9)                 # canna
    cyl((sx * 0.024, Y, -0.452), 0.006, 0.014, color=RUBBER)                       # bocca scura
    cyl((sx * 0.024, Y, -0.04), 0.03, 0.025, color=STEEL, rust=0.4)                # culatta
box((0.0, Y - 0.005, -0.02), (0.075, 0.045, 0.07), color=STEEL, rust=0.5)          # blocco/carcassa
for sx in (-1, 1):
    for z in (-0.0, -0.04):
        cyl((sx * 0.039, Y, z - 0.005), 0.012, 0.0045, axis="x", color=BRASS)       # viti
cyl((0.0, Y - 0.037, -0.3), 0.11, 0.019, color=WOOD, rust=0.0)                    # pompa sotto le canne
for z in (-0.27, -0.33):
    ring((0.0, Y - 0.037, z), 0.021, 0.021, 0.003, color=STEEL, rust=0.3)
# staffe che scendono sul guscio e fascette che lo stringono
for z in (-0.09, -0.2):
    box((0.0, Y - 0.04, z), (0.02, 0.06, 0.016), color=STEEL, rust=0.6)
    ring((0.0, 0.0, z), 0.08, 0.1, 0.0065, color=STEEL, rust=0.8)
# portacartucce sul fianco destro con tre cartucce rosse
box((0.082, 0.025, -0.1), (0.012, 0.05, 0.1), color=RUBBER)
for i in range(3):
    z = -0.065 - i * 0.034
    cyl((0.094, 0.025, z), 0.05, 0.0115, axis="y", color=RED)
    cyl((0.094, -0.002, z), 0.008, 0.012, axis="y", color=BRASS)
# molla e filo dal blocco al portacartucce
hose([(0.03, Y - 0.02, -0.01), (0.07, 0.08, -0.03), (0.088, 0.05, -0.06)], 0.0025, color=WIRE)
export("doppietta.glb")

# ---------------------------------------------------------------- lanciafiamme (forma 3)
clear()
T = (0.105, 0.0, 0.07)   # bombola sul polso, lato destro
cyl(T, 0.15, 0.04, color=STEEL, rust=0.7)
for dz in (-0.075, 0.075):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.04, segments=20, ring_count=10)
    s = bpy.context.active_object
    s.scale = (1, 0.5, 1)
    s.location = G(T[0], T[1], T[2] + dz)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    colorize(s, STEEL, 0.7)
for dz in (-0.04, 0.04):
    ring((T[0], T[1], T[2] + dz), 0.042, 0.042, 0.004, color=STEEL, rust=0.4)
cyl((T[0], T[1] + 0.05, T[2] - 0.02), 0.03, 0.009, axis="y", color=BRASS)           # valvola
cyl((T[0], T[1] + 0.07, T[2] - 0.02), 0.008, 0.016, axis="y", color=RED)            # manopola
cyl((T[0] + 0.03, T[1] + 0.025, T[2] + 0.03), 0.01, 0.017, axis="x", color=BRASS)   # manometro
cyl((T[0] + 0.036, T[1] + 0.025, T[2] + 0.03), 0.002, 0.014, axis="x", color=GAUGE)
# cinghie che tengono la bombola al guscio
for dz in (-0.03, 0.05):
    ring((0.045, 0.0, T[2] + dz), 0.1, 0.075, 0.005, color=RUBBER, rust=0.0)
# tubi dalla valvola all'ugello tra le pinze
hose([(T[0], T[1] + 0.05, T[2] - 0.02), (0.1, 0.09, -0.06), (0.06, 0.1, -0.2), (0.02, 0.07, -0.33), (0.0, 0.035, -0.4)], 0.008, color=RUBBER)
hose([(T[0] - 0.02, T[1] - 0.03, T[2] - 0.07), (0.09, -0.06, -0.08), (0.05, -0.07, -0.22), (0.0, 0.0, -0.36)], 0.0055, color=RUBBER)
cyl((0.0, 0.03, -0.415), 0.05, 0.011, color=BRASS, r2=0.008)                         # ugello
# filo di ferro avvolto sul guscio
coil((0.0, 0.0), 0.08, 0.098, -0.06, -0.2, 3.5, 0.0022)
export("lanciafiamme.glb")
# ---------------------------------------------------------------- cecchino (forma 4): canna lunga, cannocchiale, castello
# (l'otturatore a leva è costruito nel gioco perché si anima a ogni colpo)
clear()
Y = 0.12
GUN = (0.12, 0.12, 0.13)                                                                  # acciaio brunito
cyl((0.0, Y, -0.36), 0.62, 0.013, color=GUN, rust=0.15)                                   # canna lunga
cyl((0.0, Y, -0.69), 0.07, 0.019, color=GUN, rust=0.1)                                    # freno di bocca
for k in range(4):
    box((0.0, Y + 0.012, -0.665 - k * 0.014), (0.042, 0.006, 0.006), color=RUBBER)       # sfoghi del freno
box((0.0, Y - 0.005, -0.02), (0.05, 0.05, 0.16), color=GUN, rust=0.2)                     # castello
box((0.0, Y - 0.04, 0.03), (0.022, 0.05, 0.04), color=GUN)                                # caricatore
# cannocchiale sopra il castello, con anelli e lenti
SY = Y + 0.062
cyl((0.0, SY, -0.06), 0.26, 0.017, color=(0.06, 0.06, 0.07))
cyl((0.0, SY, -0.205), 0.05, 0.026, color=(0.06, 0.06, 0.07), r2=0.019)                   # campana dell'obiettivo
cyl((0.0, SY, 0.085), 0.04, 0.021, color=(0.06, 0.06, 0.07))                              # oculare
cyl((0.0, SY, -0.232), 0.004, 0.023, color=(0.25, 0.45, 0.6))                             # lente
cyl((0.0, SY + 0.022, -0.05), 0.02, 0.008, axis="y", color=(0.06, 0.06, 0.07))           # torretta di elevazione
cyl((0.024, SY, -0.05), 0.02, 0.008, axis="x", color=(0.06, 0.06, 0.07))                 # torretta laterale
for z in (-0.12, 0.0):
    box((0.0, SY - 0.03, z), (0.012, 0.03, 0.018), color=GUN)                             # attacchi
    ring((0.0, SY, z), 0.02, 0.02, 0.003, color=GUN, rust=0.0)
# fascette che stringono il guscio e bipiede ripiegato sotto la canna
for z in (-0.09, -0.21):
    ring((0.0, 0.0, z), 0.08, 0.1, 0.0065, color=STEEL, rust=0.7)
    box((0.0, Y - 0.045, z), (0.016, 0.06, 0.014), color=STEEL, rust=0.6)
for sx in (-1, 1):
    cyl((sx * 0.012, Y - 0.022, -0.47), 0.16, 0.004, color=GUN)
export("cecchino.glb")
print("EXTRA FATTI")
