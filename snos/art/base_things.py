"""What does not break in the yard of the brigade: python base_things.py OUT.glb
The steel rack with the board for the tools, the wall for the trophies, the trophies themselves (t_<order>), their numbers
(n_<i>, brass ones are the same plates in another paint) and the lamps. Everything stands before its board: front to -Y,
the ground is z 0 and the middle of the board x 0; a trophy has its origin where it is hung or stood."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import bmesh
from mathutils import Matrix, Vector
from kit import bake_ao, export
from smooth import Machine, fillet

R, T = Matrix.Rotation, Matrix.Translation
rad = math.radians
OLD, DARK, RUST, BOARD, IRON = "wood_old", "steel_dark", "rust", "board_dark", "iron"
SHEET = 1024
face = R(rad(-90), 4, "Z")        # a plate drawn as (x, z) that looks to -Y: thick from -x0 to -x1


def up(x, y, z): return T((x, y, z)) @ R(rad(90), 4, "X")      # turned parts: axis up
def out(x, y, z): return T((x, y, z)) @ R(rad(180), 4, "Z")    # axis towards the one who looks


def ring(m, part, mat, middle, r, thick, turn=None, sides=32, tube=10):
    """A torus round the Y axis."""
    line = [(r + thick * math.cos(a), thick * math.sin(a)) for a in [i * math.tau / tube for i in range(tube + 1)]]
    return m.turned(part, mat, line, T(middle) @ (turn or Matrix.Identity(4)), sides)


def picture(m, part, surface, box, x0, x1, z0, z1, y):
    """A piece of a painted sheet, `box` in its pixels from the upper left corner."""
    bm = bmesh.new(); vs = [bm.verts.new(p) for p in ((x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1))]; bm.faces.new(vs)
    ob = m._keep(part, bm, surface, None, False)
    u0, v1, u1, v0 = box[0] / SHEET, 1 - box[1] / SHEET, box[2] / SHEET, 1 - box[3] / SHEET
    for i, c in zip(ob.data.polygons[0].loop_indices, ((u0, v0), (u1, v0), (u1, v1), (u0, v1))): ob.data.uv_layers[0].data[i].uv = c
    return ob


def boards(m, part, x0, x1, z0, z1, n, y=0.0, thick=0.03):
    """Lying planks, painted dark so that chalk shows."""
    h = (z1 - z0) / n
    for i in range(n): m.block(part, BOARD, ((x0 + x1) / 2, y + thick / 2, z0 + (i + 0.5) * h), (x1 - x0, thick, h - 0.006), 0.004, 1)


def tin_lamp(m, part, x, y, z, out_by=0.55):
    """A tin shade on a bent pipe: comes over the edge of the board and shines down on it."""
    m.pipe(part, DARK, [(x, y, z - 0.25), (x, y, z + 0.22), (x, y - out_by, z + 0.30), (x, y - out_by, z + 0.16)], 0.014, 8, 0.12, 5)
    m.turned(part, "machine_green", [(0.030, 0.17), (0.045, 0.15), (0.05, 0.10), (0.17, 0.0), (0.175, -0.005), (0.165, 0.0), (0.045, 0.092), (0.0, 0.10)], up(x, y - out_by, z), 22)


# ---------------------------------------------------------------- boards

def rack(m):
    """For the tools. Behind the bench of the workshop, on legs of its own."""
    p, w, z0, z1 = "rack", 2.85, 1.0, 2.46
    for x in (-2.6, 0, 2.6): m.block(p, DARK, (x, 0.06, z1 / 2 + 0.01), (0.06, 0.05, z1 - 0.02), 0.004, 1)
    boards(m, p, -w, w, z0, z1, 7)
    m.block(p, OLD, (0, -0.10, z0 - 0.02), (2 * w, 0.24, 0.035), 0.004, 1)
    for x in (-2.6, 0, 2.6): m.pipe(p, DARK, [(x, 0.03, z0 - 0.22), (x, -0.17, z0 - 0.045)], 0.009, 6)


def wall(m):
    """For the trophies: planks between steel posts under a little roof of its own, three lamps over it."""
    p, w, z0, z1 = "wall", 4.85, 0.30, 2.72
    for i in range(5):
        x = -4.6 + i * 2.3
        m.block(p, DARK, (x, 0.07, 1.42), (0.09, 0.08, 2.84), 0.006, 1); m.pipe(p, DARK, [(x, 0.10, 1.9), (x, 1.05, -0.02)], 0.028, 8)
    boards(m, p, -w, w, z0, z1, 10)
    for i in range(6): m.block(p, DARK, (-w + 0.02 + i * (2 * w - 0.04) / 5, -0.006, (z0 + z1) / 2), (0.05, 0.012, z1 - z0 - 0.01), 0, 1)
    slab = [(-0.42, 2.86), (0.34, 3.04), (0.34, 3.07), (-0.42, 2.89)]
    m.plate(p, "zinc", slab, -w - 0.12, w + 0.12, 0.004, 1)
    for i in range(5): m.pipe(p, DARK, [(-4.6 + i * 2.3, -0.36, 2.87), (-4.6 + i * 2.3, 0.05, 2.70)], 0.012, 6)


def lamps(m):
    tin_lamp(m, "lamp", 0, 0, 0)
    m.turned("bulb", "lens", [(0, -0.030), (0.030, -0.018), (0.040, 0.012), (0.030, 0.045), (0.014, 0.07), (0, 0.07)], up(0, -0.55, 0.0), 12)
    m.pipe("hung", DARK, [(0, 0, 0.0), (0, 0, 0.62)], 0.006, 5)
    m.turned("hung", "machine_green", [(0.030, 0.17), (0.045, 0.15), (0.05, 0.10), (0.20, 0.0), (0.205, -0.005), (0.195, 0.0), (0.045, 0.092), (0.0, 0.10)], up(0, 0, 0), 22)
    m.turned("pear", DARK, [(0, 0.045), (0.018, 0.045), (0.020, 0.0), (0, 0.0)], up(0, 0, 0), 8)


# ---------------------------------------------------------------- trophies, in the order of the orders

def shed(m):
    """The door of the old shed with its horseshoe. Stands on the ground, leaning against the wall."""
    p = "t_shed"; lean = T((0, -0.30, 0.0)) @ R(rad(-7), 4, "X")
    wide = [0.17, 0.155, 0.18, 0.16, 0.17]; x = -sum(wide) / 2
    for i, w in enumerate(wide):
        low = (0.0, 0.05, 0.0, 0.02, 0.09)[i]
        m.block(p, OLD if i != 3 else "log_dark", (x + w / 2, 0.0, 0.93 + low / 2), (w - 0.006, 0.03, 1.86 - low), 0.005, 1, None); m.parts[p][-1].matrix_world = lean @ m.parts[p][-1].matrix_world; x += w
    def on(ob): ob.matrix_world = lean @ ob.matrix_world
    for z in (0.34, 1.50): on(m.block(p, OLD, (0, -0.032, z), (0.80, 0.035, 0.13), 0.006, 1))
    on(m.block(p, OLD, (0, -0.030, 0.92), (0.11, 0.030, 1.22), 0.006, 1, R(rad(-32), 4, "Y")))
    for z in (0.34, 1.50):
        on(m.plate(p, RUST, fillet([(-0.44, z - 0.03), (0.22, z - 0.016), (0.27, z), (0.22, z + 0.016), (-0.44, z + 0.03)], 0.008), 0.050, 0.057, 0.001, 1, at=face))
        for bx in (-0.34, -0.12, 0.10): on(m.turned(p, RUST, [(0, 0.0), (0.014, 0.0), (0.010, 0.008), (0, 0.010)], out(bx, -0.057, z), 8))
    # horseshoe with its nails, the right way up
    pts = [(0.0 + 0.085 * math.sin(rad(a)) * (1.0 if abs(a) < 120 else 0.86), -0.026, 1.22 - 0.095 * math.cos(rad(a))) for a in range(-150, 151, 15)]
    on(m.pipe(p, IRON, [(x, y, z) for x, y, z in pts], 0.017, 8, flat=1.0))
    on(m.pipe(p, DARK, [(0.33, -0.018, 0.84), (0.33, -0.07, 0.86), (0.33, -0.07, 1.02), (0.33, -0.018, 1.04)], 0.010, 8, 0.03, 4))


def birches(m):
    """A slice of the thickest birch, as wide as a cart wheel, on a trestle. Stands on the ground."""
    p = "t_birches"; r, z, n = 0.44, 0.88, 40
    wob = [1 + 0.018 * math.sin(3 * a + 1) + 0.012 * math.sin(7 * a) for a in [i * math.tau / n for i in range(n)]]
    lean = T((0, -0.34, z)) @ R(rad(-9), 4, "X")
    bm = bmesh.new(); front, back = [], []
    rows = [(1.0, 0.115), (1.012, 0.04), (1.0, -0.05), (0.985, -0.115)]
    rings = [[bm.verts.new((r * k * wob[i] * math.cos(i * math.tau / n), y, r * k * wob[i] * math.sin(i * math.tau / n))) for i in range(n)] for k, y in rows]
    for a, b in zip(rings, rings[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.faces[0].normal.dot(bm.faces[0].calc_center_median()) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    ob = m._keep(p, bm, "bark_birch", lean)
    uv = ob.data.uv_layers[0]
    for f in ob.data.polygons:
        for l in f.loop_indices:
            c = ob.data.vertices[ob.data.loops[l].vertex_index].co; a = math.atan2(c.z, c.x) % math.tau
            if a < 1e-4 and f.center.z < 0: a = math.tau
            uv.data[l].uv = (c.y / 1.0, a * r / 1.2)
    for y, sign, mat in ((-0.115, 1, "wood_fresh_end"), (0.115, -1, "wood_end")):
        k = 0.985 if sign > 0 else 1.0
        bm = bmesh.new(); vs = [bm.verts.new((r * k * wob[i] * math.cos(i * math.tau / n), y, r * k * wob[i] * math.sin(i * math.tau / n))) for i in range(n)]
        bm.faces.new(vs if sign > 0 else vs[::-1]); ob = m._keep(p, bm, mat, lean, False)
        for l in ob.data.polygons[0].loop_indices:
            c = ob.data.vertices[ob.data.loops[l].vertex_index].co; ob.data.uv_layers[0].data[l].uv = (0.5 + c.x / r * 0.47, 0.5 + c.z / r * 0.47)
    for q in (-1, 1):  # trestle
        m.block(p, OLD, (q * 0.27, -0.33, 0.24), (0.07, 0.42, 0.07), 0.005, 1)
        for d in (-1, 1): m.pipe(p, OLD, [(q * 0.27, -0.33 + d * 0.10, 0.24), (q * 0.31, -0.33 + d * 0.22, 0.0)], 0.028, 6)
        m.block(p, OLD, (q * 0.25, -0.33, 0.345), (0.09, 0.30, 0.15), 0.006, 1, R(rad(q * 32), 4, "Y"))
    m.block(p, OLD, (0, -0.33, 0.235), (0.6, 0.05, 0.05), 0.004, 1)


def izba(m):
    """The carved casing of a window from the log house, blue on white. Its origin is the middle of the opening."""
    p = "t_izba"; W, H = 0.40, 0.56  # half the opening
    blue, white = "paint_blue", "paint_white"
    pl = lambda mat, pts, a, b, bevel=0.004, holes=(): m.plate(p, mat, pts, a, b, bevel, 1, holes, face)
    pl(white, [(-W - 0.17, -H - 0.13), (W + 0.17, -H - 0.13), (W + 0.17, H + 0.10), (-W - 0.17, H + 0.10)], 0.0, 0.030, 0.004, [[(-W, -H), (W, -H), (W, H), (-W, H)]])
    for q in (-1, 1):
        pl(blue, [(q * W, -H), (q * (W + 0.045), -H), (q * (W + 0.045), H), (q * W, H)][::q], 0.028, 0.046)
        for i in range(5):  # turned beads and lozenges down the sides
            z = -0.44 + i * 0.22; x = q * (W + 0.105)
            pl(blue, [(x - 0.038, z), (x, z - 0.075), (x + 0.038, z), (x, z + 0.075)], 0.028, 0.044, 0.006)
            if i < 4: m.turned(p, blue, [(0, 0.0), (0.020, 0.0), (0.014, 0.012), (0, 0.016)], out(x, -0.030, z + 0.11), 10)
    # a sill with a sawn apron
    pl(blue, [(-W - 0.21, -H - 0.13), (W + 0.21, -H - 0.13), (W + 0.21, -H - 0.085), (-W - 0.21, -H - 0.085)], 0.0, 0.085, 0.006)
    apron = [(-W - 0.15, -H - 0.13)]; n = 7; step = (2 * W + 0.30) / n
    for i in range(n):
        x = -W - 0.15 + i * step
        apron += [(x + step * t, -H - 0.13 - d) for t, d in ((0.04, 0.05), (0.18, 0.085), (0.32, 0.075), (0.42, 0.105), (0.5, 0.15), (0.58, 0.105), (0.68, 0.075), (0.82, 0.085), (0.96, 0.05))]
    apron.append((W + 0.15, -H - 0.13)); pl(white, apron, 0.004, 0.026, 0.002)
    for i in range(n): m.turned(p, blue, [(0, 0.0), (0.017, 0.0), (0.012, 0.010), (0, 0.013)], out(-W - 0.15 + (i + 0.5) * step, -0.026, -H - 0.185), 10)
    # the crown: a cornice, over it a gable with a rising sun
    pl(blue, [(-W - 0.23, H + 0.10), (W + 0.23, H + 0.10), (W + 0.25, H + 0.15), (-W - 0.25, H + 0.15)], 0.0, 0.095, 0.006)
    crown = [(-W - 0.17, H + 0.15), (W + 0.17, H + 0.15), (W + 0.10, H + 0.20), (W - 0.02, H + 0.235), (W - 0.10, H + 0.33), (0.13, H + 0.42), (0.05, H + 0.50), (0, H + 0.55), (-0.05, H + 0.50), (-0.13, H + 0.42), (-W + 0.10, H + 0.33), (-W + 0.02, H + 0.235), (-W - 0.10, H + 0.20)]
    pl(white, crown, 0.004, 0.030, 0.003)
    m.turned(p, blue, [(0, 0.0), (0.075, 0.0), (0.068, 0.018), (0.02, 0.026), (0, 0.026)], out(0, -0.030, H + 0.185), 18)
    for a in range(-70, 71, 20):
        x, z = math.sin(rad(a)), math.cos(rad(a)); far = 0.215 if abs(a) < 60 else 0.25
        pl("paint_yellow", [(x * 0.095 - z * 0.010, H + 0.185 + z * 0.095 + x * 0.010), (x * 0.095 + z * 0.010, H + 0.185 + z * 0.095 - x * 0.010), (x * far + z * 0.018, H + 0.185 + z * far - x * 0.018), (x * far - z * 0.018, H + 0.185 + z * far + x * 0.018)][::1], 0.028, 0.042, 0.003)
    # the frame of the window itself, one pane of four is left
    for q in (-1, 1): m.block(p, white, (q * (W - 0.03), -0.005, 0), (0.055, 0.04, 2 * H - 0.004), 0.004, 1)
    for z, x, w in ((H - 0.03, 0, 2 * W), (-H + 0.03, 0, 2 * W), (0.16, 0, 2 * W)): m.block(p, white, (x, -0.005, z), (w - 0.004, 0.038, 0.05), 0.004, 1)
    m.block(p, white, (0, -0.005, 0), (0.05, 0.036, 2 * H - 0.02), 0.004, 1)
    m.block(p, "glass", (-W / 2, -0.004, -0.18), (W - 0.07, 0.004, 0.62), 0, 1)


def fences(m):
    """Six pickets of the red front garden, on what is left of their rails."""
    p = "t_fences"
    for z in (-0.30, 0.34): m.block(p, OLD, (0.02 if z > 0 else -0.03, -0.022, z), (1.12, 0.035, 0.075), 0.005, 1, R(rad(1.0 if z > 0 else -1.5), 4, "Y"))
    tilt = (-2, 1.5, 0, -1, 9, 0); drop = (0, 0.03, -0.02, 0.02, -0.16, 0.01)
    for i in range(6):
        x = -0.46 + i * 0.184; turn = T((x, 0, drop[i])) @ R(rad(tilt[i]), 4, "Y")
        top = [(0.055, 0.56), (0.055, 0.60), (0.075, 0.645), (0.045, 0.70), (0.0, 0.77), (-0.045, 0.70), (-0.075, 0.645), (-0.055, 0.60), (-0.055, 0.56)]
        low = [(-0.055, -0.70), (0.055, -0.70)] if i != 2 else [(-0.055, -0.44), (-0.03, -0.50), (-0.005, -0.42), (0.02, -0.53), (0.055, -0.46)]
        m.plate(p, "paint_red", low + top, 0.041, 0.064, 0.004, 1, at=turn @ face)
        for z in (-0.30, 0.34): m.turned(p, RUST, [(0, 0), (0.008, 0), (0.006, 0.004), (0, 0.005)], turn @ out(0.004, -0.064, z - drop[i]), 7)


def barn(m):
    """The padlock of the barn: as big as a loaf, on its hasp and three links of chain."""
    p = "t_barn"
    m.plate(p, DARK, fillet([(-0.10, 0.24), (0.10, 0.24), (0.10, 0.46), (-0.10, 0.46)], 0.03), 0.0, 0.012, 0.003, 1, at=face)
    for x in (-0.07, 0.07):
        for z in (0.275, 0.425): m.turned(p, RUST, [(0, 0), (0.014, 0), (0.010, 0.010), (0, 0.012)], out(x, -0.012, z), 8)
    m.pipe(p, DARK, [(-0.045, -0.01, 0.35), (-0.045, -0.085, 0.35), (0.045, -0.085, 0.35), (0.045, -0.01, 0.35)], 0.016, 10, 0.035, 5)
    m.pipe(p, "dark_steel", [(-0.115, -0.075, 0.02), (-0.115, -0.075, 0.22), (-0.09, -0.075, 0.30), (0.0, -0.075, 0.34), (0.09, -0.075, 0.30), (0.115, -0.075, 0.22), (0.115, -0.075, 0.02)], 0.026, 12, 0.06, 5)
    body = [(-0.19, 0.06), (0.19, 0.06), (0.215, -0.06), (0.18, -0.22), (0.10, -0.33), (0.0, -0.36), (-0.10, -0.33), (-0.18, -0.22), (-0.215, -0.06)]
    m.plate(p, "digger_rust", fillet(body, 0.05, 4), 0.012, 0.138, 0.022, 3, at=face)
    m.plate(p, "bronze", fillet([(-0.055, 0.0), (0.055, 0.0), (0.06, -0.12), (0.0, -0.20), (-0.06, -0.12)], 0.025, 4), 0.138, 0.150, 0.004, 2, at=face)
    m.turned(p, "iron", [(0, 0), (0.020, 0), (0.020, 0.003), (0, 0.003)], out(0, -0.150, -0.055), 14); m.block(p, "iron", (0, -0.152, -0.095), (0.014, 0.004, 0.06), 0, 1)
    for x, z in ((-0.14, -0.0), (0.14, -0.0), (0.0, -0.29)): m.turned(p, "bronze", [(0, 0), (0.016, 0), (0.012, 0.009), (0, 0.012)], out(x, -0.138, z), 10)
    for i in range(4):
        at = T((0.045 + 0.02 * i, -0.075, 0.27 - 0.0)) if False else T((0.20 + 0.012 * i, -0.055, 0.30 - i * 0.125)); turn = R(rad(90 if i % 2 else 0), 4, "Z")
        link = [(0.034 * math.cos(a), 0, (0.045 if math.sin(a) > 0 else -0.045) + 0.034 * math.sin(a)) for a in [k * math.tau / 16 for k in range(17)]]
        ob = m.pipe(p, DARK, link, 0.0125, 8, caps=False); ob.matrix_world = at @ turn
    m.pipe(p, DARK, [(0.09, -0.012, 0.36), (0.15, -0.05, 0.385), (0.205, -0.055, 0.36), (0.205, -0.055, 0.33)], 0.0125, 8, 0.03, 4)


def tub(m):
    """The bath of the two-storey house: cast iron on lion's feet, chipped. Stands on the ground, long side to the front."""
    p = "t_chain"; n = 44; L, B, top = 0.86, 0.38, 0.62; at = T((0, -0.62, 0))
    def oval(l, b, z, shift=0.0, pw=2.6):
        pts = []
        for i in range(n):
            a = i * math.tau / n; c, s = math.cos(a), math.sin(a)
            pts.append(Vector((shift + l * abs(c) ** (2 / pw) * (1 if c > 0 else -1), b * abs(s) ** (2 / pw) * (1 if s > 0 else -1), z)))
        return pts
    def skin(rings, mat, part=p):
        bm = bmesh.new(); vs = [[bm.verts.new(v) for v in r] for r in rings]
        for a, b in zip(vs, vs[1:]):
            for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        bm.faces.new(vs[-1]); bm.normal_update()
        return m._keep(part, bm, mat, at)
    outer = [oval(L, B, top), oval(L - 0.015, B - 0.015, top - 0.03), oval(L - 0.05, B - 0.04, top - 0.12), oval(L - 0.11, B - 0.075, 0.34, -0.01), oval(L - 0.19, B - 0.12, 0.20, -0.02), oval(L - 0.32, B - 0.20, 0.155, -0.02)]
    skin([r for r in outer], "bath")
    inner = [oval(L - 0.045, B - 0.045, top + 0.012), oval(L - 0.075, B - 0.07, top - 0.06), oval(L - 0.14, B - 0.105, 0.38, -0.01), oval(L - 0.22, B - 0.15, 0.24, -0.02), oval(L - 0.34, B - 0.225, 0.20, -0.02)]
    ob = skin(inner, "bath"); ob.data.flip_normals()
    rim = oval(L + 0.004, B + 0.004, top + 0.004); m.pipe(p, "bath", [at @ v for v in rim + rim[:1]], 0.024, 9, caps=False)
    for x in (-0.52, 0.50):
        for q in (-1, 1):
            foot = [(x, -0.62 + q * 0.20, 0.23), (x, -0.62 + q * 0.29, 0.17), (x, -0.62 + q * 0.30, 0.09), (x, -0.62 + q * 0.27, 0.035)]
            m.pipe(p, "digger_rust", [Vector(f) for f in foot], [0.045, 0.040, 0.028, 0.034], 9)
            m.turned(p, "digger_rust", [(0, 0), (0.046, 0), (0.05, 0.02), (0.03, 0.045), (0, 0.05)], up(x, -0.62 + q * 0.275, 0.0), 10)
    # taps on the narrow end, the plug on its chain over the rim
    m.pipe(p, "chrome", [(L - 0.10, -0.62, top + 0.01), (L - 0.10, -0.62, top + 0.17), (L - 0.26, -0.62, top + 0.17), (L - 0.27, -0.62, top + 0.11)], 0.016, 9, 0.04, 5)
    for q in (-1, 1):
        m.pipe(p, "chrome", [(L - 0.10, -0.62, top + 0.09), (L - 0.10, -0.62 + q * 0.10, top + 0.09), (L - 0.10, -0.62 + q * 0.10, top + 0.14)], 0.011, 8, 0.02, 3)
        m.turned(p, "bath", [(0, 0), (0.030, 0), (0.030, 0.018), (0, 0.024)], up(L - 0.10, -0.62 + q * 0.10, top + 0.14), 10)
    m.pipe(p, "chrome", [(0.30, -0.62 - B + 0.06, top - 0.12), (0.30, -0.62 - B - 0.0, top + 0.03), (0.31, -0.62 - B - 0.03, top - 0.05), (0.31, -0.62 - B - 0.01, top - 0.22)], 0.005, 5, 0.03, 4)
    m.turned(p, "rubber", [(0, 0), (0.028, 0), (0.022, 0.03), (0, 0.032)], up(0.31, -0.62 - B - 0.005, top - 0.255), 10)


