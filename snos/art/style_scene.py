"""Models for the style frames: python style_scene.py OUT_DIR"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
from kit import Kit, place, bake_ao, export
import buildings as B, props as P

out = sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
objs = []

k = Kit(11); k.at = place(-7.6, 13.5, 0, 12); B.izba(k); objs.append(k.build("izba"))
k = Kit(12); k.at = place(8.6, 17.5, 0, -14); B.brick_house(k); objs.append(k.build("brick_house"))
k = Kit(13); c = place(8.6, 17.5, 0, -14) @ Vector((-4, -4.5, 0))
B.rubble(k, [(c.x, c.y, 2.2, 0.95), (c.x - 1.0, c.y - 0.9, 1.7, 0.45), (c.x + 1.8, c.y - 0.6, 1.6, 0.4)], 230); objs.append(k.build("rubble"))
k = Kit(14); k.at = place(-1.2, 40, 0, 20); B.water_tower(k); objs.append(k.build("water_tower"))
k = Kit(15)
P.fence(k, (-14.5, 7.4), (-5.6, 8.6)); P.fence(k, (-4.2, 8.9), (-2.9, 22.0)); P.fence(k, (13.8, 9.2), (22, 8.0))
lines = [P.pole(k, x, y, 7.2, a) for x, y, a in ((2.35, 11.2, 4), (2.2, 29, 0), (1.9, 47, 0), (3.6, -12, 4))]
for a, b in ((3, 0), (0, 1), (1, 2)): P.wires(k, lines[a], lines[b])
P.well(k, -5.6, 6.6); P.woodpile(k, -9.6, 9.3, 12)
P.barrel(k, place(3.5, 6.2, 0, 20)); P.barrel(k, place(4.15, 6.7, 0, 70), "rust"); P.barrel(k, place(2.7, 6.9, 0.29, 35, 90))
objs.append(k.build("yard"))
bpy.ops.mesh.primitive_plane_add(size=200); floor = bpy.context.object
bake_ao(objs)
bpy.data.objects.remove(floor)
export(f"{out}/style_village.glb", objs)
print("tris", {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs})
k = Kit(20); P.sledgehammer(k); export(f"{out}/sledgehammer.glb", [k.build("sledgehammer")])
for i, (h, s, n) in enumerate(((8.5, 3.0, 1000), (10.5, 2.9, 1150), (6.0, 2.6, 750))):
    export(f"{out}/tree_{i}.glb", P.tree(f"tree_{i}", 30 + i, h, s, n))
export(f"{out}/grass_0.glb", [P.grass("grass_0", 1)]); export(f"{out}/grass_1.glb", [P.grass("grass_1", 2, 12, 0.75, 0.2)])
