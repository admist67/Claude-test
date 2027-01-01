"""Lean copies of what stands far off or by the dozen in the yard of the brigade: python base_thin.py GAME_DIR [WHICH…]
tools.glb are the tools as they hang on the rack, one mesh for each model of tools_player; digger_far.glb is the excavator
for the view behind the menu, with the same joints, finds_far.glb are the finds for that view. All go to maps/base. Again
after one of those models has changed, all or only those named: tools, digger, finds."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from kit import export

GAME = sys.argv[1]
LEFT_OUT = {"left", "left_arm", "right", "right_arm", "hand", "hand_arm", "chain_b"}
# model of tools_player -> triangles it may have
TOOLS = {"beacon/bomb": 1500, "rocket/launcher": 1200, "hammer/hammer": 200, "cannon/cannon": 1200, "breaker/breaker": 1700, "saw/chainsaw": 2200,
         "disc/launcher": 2200, "winch/winch": 2000, "charge/charge": 300, "charge/remote": 200, "barrel/barrel": 1000}
# part of the excavator -> the same; plates of a track that lie flat come out in holes, so that one stays as it is
DIGGER = {"house": 2200, "base": 1500, "boom": 900, "track_right": 900, "track_left": 900, "stick": 700, "bucket": 700, "hoses": 400, "bay": 400,
          "torn": 300, "bonnet": 260, "blade": 700, "lash": 300, "sprocket_left": 260, "sprocket_right": 260, "track_lying": 900}
FINDS = {"samovar": 1900, "radio": 1000, "cat": 1100, "typewriter": 1500, "capsule": 900, "guitar": 1000, "motorbike": 4400, "trolley": 5600,
         "boat": 2600}


def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def load(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path, merge_vertices=True)
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:                                      # steel.003 of the third model is the steel of the first
        for slot in o.material_slots:
            first = bpy.data.materials.get(slot.material.name.split(".")[0])
            if first: slot.material = first
            else: slot.material.name = slot.material.name.split(".")[0]
    return new


def only(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def count(o): return sum(len(p.vertices) - 2 for p in o.data.polygons)


def thin(o, share):
    if share >= 1.0 or count(o) < 40:
        return
    only(o)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0004)
    bpy.ops.object.mode_set(mode="OBJECT")
    flat = o.modifiers.new("flat", "DECIMATE")     # first what lies in one plane, that changes nothing
    flat.decimate_type, flat.angle_limit, flat.delimit = "DISSOLVE", math.radians(4), {"MATERIAL"}
    bpy.ops.object.modifier_apply(modifier="flat")
    now = sum(len(p.vertices) - 2 for p in o.data.polygons)
    want = share * o["was"]
    if now > want:
        lean = o.modifiers.new("lean", "DECIMATE")
        lean.ratio = want / now
        bpy.ops.object.modifier_apply(modifier="lean")
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))


def tools():
    clean()
    done = []
    for path, most in TOOLS.items():
        parts = load(f"{GAME}/tools_player/{path}.glb")
        whole = [o for o in parts if o.type == "MESH" and o.name.split(".")[0] not in LEFT_OUT]
        for o in whole:                                # to the space of the model
            at = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = at
            only(o)
            if o.data.users > 1: o.data = o.data.copy()
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
            o["was"] = count(o)
        share = most / sum(o["was"] for o in whole)
        for o in whole: thin(o, share)
        bpy.ops.object.select_all(action="DESELECT")
        for o in whole: o.select_set(True)
        bpy.context.view_layer.objects.active = whole[0]
        rest = [o for o in parts if o not in whole]
        if len(whole) > 1: bpy.ops.object.join()
        one = bpy.context.view_layer.objects.active
        one.name = one.data.name = path.split("/")[0] + "_" + path.split("/")[1]
        for o in rest: bpy.data.objects.remove(o)
        print(one.name, count(one), "of", round(most / share))
        done.append(one)
    export(f"{GAME}/maps/base/tools.glb", done)


def digger():
    clean()
    parts = load(f"{GAME}/career/digger/digger.glb")
    whole = [o for o in parts if o.type == "MESH"]
    for o in whole: o["was"] = count(o)
    for o in whole: thin(o, DIGGER.get(o.name, o["was"]) / o["was"])
    print("digger", sum(count(o) for o in whole), "of", sum(o["was"] for o in whole))
    export(f"{GAME}/maps/base/digger_far.glb", parts)


def finds():
    clean()
    parts = load(f"{GAME}/career/finds/finds.glb")
    whole = [o for o in parts if o.type == "MESH"]
    for o in whole: o["was"] = count(o)
    for o in whole:
        thin(o, FINDS[o.name] / o["was"])
        print(o.name, count(o), "of", o["was"])
    export(f"{GAME}/maps/base/finds_far.glb", parts)


for lean in (tools, digger, finds):
    if len(sys.argv) < 3 or lean.__name__ in sys.argv[2:]: lean()
