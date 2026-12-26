"""The stake with a flag that marks out where something has to fall: python stake.py OUT_DIR
Coloured by vertices; UV.x says how far a corner of the flag is from the pole, for the wind."""
import math, os, random, sys
import bpy
from mathutils import Vector

TALL, THICK = 1.34, 0.021
WOOD, OLD, CUT = (0.30, 0.20, 0.115), (0.19, 0.135, 0.085), (0.46, 0.33, 0.19)
WHITE, ORANGE, HEM, TWINE = (0.62, 0.59, 0.52), (0.86, 0.17, 0.018), (0.62, 0.10, 0.012), (0.33, 0.27, 0.17)
random.seed(7)
verts, faces, colors, uvs, smooth = [], [], [], [], []


def face(points, cols, us=None, round_=False):
    k = len(verts); verts.extend(tuple(p) for p in points); faces.append(tuple(range(k, k + len(points))))
    colors.extend(cols); uvs.extend((u, 0.0) for u in (us or [0.0] * len(points))); smooth.append(round_)


def tube(rows, sides, crook=0.0):
    """rows: (height, radius, colour); the middle wanders a little, no pole is straight."""
    way = [Vector((math.sin(z * 2.3) * crook, math.cos(z * 1.7 + 0.6) * crook - 0.8 * crook, 0)) for z, _, _ in rows]
    rings = [[Vector((math.cos((t + 0.5) * math.tau / sides) * r, math.sin((t + 0.5) * math.tau / sides) * r, z)) + w for t in range(sides)] for (z, r, _), w in zip(rows, way)]
    for a, b, (_, _, ca), (_, _, cb) in zip(rings, rings[1:], rows, rows[1:]):
        for t in range(sides):
            n = (t + 1) % sides; shade = 0.86 + 0.28 * ((t * 5) % sides) / sides
            face([a[t], a[n], b[n], b[t]], [[c * shade for c in x] for x in (ca, ca, cb, cb)])
    return rings, way


def pole():
    rows = [(-0.10, 0.004, OLD), (0.0, THICK, OLD), (0.10, THICK * 1.04, OLD), (0.42, THICK, WOOD), (0.80, THICK * 0.97, WOOD), (0.90, THICK * 0.97, WOOD),
            (0.902, THICK * 0.99, WHITE), (1.13, THICK * 0.98, WHITE), (1.132, THICK * 0.99, ORANGE), (1.27, THICK * 0.97, ORANGE), (1.272, THICK * 0.95, WHITE), (TALL - 0.014, THICK * 0.93, WHITE), (TALL, THICK * 0.66, CUT)]
    rings, _ = tube(rows, 8, 0.012)
    top = rings[-1]; face(top, [CUT] * len(top))
    for z in (1.30, 1.03):  # twine around the pole holds the cloth
        for k in range(3): tube_at(z - k * 0.008)


def tube_at(z):
    at = Vector((math.sin(z * 2.3) * 0.012, math.cos(z * 1.7 + 0.6) * 0.012 - 0.0096, 0)); r = THICK + 0.0025
    a = [at + Vector((math.cos(t * math.tau / 8) * r, math.sin(t * math.tau / 8) * r, z)) for t in range(8)]
    for t in range(8): n = (t + 1) % 8; face([a[t], a[n], a[n] + Vector((0, 0, 0.005)), a[t] + Vector((0, 0, 0.005))], [TWINE] * 4)


def flag(long=0.46, high=0.29, across=9, up=5):
    """A pennant with a darker hem and a bite taken out of its tip by the weather."""
    at = lambda i, j: (i / across, j / up)
    def spot(i, j):
        u, v = at(i, j); half = high * (0.5 - 0.43 * u); worn = random.Random(j * 31 + 5).uniform(-0.03, 0.012) if i == across else 0.0
        return Vector((THICK * 0.8 + long * (u + worn), 0.010 * math.sin(u * 5.0 + v), 1.165 + (v - 0.5) * 2 * half - 0.045 * u * u))
    for i in range(across):
        for j in range(up):
            ids = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            tint = [HEM if j in (0, up - 1) or i == 0 else [c * (0.94 + 0.10 * ((i + j) % 2)) for c in ORANGE]] * 4
            face([spot(*q) for q in ids], tint, [at(*q)[0] for q in ids], True)


pole(); flag()
bpy.ops.wm.read_factory_settings(use_empty=True)
me = bpy.data.meshes.new("stake"); me.from_pydata(verts, [], faces); me.materials.append(bpy.data.materials.new("stake"))
me.polygons.foreach_set("use_smooth", smooth)
c = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT"); c.data.foreach_set("color", [x for q in colors for x in (*q, 1.0)]); me.color_attributes.active_color = c
layer = me.uv_layers.new(name="UVMap")
for loop in me.loops: layer.data[loop.index].uv = uvs[loop.vertex_index]
ob = bpy.data.objects.new("stake", me); bpy.context.collection.objects.link(ob)
bpy.ops.export_scene.gltf(filepath=os.path.join(sys.argv[1], "stake.glb"), export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=True)
print("stake", sum(len(f) - 2 for f in faces), "triangles")
