"""Tools as the player holds them, with gloved hands: python hands.py OUT_DIR"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
from kit import Kit, export, place
import props as P


def glove(name, grip, radius, right=True):
    """Fist closed around a bar along local Z; the back of the hand looks to +Y, the arm leaves to -Y/+X."""
    s = 1 if right else -1
    mb = bpy.data.metaballs.new(name); mb.resolution = 0.0075; mb.render_resolution = 0.0075; mb.threshold = 0.6
    ob = bpy.data.objects.new(name, mb); bpy.context.collection.objects.link(ob)

    def ball(p, r): e = mb.elements.new(); e.co = p; e.radius = r * 1.75

    for f in range(4):  # fingers wrap round the bar
        z = -0.034 + f * 0.0225; th = 0.0105 if f in (0, 3) else 0.0115
        for i in range(8):
            a = math.radians(20 + i * 31); q = radius + th * 0.75
            ball((s * math.cos(a) * q, math.sin(a) * q, z), th)
    for i in range(5):  # thumb
        a = math.radians(5 - i * 26); q = radius + 0.011
        ball((s * math.cos(a) * q, math.sin(a) * q, 0.036 + i * 0.004), 0.0125)
    for i in range(5):  # palm and heel
        for z in (-0.03, -0.01, 0.012, 0.032):
            ball((s * (radius + 0.012 + i * 0.013), -0.004 - i * 0.008, z), 0.0195)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    hand = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(hand)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.materials.clear()
    me.materials.append(bpy.data.materials.get("glove") or bpy.data.materials.new("glove"))
    dec = hand.modifiers.new("d", "DECIMATE"); dec.ratio = 0.35
    uv = me.uv_layers.new(name="UVMap")
    for l in me.loops:
        v = me.vertices[l.vertex_index].co; uv.data[l.index].uv = (v.x * 2 + v.y, v.z * 2 + v.y * 0.5)
    hand.matrix_world = grip
    k = Kit(4); wrist = Vector((s * (radius + 0.062), -0.036, 0)); out = Vector((s * 0.62, -0.62, -0.28)).normalized()
    k.log("glove", wrist, wrist + out * 0.075, 0.036, None, 14, 0.02, taper=-0.12)
    k.log("sleeve", wrist + out * 0.06, wrist + out * 0.42, 0.047, "sleeve", 14, 0.05, taper=-0.25)
    arm = k.build(name + "_arm"); arm.matrix_world = grip
    return [hand, arm]


def fresh(): bpy.ops.wm.read_factory_settings(use_empty=True)


out = sys.argv[-1]
fresh(); k = Kit(20); P.sledgehammer(k); objs = [k.build("sledgehammer")]
objs += glove("right", place(0, 0, 0.42, 200), 0.0165) + glove("left", place(0, 0, 0.10, 20), 0.0165, False)
export(f"{out}/hammer/hammer.glb", objs)


def charge(k):
    for i, (x, y) in enumerate(((-0.034, 0.0), (0.034, 0.0), (0, 0.0))):
        z = 0.0 if i < 2 else 0.056
        k.log("dynamite", (x, -0.1, 0.03 + z), (x, 0.1, 0.03 + z), 0.031, "paint_white", 14, 0)
    for y in (-0.055, 0.055): k.log("tape", (0, y - 0.011, 0.048), (0, y + 0.011, 0.048), 0.069, "tape", 18, 0)
    k.box("tape", (0, 0, 0.128), (0.05, 0.075, 0.028)); k.box("steel", (0, -0.012, 0.1435), (0.036, 0.03, 0.004))
    for s in (-1, 1): k.tube("rebar", [(s * 0.012, 0.035, 0.135), (s * 0.02, 0.075, 0.14), (s * 0.034, 0.102, 0.09), (s * 0.034, 0.1, 0.035)], 0.003, 5)


fresh(); k = Kit(21); charge(k); export(f"{out}/charge/charge.glb", [k.build("charge")])
fresh(); k = Kit(21); charge(k)
objs = [k.build("charge")]; objs[0].matrix_world = place(-0.02, 0.03, -0.045, 0)
objs += glove("left", place(0, 0.03, -0.02, 180, 90), 0.045, True)
export(f"{out}/charge/charge_in_hand.glb", objs)
fresh(); k = Kit(22)
k.box("tape", (0, 0, 0), (0.05, 0.03, 0.13)); k.box("steel", (0, -0.017, 0.005), (0.038, 0.004, 0.06)); k.log("dynamite", (0, -0.018, 0.042), (0, -0.027, 0.042), 0.011, "dynamite", 14, 0)
k.log("steel", (0.015, 0, 0.06), (0.015, 0, 0.17), 0.0025, "steel", 6, 0)
export(f"{out}/charge/remote.glb", [k.build("remote")] + glove("hand", place(0, 0, -0.02, 200), 0.024))
