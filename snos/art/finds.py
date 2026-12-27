"""The things that are hidden in houses of the orders: python finds.py OUT_DIR
Writes finds.glb, one mesh for each whole thing, and broken.glb, where <thing>_<n> are the pieces it falls into, in the same
place. Front to -Y, the ground is z 0 and the foot at x 0, y 0. A part is called <thing>.<piece>: what falls off together.
The small ones are here, the three that a crane has to lift in finds_big.py."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import bmesh
from mathutils import Matrix, Vector
from kit import bake_ao, export
from smooth import Machine, fillet
from base_things import R, T, face, out, rad, ring, up

BRASS, NICKEL, VENEER, BLACK, WHITE = "find_brass", "find_nickel", "find_veneer", "find_black", "find_porcelain"
CREAM, RED, CLAY, PAPER, CLOTH, WOOD = "find_cream", "find_cherry", "find_clay", "find_paper", "find_cloth", "find_wood"
STEEL, IRON, RUBBER, GLASS = "find_steel", "iron", "rubber", "find_dial"
FONT = "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"


def loft(m, part, mat, rings, at=None, caps=True, flip=False):
    """Skin over rings of points; every ring goes the same way round."""
    n = len(rings[0]); bm = bmesh.new(); vs = [[bm.verts.new(p) for p in r] for r in rings]
    for a, b in zip(vs, vs[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    if caps: bm.faces.new(vs[0][::-1]); bm.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if flip: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    ob = m._keep(part, bm, mat, at); m._flatten(ob); return ob


def ball(m, part, mat, at, size, turn=None, seg=18, rows=12):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rows, radius=1.0, matrix=Matrix.Diagonal((*size, 1)))
    return m._keep(part, bm, mat, T(at) @ (turn or Matrix.Identity(4)))


def nut(m, part, at, way, r, mat):
    turn = Vector((0, 1, 0)).rotation_difference(Vector(way)).to_matrix().to_4x4()
    return m.turned(part, mat, [(r, 0.0), (r, r * 0.75), (r * 0.75, r), (0, r)], T(at) @ turn, 6)


def lobed(profile, lobes, depth, sides):
    """Rings of a belly with ribs: (radius, height, share of the depth)."""
    return [[Vector((r * k * math.cos(a), r * k * math.sin(a), z)) for a in [i * math.tau / sides for i in range(sides)]
             for k in [1 - depth * d * (0.5 - 0.5 * math.cos(lobes * a)) ** 2]] for r, z, d in profile]


def letters(m, part, mat, text, at, high, thick, turn=None, wide=None):
    """Raised letters that look to -Y, `at` is their middle; squeezed if they are longer than `wide`."""
    c = bpy.data.curves.new("text", "FONT"); c.body = text; c.size = high * 1.38; c.extrude = thick / 2; c.resolution_u = 1; c.align_x, c.align_y = "CENTER", "CENTER"
    c.font = bpy.data.fonts.load(FONT)
    o = bpy.data.objects.new("text", c); bpy.context.collection.objects.link(o); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    xs = [v.co.x for v in bm.verts]; ys = [v.co.y for v in bm.verts]; k = min(1.0, (wide or 99) / (max(xs) - min(xs)))
    bmesh.ops.transform(bm, matrix=Matrix.Diagonal((k, 1, 1, 1)) @ T((-(max(xs) + min(xs)) / 2, -(max(ys) + min(ys)) / 2, 0)), verts=bm.verts)
    return m._keep(part, bm, mat, T(at) @ (turn or Matrix.Identity(4)) @ R(rad(90), 4, "X"), False)


def knead(m, part, grain, soft, most):
    """Makes one smooth lump of clay of all that the part has so far, with no more than so many triangles."""
    obs = m.parts[part]; mat = obs[0].data.materials[0]; bm = bmesh.new()
    for ob in obs:
        me = ob.data; me.transform(ob.matrix_world); bm.from_mesh(me); bpy.data.objects.remove(ob)
    me = bpy.data.meshes.new(part); bm.to_mesh(me); bm.free(); ob = bpy.data.objects.new(part, me); bpy.context.collection.objects.link(ob)
    r = ob.modifiers.new("r", "REMESH"); r.mode = "VOXEL"; r.voxel_size = grain
    s = ob.modifiers.new("s", "SMOOTH"); s.iterations = soft; s.factor = 0.5
    d = ob.modifiers.new("d", "DECIMATE"); bpy.context.view_layer.update()
    faces = len(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.loop_triangles); d.ratio = min(1.0, most / max(faces, 1)); bpy.context.view_layer.update()
    bm = bmesh.new(); bm.from_mesh(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).data); bpy.data.objects.remove(ob); m.parts[part] = []
    return m._keep(part, bm, mat.name, None)


def moved(m, part, turn, since=0):
    """Puts what was added to a part from number `since` on somewhere else."""
    for ob in m.parts[part][since:]: ob.matrix_world = turn @ ob.matrix_world


# ---------------------------------------------------------------- samovar

def samovar(m):
    """Brass, with ribs like a melon, on a foot with four balls; a teapot stands on its crown."""
    b = "samovar.1"
    m.block(b, BRASS, (0, 0, 0.052), (0.235, 0.235, 0.030), 0.010, 2)
    m.block(b, BRASS, (0, 0, 0.076), (0.185, 0.185, 0.022), 0.008, 1)
    for x in (-1, 1):
        for y in (-1, 1): ball(m, b, BRASS, (x * 0.096, y * 0.096, 0.021), (0.024, 0.024, 0.022), None, 9, 6)
    m.turned(b, BRASS, [(0, 0.08), (0.075, 0.082), (0.080, 0.090), (0.050, 0.104), (0.040, 0.122), (0.046, 0.138), (0.075, 0.150), (0.080, 0.156), (0, 0.158)], up(0, 0, 0), 22)
    body = "samovar.2"
    belly = [(0.070, 0.150, 0), (0.098, 0.158, 0.4), (0.128, 0.182, 1), (0.150, 0.222, 1), (0.162, 0.275, 1), (0.160, 0.325, 1), (0.148, 0.370, 1), (0.138, 0.395, 0.6), (0.136, 0.410, 0)]
    loft(m, body, BRASS, lobed(belly, 12, 0.10, 48))
    top = "samovar.3"
    m.turned(top, BRASS, [(0, 0.405), (0.136, 0.405), (0.156, 0.412), (0.160, 0.422), (0.156, 0.432), (0.140, 0.436), (0.132, 0.446), (0.095, 0.462), (0.062, 0.470), (0.052, 0.486), (0.048, 0.512), (0.056, 0.520), (0, 0.520)], up(0, 0, 0), 24)
    m.turned(top, BRASS, [(0, 0.516), (0.078, 0.518), (0.088, 0.524), (0.088, 0.532), (0.080, 0.538), (0, 0.538)], up(0, 0, 0), 20)
    for i in range(12): a = i * math.tau / 12; ball(m, top, BRASS, (0.080 * math.cos(a), 0.080 * math.sin(a), 0.543), (0.010, 0.010, 0.012), None, 6, 4)
    for q in (-1, 1):  # steam knobs on the lid
        m.turned(top, BRASS, [(0, 0), (0.008, 0), (0.006, 0.020), (0, 0.020)], up(q * 0.100, 0, 0.455), 8); ball(m, top, WOOD, (q * 0.100, 0, 0.484), (0.014, 0.014, 0.013), None, 10, 7)
        # the handles: curled brass, a turned grip on top
        side = f"samovar.{4 if q < 0 else 5}"
        m.pipe(side, BRASS, [(q * 0.140, 0, 0.386), (q * 0.180, 0, 0.402), (q * 0.216, 0, 0.392), (q * 0.226, 0, 0.360)], 0.010, 6, 0.02, 3)
        m.pipe(side, BRASS, [(q * 0.226, 0, 0.300), (q * 0.216, 0, 0.268), (q * 0.180, 0, 0.250), (q * 0.150, 0, 0.262)], 0.010, 6, 0.02, 3)
        m.turned(side, WOOD, [(0, -0.040), (0.013, -0.040), (0.018, -0.022), (0.014, -0.006), (0.018, 0.0), (0.014, 0.006), (0.018, 0.022), (0.013, 0.040), (0, 0.040)], up(q * 0.226, 0, 0.330), 9)
        for z in (0.386, 0.262): m.turned(side, BRASS, [(0, 0), (0.026, 0), (0.022, 0.008), (0, 0.012)], T((q * (0.138 if z > 0.3 else 0.150), 0, z)) @ R(rad(-90 * q), 4, "Z"), 12)
    tap = "samovar.6"
    m.turned(tap, BRASS, [(0, 0), (0.034, 0), (0.030, 0.008), (0.014, 0.012), (0.013, 0.052), (0.020, 0.054), (0.020, 0.090), (0.012, 0.094), (0, 0.094)], out(0, -0.140, 0.212), 14)
    m.pipe(tap, BRASS, [(0, -0.225, 0.212), (0, -0.256, 0.210), (0, -0.266, 0.196), (0, -0.268, 0.172)], [0.012, 0.012, 0.011, 0.012], 9)
    m.turned(tap, BRASS, [(0, 0.150), (0.007, 0.190), (0.018, 0.194), (0.018, 0.232), (0.008, 0.238), (0.007, 0.256), (0, 0.256)], up(0, -0.213, 0), 10)
    for a in (-52, 0, 52):  # the fan of the tap
        ob = ring(m, tap, BRASS, (0, 0, 0), 0.0125, 0.0042, None, 10, 5); ob.matrix_world = T((0.026 * math.sin(rad(a)), -0.213, 0.264 + 0.022 * math.cos(rad(a))))
    for i, (x, z) in enumerate(((-0.050, 0.335), (0.0, 0.350), (0.050, 0.335))):  # medals it won at fairs
        y = -math.sqrt(max(0.158 ** 2 - x * x, 0)) - 0.001; m.turned(body, NICKEL, [(0, 0), (0.019, 0), (0.019, 0.003), (0.015, 0.0045), (0.013, 0.0035), (0, 0.0035)], T((x, y, z)) @ R(rad(180 + x * 380), 4, "Z"), 11)
    pot = "samovar.7"; z = 0.545
    m.turned(pot, WHITE, [(0, z), (0.044, z), (0.050, z + 0.006), (0.078, z + 0.032), (0.086, z + 0.062), (0.074, z + 0.092), (0.048, z + 0.106), (0.050, z + 0.112), (0.036, z + 0.124), (0.012, z + 0.132), (0, z + 0.133)], up(0, 0, 0), 22)
    ball(m, pot, RED, (0, 0, z + 0.142), (0.013, 0.013, 0.013), None, 10, 7)
    m.pipe(pot, WHITE, [(-0.070, 0, z + 0.040), (-0.104, 0, z + 0.052), (-0.118, 0, z + 0.084), (-0.138, 0, z + 0.100)], [0.020, 0.014, 0.011, 0.010], 10)
    m.pipe(pot, WHITE, [(0.070, 0, z + 0.090), (0.108, 0, z + 0.098), (0.124, 0, z + 0.066), (0.104, 0, z + 0.034), (0.078, 0, z + 0.034)], 0.0075, 7, 0.022, 3)
    for r, h in ((0.0868, 0.058), (0.0868, 0.066)): m.turned(pot, RED, [(r - 0.004, z + h - 0.0025), (r + 0.0006, z + h - 0.002), (r + 0.0006, z + h + 0.002), (r - 0.004, z + h + 0.0025)], up(0, 0, 0), 22)


# ---------------------------------------------------------------- radio

def radio(m):
    """A radiogram on thin legs, its lid open over a record. Walnut veneer, cloth, cream keys."""
    w, d, z0, z1 = 0.94, 0.40, 0.40, 0.72; case = "radio.1"; t = 0.018; f = -d / 2
    m.block(case, VENEER, (0, 0, z0 + t / 2), (w, d, t), 0.006, 2)
    for q in (-1, 1): m.block(case, VENEER, (q * (w / 2 - t / 2), 0, (z0 + z1) / 2), (t, d, z1 - z0), 0.006, 2)
    m.block(case, VENEER, (0, d / 2 - 0.006, (z0 + z1) / 2), (w - 0.02, 0.010, z1 - z0 - 0.02), 0, 1)
    m.block(case, VENEER, (0, 0.01, z1 - 0.040), (w - 0.03, d - 0.04, 0.012), 0, 1)                   # deck under the record
    m.block(case, VENEER, (0, f + 0.009, z1 - 0.012), (w - 0.03, 0.018, 0.024), 0.004, 1)
    front = "radio.2"; y = f + 0.020
    m.block(front, CLOTH, (0.0, y + 0.004, (z0 + z1) / 2 - 0.004), (w - 0.036, 0.010, z1 - z0 - 0.040), 0, 1)
    for i in range(23): m.block(front, CLOTH, (-0.435 + i * 0.0245, y - 0.0035, (z0 + z1) / 2 - 0.004), (0.010, 0.008, z1 - z0 - 0.044), 0.003, 1)   # ribbed cloth
    # the dial: glass with lines of light, a red pointer, a brass frame
    x0, x1, h0, h1 = 0.150, 0.440, 0.560, 0.690; cx, cz = (x0 + x1) / 2, (h0 + h1) / 2
    m.plate(front, VENEER, fillet([(0.128, z0 + 0.022), (w / 2 - 0.020, z0 + 0.022), (w / 2 - 0.020, z1 - 0.026), (0.128, z1 - 0.026)], 0.012), -y - 0.001, -y + 0.010, 0.003, 1, at=face)
    m.plate(front, BRASS, fillet([(x0 - 0.008, h0 - 0.008), (x1 + 0.008, h0 - 0.008), (x1 + 0.008, h1 + 0.008), (x0 - 0.008, h1 + 0.008)], 0.014), -y + 0.008, -y + 0.016, 0.003, 1, at=face)
    m.plate(front, GLASS, fillet([(x0, h0), (x1, h0), (x1, h1), (x0, h1)], 0.010), -y + 0.014, -y + 0.018, 0, 1, at=face)
    for i, zz in enumerate((0.584, 0.610, 0.636, 0.662)):
        m.block(front, BLACK, (cx, y - 0.0185, zz), (x1 - x0 - 0.030, 0.001, 0.0022), 0, 1)
        for k in range(11): m.block(front, BLACK, (x0 + 0.022 + k * 0.0246, y - 0.0186, zz + 0.006), (0.0024 if k % 5 else 0.004, 0.001, 0.010), 0, 1)
    m.block(front, RED, (x0 + 0.105, y - 0.0205, cz), (0.004, 0.003, h1 - h0 - 0.016), 0, 1)
    for i in range(6): m.block(front, CREAM, (cx - 0.075 + i * 0.030, y - 0.021, 0.512 - (0.005 if i == 2 else 0)), (0.026, 0.026, 0.036), 0.005, 2)
    for x in (x0 + 0.024, x1 - 0.024):
        m.turned(front, CREAM, [(0, 0.0), (0.036, 0.0), (0.036, 0.004), (0.028, 0.006), (0.027, 0.030), (0.022, 0.034), (0, 0.034)], out(x, y - 0.008, 0.462), 22)
        m.turned(front, BRASS, [(0, 0.0), (0.018, 0.0), (0.016, 0.003), (0, 0.003)], out(x, y - 0.041, 0.462), 16)
    for q in (-1, 1):  # two boards with a leg at each end
        legs = f"radio.{3 if q < 0 else 4}"; m.block(legs, VENEER, (q * 0.36, 0, z0 - 0.010), (0.07, d - 0.05, 0.020), 0.004, 1)
        for e in (-1, 1): m.pipe(legs, BLACK, [(q * 0.360, e * 0.130, z0 - 0.012), (q * 0.425, e * 0.170, 0.030)], [0.019, 0.011], 12); m.pipe(legs, BRASS, [(q * 0.4235, e * 0.169, 0.036), (q * 0.4300, e * 0.173, 0.0)], [0.0125, 0.010], 12)
    turner = "radio.5"; mz = z1 - 0.034; mx = -0.16
    m.block(turner, CREAM, (mx, 0.01, mz + 0.004), (0.42, 0.31, 0.008), 0.003, 1)
    m.turned(turner, NICKEL, [(0, 0), (0.140, 0), (0.140, 0.012), (0, 0.012)], up(mx - 0.030, 0.01, mz + 0.008), 32)
    m.turned(turner, BLACK, [(0, 0.012), (0.136, 0.0125), (0.137, 0.0145), (0.134, 0.016), (0.110, 0.0150), (0.108, 0.0162), (0.084, 0.0152), (0.082, 0.0164), (0.060, 0.0154), (0.050, 0.0150), (0, 0.0150)], up(mx - 0.030, 0.01, mz + 0.008), 40)
    m.turned(turner, RED, [(0, 0.0150), (0.047, 0.0152), (0.047, 0.0168), (0, 0.0168)], up(mx - 0.030, 0.01, mz + 0.008), 22); m.turned(turner, NICKEL, [(0, 0), (0.0035, 0), (0.0035, 0.012), (0, 0.014)], up(mx - 0.030, 0.01, mz + 0.022), 8)
    m.turned(turner, NICKEL, [(0, 0), (0.020, 0), (0.018, 0.026), (0, 0.028)], up(mx + 0.165, 0.110, mz + 0.008), 14)
    m.pipe(turner, CREAM, [(mx + 0.165, 0.130, mz + 0.036), (mx + 0.165, 0.050, mz + 0.038), (mx + 0.100, -0.045, mz + 0.034)], 0.0065, 8, 0.05, 5); m.block(turner, CREAM, (mx + 0.090, -0.058, mz + 0.031), (0.020, 0.036, 0.012), 0.003, 1, R(rad(-34), 4, "Z"))
    lid = "radio.6"; n = len(m.parts.get(lid, []))
    m.block(lid, VENEER, (0, -d / 2, 0.009), (w, d, 0.018), 0.006, 2); m.block(lid, CREAM, (0, -d / 2, -0.001), (w - 0.05, d - 0.05, 0.004), 0, 1)
    for q in (-1, 1): m.block(lid, VENEER, (q * (w / 2 - 0.007), -d / 2, -0.012), (0.014, d - 0.01, 0.026), 0.003, 1)
    m.block(lid, VENEER, (0, -d + 0.007, -0.012), (w - 0.01, 0.014, 0.026), 0.003, 1)
    moved(m, lid, T((0, d / 2, z1 + 0.012)) @ R(rad(-72), 4, "X"), n)
    m.pipe(lid, BRASS, [(w / 2 - 0.035, 0.02, z1 - 0.03), (w / 2 - 0.035, 0.125, z1 + 0.150)], 0.004, 6)


# ---------------------------------------------------------------- cat

def cat(m):
    """A money box: glazed clay, a white bib, brows that have seen a lot of passes."""
    p = "cat.1"
    def lump(mat, at, size, turn=None, seg=12, rows=8): return ball(m, p, mat, at, size, turn, seg, rows)
    loft(m, p, CLAY, [[Vector((r * 1.02 * math.cos(a), dy + r * 0.92 * math.sin(a), z)) for a in [i * math.tau / 32 for i in range(32)]] for r, z, dy in
         ((0.100, 0.0, 0.0), (0.128, 0.006, 0.0), (0.142, 0.030, 0.0), (0.146, 0.070, 0.002), (0.140, 0.115, 0.006), (0.126, 0.160, 0.008), (0.108, 0.205, 0.006), (0.090, 0.240, 0.002), (0.074, 0.268, -0.002))])
    lump(CLAY, (0, -0.012, 0.322), (0.112, 0.098, 0.086), None, 24, 16)
    for q in (-1, 1):
        lump(CLAY, (q * 0.086, -0.030, 0.062), (0.066, 0.092, 0.064), None, 20, 14)                             # thighs
        lump(CLAY, (q * 0.050, -0.112, 0.020), (0.032, 0.046, 0.021)); lump(CLAY, (q * 0.036, -0.098, 0.090), (0.027, 0.030, 0.092), R(rad(-6), 4, "X"))   # paws, front legs
        ob = m.turned(p, CLAY, [(0, 0.0), (0.046, 0.0), (0.034, 0.030), (0.018, 0.062), (0.006, 0.080), (0, 0.082)], T((q * 0.064, -0.010, 0.366)) @ R(rad(q * 20), 4, "Y") @ R(rad(90), 4, "X") @ Matrix.Diagonal((1, 1, 0.60, 1)), 16)
        lump(CLAY, (q * 0.043, -0.074, 0.366), (0.036, 0.026, 0.014), R(rad(q * -14), 4, "Y"))                  # the bone of the brow
    m.pipe(p, CLAY, [(0.060, 0.110, 0.030), (0.140, 0.100, 0.026), (0.172, 0.010, 0.026), (0.140, -0.090, 0.025), (0.085, -0.135, 0.024)], [0.030, 0.031, 0.030, 0.027, 0.022], 12)   # tail round the feet
    knead(m, p, 0.0055, 5, 2700)
    for q in (-1, 1):
        lump("find_bib", (q * 0.0665, -0.0160, 0.396), (0.019, 0.0095, 0.034), R(rad(q * 20), 4, "Y"), 12, 8)    # inside of the ears
        lump(WHITE, (q * 0.0225, -0.103, 0.300), (0.026, 0.022, 0.020))                                         # muzzle
        lump(WHITE, (q * 0.043, -0.0905, 0.342), (0.0255, 0.0175, 0.0255)); lump("find_eye", (q * 0.043, -0.0985, 0.341), (0.0185, 0.0125, 0.0190), None, 12, 8); lump(BLACK, (q * 0.0425, -0.1075, 0.341), (0.0062, 0.0055, 0.0145), None, 10, 7)
        m.pipe(p, BLACK, [(q * 0.012, -0.108, 0.360), (q * 0.040, -0.110, 0.374), (q * 0.076, -0.086, 0.388)], [0.0052, 0.0078, 0.004], 7)   # stern brows
        for a in (-1, 0, 1): m.pipe(p, BLACK, [(q * 0.040, -0.117, 0.302 + a * 0.006), (q * 0.078, -0.106, 0.302 + a * 0.013), (q * 0.112, -0.078, 0.302 + a * 0.020)], 0.0022, 4)
        for a in (-1, 0, 1): m.pipe(p, BLACK, [(q * (0.050 + a * 0.013), -0.1585 + abs(a) * 0.004, 0.016), (q * (0.050 + a * 0.013), -0.148 + abs(a) * 0.003, 0.034)], 0.0024, 4)
    lump("find_bib", (0, -0.052, 0.182), (0.078, 0.064, 0.092), R(rad(16), 4, "X"), 20, 12)                     # bib
    lump("find_nose", (0, -0.123, 0.314), (0.013, 0.009, 0.009), None, 10, 7); m.pipe(p, BLACK, [(-0.030, -0.116, 0.284), (-0.014, -0.125, 0.281), (0, -0.124, 0.291), (0.014, -0.125, 0.281), (0.030, -0.116, 0.284)], 0.0026, 5)
    lump(WHITE, (0.080, -0.138, 0.024), (0.027, 0.024, 0.0235), None, 12, 8)                                    # tip of the tail
    for i in (-1, 0, 1): m.pipe(p, BLACK, [(i * 0.020, -0.074 + abs(i) * 0.004, 0.396 - abs(i) * 0.004), (i * 0.023, -0.036, 0.409 - abs(i) * 0.003)], 0.0044, 5)   # stripes of the forehead
    m.block(p, BLACK, (0, 0.030, 0.4055), (0.046, 0.006, 0.006), 0, 1, R(rad(16), 4, "X"))                      # the slot for coins


# ---------------------------------------------------------------- typewriter

def typewriter(m):
    """Black enamel, round keys with nickel rims, a sheet of paper that somebody left in it."""
    k = "typewriter.1"
    m.block(k, BLACK, (0, 0.030, 0.030), (0.42, 0.36, 0.034), 0.010, 2)
    for x in (-0.17, 0.17):
        for y in (-0.12, 0.18): m.turned(k, RUBBER, [(0, 0), (0.018, 0), (0.016, 0.016), (0, 0.016)], up(x, y, 0), 9)
    cheek = fillet([(-0.040, 0.040), (0.200, 0.040), (0.200, 0.186), (0.060, 0.194), (0.010, 0.150)], 0.024, 3)
    for q in (-1, 1): m.plate(k, BLACK, cheek, q * 0.200 - 0.010, q * 0.200 + 0.010, 0.005, 1)
    m.plate(k, BLACK, [(0.196, 0.040), (0.204, 0.040), (0.204, 0.180), (0.196, 0.180)], -0.19, 0.19, 0.0, 1)
    m.plate(k, BLACK, fillet([(-0.010, 0.120), (0.010, 0.150), (0.056, 0.190), (0.052, 0.196), (0.002, 0.156), (-0.020, 0.124)], 0.004, 2), -0.192, 0.192, 0.002, 1)
    letters(m, k, "find_gilt", "БУКВИЦА", (0, 0.0125, 0.1650), 0.022, 0.003, R(rad(-51), 4, "X"), 0.17)
    basket = "typewriter.2"  # the type bars lie in a half ring
    for i in range(21):
        a = rad(-74 + i * 148 / 20); x, z = math.sin(a), math.cos(a)
        m.pipe(basket, NICKEL, [(x * 0.040, 0.030, 0.150), (x * 0.105, 0.042 - 0.020 * z, 0.180 + 0.0 * z)], 0.0020, 3); m.block(basket, NICKEL, (x * 0.110, 0.040 - 0.024 * z, 0.183), (0.006, 0.010, 0.012), 0, 1, R(-a, 4, "Z"))
    for q in (-1, 1):  # spools of the ribbon
        m.turned(basket, BLACK, [(0, 0), (0.038, 0), (0.038, 0.003), (0.030, 0.004), (0.030, 0.018), (0.038, 0.019), (0.038, 0.022), (0, 0.024)], up(q * 0.128, 0.105, 0.196), 16); m.turned(basket, NICKEL, [(0, 0), (0.007, 0), (0.005, 0.010), (0, 0.010)], up(q * 0.128, 0.105, 0.219), 8)
    m.pipe(basket, RED, [(-0.10, 0.082, 0.207), (0, 0.094, 0.214), (0.10, 0.082, 0.207)], 0.004, 5, flat=0.3)
    keys = "typewriter.3"; slope = lambda row: (-0.150 + row * 0.036, 0.074 + row * 0.019)
    for row in range(4):
        y, z = slope(row); n = 10 + int(row > 0)
        for i in range(n):
            x = (i - (n - 1) / 2) * 0.0345 + (0.009 if row % 2 else 0.0)
            m.pipe(keys, NICKEL, [(x, y + 0.004, z - 0.002), (x, y + 0.030, 0.050)], 0.0028, 4, caps=False)
            m.turned(keys, NICKEL, [(0.0132, -0.003), (0.0142, 0.001), (0.0130, 0.0045)], T((x, y, z)) @ R(rad(98), 4, "X"), 8)
            m.turned(keys, CREAM if (row, i) not in ((2, 0), (1, 0), (1, 10)) else RED, [(0.0130, 0.0042), (0, 0.0034)], T((x, y, z)) @ R(rad(98), 4, "X"), 8)
    m.block(keys, BLACK, (0, -0.178, 0.062), (0.200, 0.018, 0.010), 0.004, 2, R(rad(8), 4, "X"))
    for q in (-1, 1): m.pipe(keys, NICKEL, [(q * 0.085, -0.172, 0.060), (q * 0.085, -0.080, 0.044)], 0.003, 5)
    m.plate(keys, BLACK, fillet([(-0.190, 0.014), (-0.030, 0.014), (-0.030, 0.050), (-0.176, 0.040)], 0.008, 3), -0.205, 0.205, 0.004, 2)
    car = "typewriter.4"; cy, cz = 0.125, 0.252
    m.block(car, BLACK, (0, 0.140, 0.208), (0.440, 0.060, 0.020), 0.005, 2); m.block(car, NICKEL, (0, 0.108, 0.219), (0.470, 0.008, 0.008), 0.002, 1)
    for q in (-1, 1): m.plate(car, BLACK, fillet([(0.090, 0.205), (0.176, 0.205), (0.170, 0.262), (0.140, 0.284), (0.108, 0.280), (0.094, 0.250)], 0.014, 3), q * 0.226 - 0.006, q * 0.226 + 0.006, 0.003, 1)
    m.pipe(car, RUBBER, [(-0.218, cy, cz), (0.218, cy, cz)], 0.0235, 14)
    for q in (-1, 1): m.turned(car, BLACK, [(0, 0), (0.008, 0), (0.008, 0.012), (0.022, 0.013), (0.024, 0.017), (0.024, 0.030), (0.020, 0.034), (0, 0.034)], T((q * 0.230, cy, cz)) @ R(rad(-90 * q), 4, "Z"), 14)
    m.pipe(car, NICKEL, [(-0.205, 0.093, 0.262), (0.205, 0.093, 0.262)], 0.0035, 5)
    for x in (-0.12, 0.03, 0.14): m.turned(car, RUBBER, [(0, -0.010), (0.008, -0.010), (0.008, 0.010), (0, 0.010)], T((x, 0.093, 0.262)) @ R(rad(90), 4, "Z"), 7)
    m.pipe(car, NICKEL, [(-0.232, 0.100, 0.262), (-0.262, 0.060, 0.272), (-0.300, 0.022, 0.276), (-0.312, 0.006, 0.262)], [0.005, 0.005, 0.006, 0.008], 6)   # lever of the carriage
    sheet = "typewriter.5"  # comes from behind over the roller, ends in a curl
    path = fillet([(0, y, z) for y, z in ((0.182, 0.300), (0.158, 0.262), (0.150, 0.236), (0.118, 0.226), (0.1005, 0.246), (0.106, 0.274), (0.120, 0.315), (0.128, 0.360), (0.126, 0.405), (0.114, 0.446))], 0.02, 2, False)
    loft(m, sheet, PAPER, [[Vector((x, p.y + off, p.z)) for x, off in ((-0.105, 0), (0.105, 0), (0.105, 0.0008), (-0.105, 0.0008))] for p in path])
    for i in range(5):  # what was typed last
        z = 0.402 - i * 0.021; y = 0.1262 + (0.0012 if 0.34 < z < 0.38 else 0) - 0.0014
        wide = (0.070, 0.150, 0.158, 0.146, 0.085)[i]; x = -0.079
        while x < -0.079 + wide:
            w = 0.010 + 0.017 * ((i * 7 + int(x * 900)) % 5) / 4; m.block(sheet, BLACK, (x + w / 2 + (0.05 if i == 0 else 0), y - (0.404 - z) * 0.0, z), (w, 0.0012, 0.0052), 0, 1); x += w + 0.006


# ---------------------------------------------------------------- guitar

def guitar(m):
    """Six pegs, five strings and a sticker of a sun. Stands upright on its lower edge."""
    body, zc = "guitar.1", 0.0
    def outline(k=0.0, n=40):
        pts = []
        for i in range(n):  # half of a figure eight, from the lower edge up
            z = 0.485 * (0.5 - 0.5 * math.cos(math.pi * i / (n - 1)))
            w = 0.188 * math.sqrt(max(1 - ((z - 0.165) / 0.170) ** 2, 0)) if z < 0.165 else None
            if w is None:
                s = [(0.165, 0.188), (0.215, 0.180), (0.265, 0.146), (0.300, 0.126), (0.335, 0.126), (0.370, 0.138), (0.405, 0.142), (0.440, 0.130), (0.465, 0.100), (0.480, 0.060), (0.4855, 0.0)]
                for (za, wa), (zb, wb) in zip(s, s[1:]):
                    if za <= z <= zb + 1e-6: t = (z - za) / (zb - za); w = wa + (wb - wa) * t; break
            pts.append((max(w + k, 0.0), z))
        pts[0] = (0.0, -0.0 - k)
        return pts
    half = outline(); smoothed = [half[0]] + [((a[0] + 2 * b[0] + c[0]) / 4, (a[1] + 2 * b[1] + c[1]) / 4) for a, b, c in zip(half, half[1:], half[2:])] + [half[-1]]
    line = [(x, z) for x, z in smoothed] + [(-x, z) for x, z in smoothed[-2:0:-1]]
    hole = [(0.044 * math.cos(a), 0.300 + 0.044 * math.sin(a)) for a in [i * math.tau / 20 for i in range(20)]]
    grow = lambda k: [(x * (1 + k / 0.18), 0.24 + (z - 0.24) * (1 + k / 0.24)) for x, z in line]
    m.plate(body, "find_deck", line, 0.040, 0.046, 0.002, 1, [hole], face)
    m.plate(body, VENEER, grow(0.0015), -0.044, 0.041, 0.005, 2, (), face)
    m.plate(body, BLACK, [(x * 0.99, z) for x, z in hole], 0.0412, 0.0418, 0, 1, (), face)
    for r, mat in ((0.0475, "find_black"), (0.0535, RED)): m.turned(body, mat, [(r, 0.0), (r, 0.0008), (r + 0.004, 0.0008), (r + 0.004, 0.0)], out(0, -0.046, 0.300), 28)
    m.block(body, BLACK, (0, -0.050, 0.138), (0.118, 0.009, 0.020), 0.003, 2); m.block(body, CREAM, (0, -0.0555, 0.142), (0.074, 0.004, 0.004), 0, 1)
    # a sun somebody stuck on it
    m.turned(body, "find_gilt", [(0, 0), (0.017, 0), (0.017, 0.0008), (0, 0.0008)], out(0.098, -0.046, 0.118), 14)
    for i in range(10): a = i * math.tau / 10; m.block(body, "find_gilt", (0.098 + 0.024 * math.cos(a), -0.0464, 0.118 + 0.024 * math.sin(a)), (0.010, 0.0008, 0.0036), 0, 1, R(-a, 4, "Y"))
    neck = "guitar.2"
    m.plate(neck, VENEER, [(0.0, 0.470), (0.030, 0.470), (0.030, 0.500), (0.017, 0.530), (0.014, 0.845), (0.0, 0.845)][::-1], -0.024, 0.024, 0.009, 2, (), T((0, -0.046, 0)))
    m.block(neck, BLACK, (0, -0.0495, 0.605), (0.050, 0.007, 0.480), 0.002, 1)
    for i in range(17): z = 0.845 - (0.845 - 0.142) * (1 - 2 ** (-(i + 1) / 12)); m.block(neck, NICKEL, (0, -0.0535, z), (0.049, 0.002, 0.0022), 0, 1)
    for n in (5, 7, 9): z = 0.845 - (0.845 - 0.142) * (1 - 2 ** (-(n - 0.5) / 12)); m.turned(neck, CREAM, [(0, 0), (0.0045, 0), (0.0045, 0.0006), (0, 0.0006)], out(0, -0.0528, z), 10)
    m.block(neck, CREAM, (0, -0.0515, 0.847), (0.049, 0.010, 0.005), 0, 1)
    head = "guitar.3"; lean = T((0, -0.034, 0.848)) @ R(rad(-13), 4, "X")
    n = len(m.parts.get(head, []))
    m.plate(head, VENEER, fillet([(-0.025, 0.0), (0.025, 0.0), (0.036, 0.040), (0.036, 0.170), (0.014, 0.186), (0.0, 0.178), (-0.014, 0.186), (-0.036, 0.170), (-0.036, 0.040)], 0.006, 2), -0.004, 0.012, 0.003, 1, (), face)
    for q in (-1, 1):
        for i in range(3):
            z = 0.055 + i * 0.045
            m.pipe(head, NICKEL, [(q * 0.034, 0.004, z), (q * 0.052, 0.004, z)], 0.0030, 6); m.block(head, CREAM, (q * 0.060, 0.004, z), (0.018, 0.010, 0.020), 0.004, 2)
            m.turned(head, NICKEL, [(0, 0), (0.0055, 0), (0.0040, 0.010), (0, 0.011)], out(q * 0.022, -0.011, z), 8)
    moved(m, head, lean, n)
    for i in range(6):  # one of them has long been gone
        if i == 4: continue
        x0, x1 = -0.030 + i * 0.012, -0.019 + i * 0.0076
        m.pipe(neck if i % 2 else body, NICKEL, [(x0, -0.0582, 0.142), (x1, -0.0570, 0.848)], 0.0011 + 0.0003 * (5 - i) / 2, 4, caps=False)


# ---------------------------------------------------------------- time capsule

def capsule(m):
    """A steel tube with bolted flanges in two saddles, a bronze plate on its belly."""
    z, r, l = 0.200, 0.120, 0.36; t = "capsule.1"
    m.pipe(t, STEEL, [(-l, 0, z), (l, 0, z)], r, 32, grain=2.0)
    for x in (-0.20, 0.20): m.pipe(t, STEEL, [(x - 0.006, 0, z), (x + 0.006, 0, z)], r + 0.006, 32)
    for q in (-1, 1):
        cap = f"capsule.{2 if q < 0 else 3}"; turn = T((q * l, 0, z)) @ R(rad(-90 * q), 4, "Z")
        m.turned(cap, STEEL, [(0, -0.002), (r + 0.034, -0.002), (r + 0.036, 0.0), (r + 0.036, 0.016), (r + 0.034, 0.018), (r + 0.012, 0.018), (r + 0.012, 0.022), (r + 0.036, 0.022), (r + 0.036, 0.040), (r + 0.034, 0.042), (r - 0.030, 0.042), (r - 0.040, 0.050), (0, 0.050)], turn, 28)
        for i in range(10):
            a = i * math.tau / 10 + 0.31; p = (q * (l + 0.040), (r + 0.022) * math.cos(a), z + (r + 0.022) * math.sin(a)); nut(m, cap, p, (q, 0, 0), 0.0130, BRASS); nut(m, cap, (q * (l - 0.001), p[1], p[2]), (-q, 0, 0), 0.0120, STEEL)
        m.pipe(cap, STEEL, [(q * (l + 0.048), 0, z + 0.050), (q * (l + 0.090), 0, z + 0.050), (q * (l + 0.090), 0, z - 0.050), (q * (l + 0.048), 0, z - 0.050)], 0.0095, 10, 0.026, 4)
        foot = f"capsule.{4 if q < 0 else 5}"
        m.plate(foot, WOOD, fillet([(-0.150, 0.0), (0.150, 0.0), (0.150, 0.062)], 0.006, 2) + [((r + 0.002) * math.cos(a), z + (r + 0.002) * math.sin(a)) for a in [rad(-28 - i * 124 / 10) for i in range(11)]] + [(-0.150, 0.062)], q * 0.20 - 0.030, q * 0.20 + 0.030, 0.004, 1)
    plate = "capsule.6"  # bent round the tube
    def shell(part, mat, half, a0, a1, r0, r1):
        rows = []; n = 14
        for i in range(n + 1):
            a = rad(a0 + (a1 - a0) * i / n); rows.append([Vector((x, -rr * math.cos(a), z + rr * math.sin(a))) for x, rr in ((-half, r0), (half, r0), (half, r1), (-half, r1))])
        return loft(m, part, mat, rows)
    shell(plate, "find_bronze", 0.150, -30, 42, r - 0.001, r + 0.0045); shell(plate, BRASS, 0.142, -26, 38, r + 0.003, r + 0.0055)
    shell(plate, "find_bronze", 0.137, -23.5, 35.5, r + 0.004, r + 0.0062)
    for x in (-0.128, 0.128):
        for a in (-18, 30): m.turned(plate, BRASS, [(0, 0), (0.0058, 0), (0.0040, 0.0035), (0, 0.0045)], T((x, 0, z)) @ R(rad(-a), 4, "X") @ out(0, -r - 0.006, 0), 8)
    for text, a, high, wide in (("ПОТОМКАМ", 18, 0.036, 0.232), ("ВСКРЫТЬ ПОСЛЕ СДАЧИ ДОМА", 1, 0.0140, 0.236), ("БРИГАДА № 1", -13, 0.0140, 0.150)):
        ob = letters(m, plate, BRASS, text, (0, 0, 0), high, 0.0040 if high > 0.02 else 0.0, None, wide); ob.matrix_world = T((0, 0, z)) @ R(rad(-a), 4, "X") @ T((0, -r - (0.0066 if high > 0.02 else 0.0072), 0)) @ ob.matrix_world


# ---------------------------------------------------------------- what they break into

INSIDE = {"samovar": "find_soot", "radio": "wood_raw", "cat": "find_biscuit", "typewriter": IRON, "guitar": "wood_raw", "capsule": "find_soot",
          "motorbike": IRON, "trolley": "brick_core", "boat": "wood_raw"}
# thing -> part -> planes it breaks along: a point and which way the plane looks
CUTS = {
    "samovar": {"2": [((0.02, 0, 0.29), (1, 0.35, 0.25))]},
    "radio": {"1": [((0.08, 0, 0.55), (1, 0.1, 0.3))], "2": [((0.05, 0, 0.55), (1, 0.0, -0.28))], "6": [((-0.12, 0, 0.9), (1, 0.2, 0.1))]},
    "cat": {"1": [((0, 0, 0.255), (0.12, 0.15, 1)), ((0.01, 0, 0.1), (1, 0.25, -0.2)), ((0, 0.01, 0.1), (0.1, 1, 0.45))]},
    "typewriter": {"1": [((-0.03, 0, 0.1), (1, 0.2, 0.1))], "3": [((0.04, 0, 0.1), (1, -0.25, 0))]},
    "guitar": {"1": [((0.02, 0, 0.2), (1, 0, 0.32))], "2": [((0, 0, 0.66), (0.1, 0.5, 1))]},
    "capsule": {"1": [((0.06, 0, 0.2), (1, 0.3, 0.15))]},
}


def cut(ob, planes, inside):
    """Several objects out of one; every closed shell in it gets a new face where the plane went through."""
    parts = [ob]
    for at, way in planes:
        fresh = []
        for o in parts:
            for sign in (1, -1):
                bm = bmesh.new(); bm.from_mesh(o.data)
                bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), plane_co=at, plane_no=Vector(way) * sign, clear_outer=True)
                if not bm.faces: bm.free(); continue
                me = o.data.copy(); slot = [s.name for s in me.materials].index(inside) if inside in [s.name for s in me.materials] else len(me.materials)
                if slot == len(me.materials): me.materials.append(bpy.data.materials.get(inside) or bpy.data.materials.new(inside))
                _close(bm, at, Vector(way).normalized(), slot); bm.to_mesh(me); bm.free()
                n = bpy.data.objects.new(o.name, me); bpy.context.collection.objects.link(n); fresh.append(n)
            bpy.data.objects.remove(o)
        parts = fresh
    return parts


def _close(bm, at, way, slot):
    """Shells that were welded only along smooth seams have open rims, too: each loop in the plane is closed by itself."""
    bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if abs((v.co - Vector(at)).dot(way)) < 1e-5], dist=1e-5)
    rim = [e for e in bm.edges if len(e.link_faces) == 1 and all(abs((v.co - Vector(at)).dot(way)) < 1e-4 for v in e.verts)]
    left = set(rim); uv = bm.loops.layers.uv.active; col = bm.loops.layers.color.active or bm.loops.layers.color.get("Color")
    while left:
        e = left.pop(); chain = [e.verts[0], e.verts[1]]
        while True:
            nxt = next((f for f in chain[-1].link_edges if f in left), None)
            if nxt is None: break
            left.discard(nxt); chain.append(nxt.other_vert(chain[-1]))
            if chain[-1] is chain[0]: break
        if chain[-1] is not chain[0] or len(chain) < 4: continue
        try: f = bm.faces.new(chain[:-1])
        except ValueError: continue
        f.normal_update(); inner = sum((v.co for v in f.verts), Vector()) / len(f.verts)
        f.material_index = slot; f.smooth = False
        for l in f.loops:
            q = l.vert.co - inner; side = way.orthogonal().normalized(); l[uv].uv = (q.dot(side) / 0.5, q.dot(way.cross(side)) / 0.5)
            if col: l[col] = (0.8, 0.8, 0.8, 1)
    bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if f.material_index == slot]); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])


def join(name, obs):
    for o in bpy.context.selected_objects: o.select_set(False)
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1: bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active; ob.name = name; ob.data.name = name; return ob


def twin(ob):
    n = ob.copy(); n.data = ob.data.copy(); bpy.context.collection.objects.link(n); return n


def main(folder):
    from finds_big import motorbike, trolley, boat, hook, CUTS as BIG
    bpy.ops.wm.read_factory_settings(use_empty=True)
    only = sys.argv[2:]; whole, broken = [], []
    for draw in (samovar, radio, motorbike, cat, trolley, typewriter, guitar, capsule, boat):
        name = draw.__name__
        if only and name not in only: continue
        m = Machine(); draw(m); parts = m.finish(); bake_ao(parts, 32, 0.35)
        copies = [(p.name.split(".")[1], twin(p)) for p in parts]; n = 0
        for which, p in copies:
            planes = {**CUTS, **BIG}.get(name, {}).get(which, [])
            for piece in cut(p, planes, INSIDE[name]) if planes else [p]: n += 1; piece.data.validate(); piece.name = piece.data.name = f"{name}_{n}"; broken.append(piece)
        whole.append(join(name, parts)); print(name, len(whole[-1].data.polygons), "triangles,", n, "pieces,", [s.name for s in whole[-1].data.materials])
        for o in whole + broken: o.hide_render = True
    for o in whole + broken: o.hide_render = False
    os.makedirs(folder, exist_ok=True)
    if not only or "hook" in only:
        m = Machine(); hook(m); parts = m.finish(); bake_ao(parts, 32, 0.35); one = join("hook", parts); print("hook", len(one.data.polygons), "triangles"); export(os.path.join(folder, "hook.glb"), [one])
    if whole: export(os.path.join(folder, "finds.glb"), whole); export(os.path.join(folder, "broken.glb"), broken)


if __name__ == "__main__": main(sys.argv[1])
