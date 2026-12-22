"""Lighter copies of the plants and small stones for the game: bpy-python game_nature.py IN.glb OUT.glb"""
import sys

import bpy

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[1])
KEEP = {"bush_a": 0.22, "bush_b": 0.22, "grass_a": 0.6, "boulder_a": 0.12, "boulder_b": 0.12, "boulder_c": 0.12}
for o in list(bpy.data.objects):
    if o.type != "MESH":
        bpy.data.objects.remove(o)
        continue
    if o.name in KEEP:
        bpy.context.view_layer.objects.active = o
        m = o.modifiers.new("d", "DECIMATE")
        m.ratio = KEEP[o.name]
        bpy.ops.object.modifier_apply(modifier="d")
    print(o.name, len(o.data.polygons), [a.name for a in o.data.color_attributes])
bpy.ops.export_scene.gltf(filepath=sys.argv[2], export_format="GLB", export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_texcoords=False)