def tower(m):
    """The big wheel that shut the water off, on its flange and a stub of pipe. Its origin is the middle of the wheel."""
    p = "t_tower"; r = 0.40; y = -0.34
    m.turned(p, RUST, [(0, 0), (0.24, 0), (0.24, 0.03), (0.13, 0.035), (0.13, 0.14), (0.19, 0.145), (0.19, 0.175), (0.085, 0.185), (0.06, 0.26), (0, 0.26)], out(0, 0, 0), 26)
    for i in range(8): a = i * math.tau / 8 + 0.2; m.bolt(p, (0.208 * math.cos(a), -0.030, 0.208 * math.sin(a)), (0, -1, 0), 0.016, RUST); m.bolt(p, (0.162 * math.cos(a), -0.175, 0.162 * math.sin(a)), (0, -1, 0), 0.010, DARK)
    m.turned(p, "digger_steel", [(0, 0.0), (0.024, 0.0), (0.024, 0.20), (0, 0.205)], out(0, -0.24, 0), 12)
    ring(m, p, "valve_blue", (0, y, 0), r, 0.030, None, 40, 12)
    m.turned(p, "valve_blue", [(0, -0.05), (0.065, -0.05), (0.075, -0.03), (0.075, 0.03), (0.065, 0.045), (0, 0.045)], out(0, y, 0), 18)
    for i in range(5):
        a = i * math.tau / 5 + rad(18); c, s = math.cos(a), math.sin(a)
        m.pipe(p, "valve_blue", [(c * 0.05, y, s * 0.05), (c * 0.20, y + 0.030, s * 0.20), (c * (r - 0.01), y, s * (r - 0.01))], [0.030, 0.021, 0.024], 9)
    m.turned(p, "digger_steel", [(0, 0), (0.034, 0), (0.034, 0.022), (0, 0.026)], out(0, y - 0.045, 0), 6)
    m.pipe(p, "digger_steel", [(r * 0.78, y - 0.01, r * 0.62), (r * 0.78, y - 0.13, r * 0.62)], 0.018, 9)


