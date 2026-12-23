"""Gloved fist that holds things in the player's view."""
import math
import bmesh, bpy
from mathutils import Vector
from kit import Kit


def glove(name, grip, radius, right=True, arm=None, sleeve=0.42):
    """Fist closed around a bar along local Z; the back of the hand looks to +Y, the arm leaves to -Y/+X
    or, if `arm` is given, that way (local too)."""
    s = 1 if right else -1
    mb = bpy.data.metaballs.new(name); mb.resolution = 0.0055; mb.render_resolution = 0.0055; mb.threshold = 0.6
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
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    soft = hand.modifiers.new("s", "SMOOTH"); soft.factor = 0.5; soft.iterations = 4
    dec = hand.modifiers.new("d", "DECIMATE"); dec.ratio = 0.3
    uv = me.uv_layers.new(name="UVMap")
    for l in me.loops:
        v = me.vertices[l.vertex_index].co; uv.data[l.index].uv = (v.x * 2 + v.y, v.z * 2 + v.y * 0.5)
    hand.matrix_world = grip
    k = Kit(4); wrist = Vector((s * (radius + 0.062), -0.036, 0)); out = Vector(arm or (s * 0.62, -0.62, -0.28)).normalized()
    k.log("glove", wrist - out * 0.012, wrist + out * 0.075, 0.036, "glove", 16, 0.02, taper=-0.12)
    k.log("sleeve", wrist + out * 0.06, wrist + out * sleeve, 0.047, "sleeve", 18, 0.05, taper=-0.25 if sleeve < 0.5 else -0.4)
    arm = k.build(name + "_arm"); arm.matrix_world = grip; arm["wrist"] = grip @ wrist
    return [hand, arm]