def houses(m):
    """The board from the way in, and on a plank under it the numbers of the houses there were."""
    p = "t_houses"; w, h, z = 1.46, 0.52, 0.30
    m.block(p, "zinc", (0, -0.012, z), (w, 0.024, h), 0.003, 1); picture(m, p, "sign_village", (0, 0, SHEET, SHEET), -w / 2 + 0.004, w / 2 - 0.004, z - h / 2 + 0.004, z + h / 2 - 0.004, -0.0255)
    for x in (-0.62, 0.62):
        for dz in (-0.19, 0.19): m.turned(p, RUST, [(0, 0), (0.012, 0), (0.008, 0.007), (0, 0.009)], out(x, -0.025, z + dz), 7)
    m.block(p, OLD, (0, -0.014, -0.13), (1.50, 0.028, 0.24), 0.005, 1); m.block(p, OLD, (0.0, -0.014, -0.40), (1.18, 0.028, 0.24), 0.005, 1)
    for i in range(7):
        row, k = (0, i) if i < 4 else (1, i - 4)
        x, zz = (-0.54 + k * 0.36, -0.13) if row == 0 else (-0.36 + k * 0.36, -0.40); t = T((x, -0.030, zz)) @ R(rad((2, -3, 0, 4, -2, 6, -1)[i]), 4, "Y")
        ob = m.block(p, "zinc", (0, 0, 0), (0.262, 0.008, 0.172), 0.002, 1); ob.matrix_world = t
        ob = picture(m, p, "sign_base", (i * 146 + 4, 833, i * 146 + 142, 922), -0.129, 0.129, -0.084, 0.084, -0.0045); ob.matrix_world = t


def numbers(m):
    """The plates with the numbers of the orders; n_<i> hangs under the i-th trophy."""
    for i in range(9):
        p = f"n_{i + 1}"; m.block(p, "zinc", (0, -0.006, 0), (0.25, 0.012, 0.178), 0.002, 1)
        picture(m, p, "sign_base", (i * 112 + 2, 752, i * 112 + 110, 827), -0.123, 0.123, -0.087, 0.087, -0.0125)


def things():
    m = Machine()
    rack(m); wall(m); lamps(m); shed(m); birches(m); izba(m); fences(m); barn(m); tub(m); tower(m); houses(m); numbers(m)
    return m.finish()


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = things()
    for i, ob in enumerate(objs): ob.location = (i * 14.0, 0, 0)  # they do not shade each other
    bpy.context.view_layer.update()
    bake_ao(objs, 32, 0.5)
    for ob in objs: ob.location = (0, 0, 0)
    bpy.context.view_layer.update()
    os.makedirs(os.path.dirname(os.path.abspath(sys.argv[1])), exist_ok=True)
    export(sys.argv[1], objs)
    print({o.name: len(o.data.polygons) for o in objs})
