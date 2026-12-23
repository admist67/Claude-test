"""Houses and outbuildings of the village: python houses.py OUT_DIR [name ...]
The front looks to -Y; the origin is the middle of the plan on the ground."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
from kit import place
from fracture import Structure, COURSE, HALF
from parts import *


def izba(name="izba", seed=101, W=5.6, L=7.4, courses=11, veranda=False):
    """Log house: a big room with a stove and a bedroom, an attic, a porch or a glazed veranda."""
    s = Structure(name, seed)
    r, pitch, base = 0.13, 0.232, 0.45
    top = base + courses * pitch + r * 0.35
    sill, head = base + 0.80, base + 1.98
    ww = 0.92
    s.cluster = 0  # footing
    for y in (-L / 2, L / 2): brick_wall(s, place(0, y), W + 0.26, 0.45, 0.25, [], 4.0)
    for x, yaw in ((-W / 2, -90), (W / 2, 90)): brick_wall(s, place(x, 0, 0, yaw), round((L - 0.26) / HALF) * HALF, 0.45, 0.25, [], 4.0)
    front = [(-1.4, ww), (0.0, ww), (1.4, ww)] if W > 5.8 else [(-1.25, ww), (1.25, ww)]
    side = [(-L * 0.27, ww), (L * 0.12, ww)]
    dy = L / 2 - 1.55  # door on the right wall near the back
    cut = lambda ws: [(x - w / 2, x + w / 2, sill, head) for x, w in ws]
    s.cluster = 1; log_wall(s, place(0, -L / 2), W, base, courses, r, pitch, cut(front))
    s.cluster = 2; log_wall(s, place(0, L / 2, 0, 180), W, base, courses, r, pitch, cut([(0.9, ww)]))
    s.cluster = 3; log_wall(s, place(-W / 2, 0, 0, -90), L, base, courses, r, pitch, cut([(-a, w) for a, w in side]), shift=pitch / 2)
    s.cluster = 4; log_wall(s, place(W / 2, 0, 0, 90), L, base, courses, r, pitch, cut(side[:1]) + [(dy - 0.5, dy + 0.5, 0, base + 2.08)], shift=pitch / 2)
    zc, hh = (sill + head) / 2, head - sill
    s.cluster = 5
    for x, w in front: window(s, place(x, -L / 2, zc), w, hh, casing="paint_blue", wall=2 * r)
    s.cluster = 6
    window(s, place(-0.9, L / 2, zc, 180), ww, hh, casing="paint_blue", wall=2 * r)
    for y, w in side: window(s, place(-W / 2, y, zc, -90), w, hh, casing="paint_blue", wall=2 * r)
    window(s, place(W / 2, side[0][0], zc, 90), ww, hh, casing="paint_blue", wall=2 * r)
    door(s, place(W / 2, dy, base + 0.08, 90), 1.0, 2.0, "paint_blue", opened=70, depth=0.2)
    # floor
    s.cluster, s.inside = 7, True
    ix, iy = W / 2 - r, L / 2 - r
    for i in range(4): s.timber("wood_old", (0, -iy + 0.5 + i * (2 * iy - 1.0) / 3, base - 0.045), (2 * ix + 0.1, 0.12, 0.12), pieces=3)
    planks(s, -ix, ix, -iy, iy, base + 0.032, along="y", step=0.24, length=1.8, surface="floor")
    # rooms: stove in the middle, boarded partition on both sides of it
    f = base + 0.05; ceil = top - 0.02
    s.cluster = 8
    sx, sy = -0.55, 0.35
    stove(s, place(sx, sy), f, ceil, w=9, d=1.2, courses=21)
    H = ceil - f - 0.02
    boards(s, place((-ix + sx - 0.6) / 2, 0.55, f), ix + sx - 0.62, H, surface="wallpaper", step=0.2)
    x0, x1 = sx + 0.6, ix
    boards(s, place((x0 + x1) / 2, 0.55, f), x1 - x0 - 0.02, H, surface="wallpaper", step=0.2, holes=[(-0.95, -0.1, -1, 1.98)])
    for x in (x0 + (x1 - x0) / 2 - 0.99, x0 + (x1 - x0) / 2 - 0.06): s.timber("paint_white", (x, 0.55, f + 1.0), (0.05, 0.1, 2.0), pieces=1)
    s.cluster = 9
    table(s, place(-ix + 0.75, -iy + 1.0, f, 90)); bench(s, place(-ix + 0.2, -iy + 1.0, f, 90), 1.5); stool(s, place(-ix + 1.35, -iy + 0.8, f, 15), back=True); stool(s, place(-ix + 0.8, -iy + 1.95, f, -20))
    cupboard(s, place(ix - 0.26, -iy + 2.55, f, -90), 0.95, 0.4, 1.85, glass=True)
    bed(s, place(ix - 0.6, -iy + 1.12, f)); bed(s, place(-ix + 0.6, iy - 1.1, f, 180))
    s.timber("wood_old", (-ix + 1.75, iy - 0.3, f + 0.25), (0.85, 0.45, 0.48), pieces=3)  # chest
    lamp(s, place(0.9, -1.4, ceil + 0.13), 0.6)
    # ceiling
    s.cluster = 10
    for q in (-1, 1): s.timber("wood_old", (0, q * (L / 2 - 0.02), top + 0.03), (W + 0.1, 0.14, 0.17), pieces=5)
    for i in range(4):  # closes the gap over the side walls, between the beams
        for q in (-1, 1): s.timber("wood_old", (q * W / 2, -L / 2 + 0.35 + (i + 0.5) * (L - 0.7) / 4, top + 0.05), (0.12, (L - 0.7) / 4 - 0.14, 0.14), pieces=2)
    for i in range(5):
        y = -L / 2 + 0.35 + i * (L - 0.7) / 4
        s.timber("wood_old", (0, y, top + 0.045), (W + 0.7, 0.13, 0.13), pieces=5)
    hole = (sx - 0.3, sx + 0.3, sy - 0.3, sy + 0.3)
    planks(s, -W / 2, W / 2, -L / 2, L / 2, top + 0.125, along="y", step=0.24, length=1.5, holes=[hole])
    chimney(s, place(sx, sy), f + 21 * COURSE, top + 3.1)
    s.inside = False
    side_of = W / 2
    gone = {(5, 0), (4, 1)} if not veranda else set()
    gable_roof(s, rot(90, "Z"), L, W, top + 0.14, 2.1, over=0.42, cols=8, trusses=6, gable="wood_old" if not veranda else "paint_blue", trim="paint_blue", attic=(-1, 0.6, 0.55, 0.62), battens=5)
    s.inside = False
    if not veranda:  # open porch
        s.cluster = 11
        px, w = W / 2 + r + 0.62, 1.5
        planks(s, W / 2 + r + 0.02, W / 2 + r + 1.22, dy - w / 2, dy + w / 2, base, along="x", length=1.3)
        for y in (dy - w / 2 + 0.07, dy + w / 2 - 0.07):
            s.timber("wood_old", (W / 2 + r + 1.15, y, 1.4), (0.09, 0.09, 2.8), pieces=3)
            s.timber("wood_old", (W / 2 + r + 0.62, y, 0.21), (1.2, 0.07, 0.42), pieces=2)
        s.timber("wood_old", (W / 2 + r + 0.62, dy + w / 2 - 0.05, base + 0.85), (1.1, 0.045, 0.08), pieces=2)
        for i in range(5): s.timber("paint_blue", (W / 2 + r + 0.16 + i * 0.2, dy + w / 2 - 0.05, base + 0.42), (0.06, 0.025, 0.8), pieces=1)
        steps(s, place(W / 2 + r + 1.22, dy, base + 0.015, 90), 3, 0.15, 0.28, 1.2)
        rm = place(W / 2 + r + 0.62, dy, 0, 90)
        shed_roof(s, rm, 1.7, 1.24, 2.72, 2.98, over=0.12, cover="slate", cols=2, battens=3, trusses=3, cluster=(12, 12))
    else:  # glazed veranda along the right wall
        s.cluster = 11
        vw, vl = 1.9, 3.6; vx = W / 2 + r; vy = dy - 0.6
        planks(s, vx + 0.01, vx + vw, vy - vl / 2, vy + vl / 2, base, along="y", length=1.7)
        for x in (vx + 0.12, vx + vw - 0.08):
            s.timber("wood_old", (x, vy, base - 0.08), (0.12, vl, 0.12), pieces=4)
            for y in (vy - vl / 2 + 0.12, vy, vy + vl / 2 - 0.12): s.masonry(place(x, y), -HALF, 0, 2, 5, 0.25, 3.0, inside="brick")
        for x, y in ((vx + vw - 0.05, vy - vl / 2 + 0.05), (vx + vw - 0.05, vy + vl / 2 - 0.05), (vx + vw - 0.05, vy - 0.6), (vx + vw - 0.05, vy + 0.6), (vx + 0.06, vy - vl / 2 + 0.05), (vx + 0.06, vy + vl / 2 - 0.05)):
            s.timber("paint_white", (x, y, base + 1.16), (0.09, 0.09, 2.3), pieces=3)
        for y0, y1 in ((vy - vl / 2 + 0.1, vy - 0.65), (vy - 0.55, vy + 0.55), (vy + 0.65, vy + vl / 2 - 0.1)):
            l = y1 - y0; mm = place(vx + vw - 0.05, (y0 + y1) / 2, 0, 90)
            boards(s, mm @ T4((0, 0, base + 0.03)), l, 0.85, surface="paint_blue", step=0.13, pieces=1)
            window(s, mm @ T4((0, 0, base + 0.9 + 0.68)), l, 1.36, wall=0.05, sill=None, depth=0.07)
        boards(s, place(vx + vw / 2, vy + vl / 2 - 0.05, base + 0.03, 180), vw - 0.22, 0.85, surface="paint_blue", step=0.13, pieces=1)
        window(s, place(vx + vw / 2, vy + vl / 2 - 0.05, base + 1.58, 180), vw - 0.22, 1.36, wall=0.05, sill=None, depth=0.07)
        door(s, place(vx + vw / 2 + 0.02, vy - vl / 2 + 0.05, base + 0.02), 1.0, 2.05, "paint_blue", opened=100)
        for q in (-1, 1): boards(s, place(vx + vw / 2 + 0.02 + q * 0.66, vy - vl / 2 + 0.05, base + 0.02), 0.3, 2.25, surface="paint_blue", step=0.15)
        s.timber("paint_white", (vx + vw - 0.05, vy, base + 2.35), (0.1, vl, 0.1), pieces=4)
        for y in (vy - vl / 2 + 0.05, vy + vl / 2 - 0.05): s.timber("paint_white", (vx + vw / 2, y, base + 2.35), (vw - 0.2, 0.08, 0.1), pieces=2)
        steps(s, place(vx + vw / 2 + 0.02, vy - vl / 2, base + 0.015), 3, 0.15, 0.28, 1.2)
        shed_roof(s, place(vx + vw / 2 - 0.02, vy, 0, 90), vl, vw, base + 2.38, base + 2.62, over=0.16, cover="rust", cols=4, battens=3, trusses=4, cluster=(12, 12))
    return s


def cottage(name="cottage", seed=201):
    """One-storey brick house: hall, kitchen with a stove, two rooms, papered walls."""
    s = Structure(name, seed)
    L, W, H, T = 64 * HALF, 50 * HALF, 36 * COURSE, 0.25  # 8.32 x 6.5 x 2.7
    f0 = 5; Z = f0 * COURSE  # footing
    s.cluster = 0
    for y, yaw in ((-W / 2 + T / 2, 0), (W / 2 - T / 2, 180)): brick_wall(s, place(0, y, 0, yaw), L, Z, 0.3, [], 4.0, outside="plaster", inside="brick")
    inner = 46 * HALF
    for x, yaw in ((-L / 2 + T / 2, -90), (L / 2 - T / 2, 90)): brick_wall(s, place(x, 0, 0, yaw), inner, Z, 0.3, [], 4.0, outside="plaster", inside="brick")
    win = lambda c, n=9: (c, n, 11, 18)
    kw = dict(density=4.6, outside="brick_white", inside="wallpaper", z0=f0)
    fr = [win(6), (28, 8, 0, 28), win(49)]; bk = [win(8), win(47)]; lf = [win(8), win(29)]; rt = [win(20)]
    s.cluster = 1; brick_wall(s, place(0, -W / 2 + T / 2), L, H, T, fr, **kw)
    s.cluster = 2; brick_wall(s, place(0, W / 2 - T / 2, 0, 180), L, H, T, bk, **kw)
    s.cluster = 3; brick_wall(s, place(-L / 2 + T / 2, 0, 0, -90), inner, H, T, lf, **kw)
    s.cluster = 4; brick_wall(s, place(L / 2 - T / 2, 0, 0, 90), inner, H, T, rt, **kw)
    s.cluster = 5
    zc = Z + (11 + 9) * COURSE; hh = 18 * COURSE - 0.02
    def put(m, length, hole):
        c, n, _, _ = hole; x = (c + n / 2) * HALF - length / 2
        window(s, m @ T4((x, 0, zc)), n * HALF - 0.02, hh, wall=T, sill="paint_white")
        s.concrete((x, -T / 2 - 0.012, Z + 30.2 * COURSE), (n * HALF + 0.36, 0.04, 0.16), m, pieces=2, joint=0.8)
    for h in (fr[0], fr[2]): put(place(0, -W / 2 + T / 2), L, h)
    for h in bk: put(place(0, W / 2 - T / 2, 0, 180), L, h)
    for h in lf: put(place(-L / 2 + T / 2, 0, 0, -90), inner, h)
    for h in rt: put(place(L / 2 - T / 2, 0, 0, 90), inner, h)
    dx = (28 + 4) * HALF - L / 2
    door(s, place(dx, -W / 2 + 0.12, Z), 8 * HALF - 0.01, 28 * COURSE - 0.01, "paint_red", opened=75)
    # porch with two posts
    s.cluster = 6
    s.concrete((dx, -W / 2 - 0.62, Z / 2 - 0.02), (2.0, 1.2, Z - 0.03), pieces=6)
    s.concrete((dx, -W / 2 - 1.37, 0.085), (1.6, 0.3, 0.17), pieces=3)
    for q in (-1, 1): s.timber("paint_white", (dx + q * 0.9, -W / 2 - 1.08, Z + 1.18), (0.1, 0.1, 2.38), pieces=3)
    s.timber("paint_white", (dx, -W / 2 - 1.08, Z + 2.42), (2.1, 0.1, 0.12), pieces=3)
    shed_roof(s, place(dx, -W / 2 - 0.6, 0), 2.1, 1.1, Z + 2.42, Z + 2.62, over=0.12, cover="slate", cols=2, battens=3, trusses=3, cluster=(6, 6))
    # inside
    s.inside = True; s.cluster = 7
    ix, iy = L / 2 - T, W / 2 - T
    for i in range(5): s.timber("wood_old", (-ix + 0.4 + i * (2 * ix - 0.8) / 4, 0, Z - 0.09), (0.12, 2 * iy + 0.04, 0.12), pieces=3)
    planks(s, -ix, ix, -iy, iy, Z - 0.012, along="x", step=0.25, length=1.9, surface="floor")
    f = Z + 0.005; hi = H - 0.015
    s.cluster = 8
    px = 0.75  # wall between the halves
    brick_wall(s, place(px, 0, f, 90), 46 * HALF - 0.0, 35 * COURSE, 0.12, [(16, 8, 0, 27), (36, 7, 0, 27)], 4.0, outside="wallpaper", inside="plaster_white")
    boards(s, place((-ix + px - 0.07) / 2, 0.45, f), px - 0.07 + ix - 0.02, hi, surface="wallpaper", step=0.21, holes=[(1.0, 1.9, -1, 2.0)])
    s.cluster = 9
    stove(s, place(px + 0.75, 1.3, 0, 0), f, H, w=8, d=1.1, courses=20)
    table(s, place(ix - 0.55, -0.4, f, 90)); stool(s, place(ix - 1.15, -0.5, f, 90), back=True); stool(s, place(ix - 0.6, 0.55, f), back=True)
    cupboard(s, place(ix - 0.7, iy - 0.24, f), 1.1, 0.42, 1.9, "paint_white", glass=True)
    bed(s, place(-ix + 0.6, -iy + 1.15, f)); bed(s, place(-ix + 0.6, iy - 1.1, f, 180)); cupboard(s, place(-0.35, iy - 0.28, f), 1.2, 0.5, 2.0)
    table(s, place(-1.5, -iy + 0.55, f), 1.1, 0.6); stool(s, place(-1.4, -iy + 1.2, f, 190), back=True)
    for x, y in ((-2, -1.4), (-2, 1.6), (2.3, -0.6)): lamp(s, place(x, y, Z + H + 0.14), 0.58)
    s.cluster = 10
    zt = Z + H
    for i in range(7): s.timber("wood_old", (-L / 2 + 0.35 + i * (L - 0.7) / 6, 0, zt + 0.075), (0.13, W + 0.5, 0.15), pieces=5)
    for q in (-1, 1): s.timber("wood_old", (q * (L / 2 - 0.09), 0, zt + 0.075), (0.16, W - 0.05, 0.148), pieces=5)
    for i in range(6):
        for q in (-1, 1): s.timber("wood_old", (-L / 2 + 0.35 + (i + 0.5) * (L - 0.7) / 6, q * (W / 2 - 0.1), zt + 0.075), ((L - 0.7) / 6 - 0.14, 0.14, 0.148), pieces=2)
    c = (px + 0.75 - 0.3, px + 0.75 + 0.3, 1.0, 1.6)
    planks(s, -L / 2, L / 2, -W / 2, W / 2, zt + 0.165, along="x", step=0.26, length=1.6, holes=[c])
    chimney(s, place(px + 0.75, 1.3), f + 20 * COURSE, zt + 2.75, outside="brick")
    s.inside = False
    gable_roof(s, Matrix.Identity(4), L, W, zt + 0.18, 2.0, over=0.4, cols=9, trusses=7, trim="paint_white", attic=(-1, 0.6, 0.5, 0.6))
    return s


def two_storey(name="two_storey", seed=301):
    """Village office: two brick floors, concrete slabs with rebar, a stair, rooms on both sides."""
    s = Structure(name, seed)
    L, W, T = 72 * HALF, 58 * HALF, 0.38  # 9.36 x 7.54
    F = 38 * COURSE; slab = 0.2; Z = 0.45
    inner = W - 2 * T
    s.cluster = 0
    for y in (-W / 2 + T / 2, W / 2 - T / 2):
        for i in range(3): s.concrete((-L / 3 + i * L / 3, y, Z / 2), (L / 3 - 0.004, T + 0.08, Z), pieces=4)
    for x in (-L / 2 + T / 2, 0, L / 2 - T / 2):
        for i in range(2): s.concrete((x, (i - 0.5) * inner / 2 + 0.0, Z / 2), (T + (0.08 if x else 0), inner / 2 - 0.044, Z), pieces=3)
    win = lambda c: (c, 9, 11, 19)
    side = round(inner / HALF)
    fr = [[win(6), win(20), (32, 9, 0, 29), win(44), win(57)], [win(6), win(20), (32, 9, 0, 29), win(44), win(57)]]
    bk = [[win(8), win(31), win(55)], [win(8), win(31), win(55)]]
    lf = [[win(9), win(32)]] * 2; rt = [[win(20)], [win(9), win(32)]]
    rooms = [("plaster", "wallpaper"), ("plaster_white", "wallpaper_blue")]
    floors = [Z, Z + F + slab]
    for n, z in enumerate(floors):
        kw = dict(density=3.3, inside=rooms[n][1], wide=14, tall=15)
        s.cluster = 1 + n * 5; brick_wall(s, place(0, -W / 2 + T / 2, z), L, F, T, fr[n], **kw)
        s.cluster = 2 + n * 5; brick_wall(s, place(0, W / 2 - T / 2, z, 180), L, F, T, bk[n], **kw)
        s.cluster = 3 + n * 5; brick_wall(s, place(-L / 2 + T / 2, 0, z, -90), side * HALF, F, T, lf[n], **kw)
        s.cluster = 4 + n * 5; brick_wall(s, place(L / 2 - T / 2, 0, z, 90), side * HALF, F, T, rt[n], **kw)
        s.cluster = 5 + n * 5
        zc = z + 20.5 * COURSE; hh = 19 * COURSE - 0.02
        for m, length, holes in ((place(0, -W / 2 + T / 2), L, fr[n]), (place(0, W / 2 - T / 2, 0, 180), L, bk[n]), (place(-L / 2 + T / 2, 0, 0, -90), side * HALF, lf[n]), (place(L / 2 - T / 2, 0, 0, 90), side * HALF, rt[n])):
            for h in holes:
                x = (h[0] + h[1] / 2) * HALF - length / 2
                s.concrete((x, -T / 2 - 0.012, z + (h[2] + h[3] + 1.0) * COURSE), (h[1] * HALF + 0.3, 0.05, 0.15), m, pieces=2, joint=0.8)
                if h[2]: window(s, m @ T4((x, 0, zc)), h[1] * HALF - 0.02, hh, wall=T, sill="paint_white", glass=0.8)
        # bearing wall in the middle, along Y
        s.inside = True
        holes = [(10, 8, 0, 28)] if n == 0 else [(10, 8, 0, 28), (36, 8, 0, 28)]
        brick_wall(s, place(0, 0, z, 90), side * HALF, F, 0.25, holes, 3.3, outside=rooms[n][1], inside=rooms[n][0], wide=14, tall=15)
        s.inside = False
    dx = (32 + 4.5) * HALF - L / 2
    door(s, place(dx, -W / 2 + 0.14, Z), 9 * HALF - 0.02, 29 * COURSE - 0.02, "paint_blue", opened=80)
    door(s, place(dx, -W / 2 + 0.14, floors[1]), 9 * HALF - 0.02, 29 * COURSE - 0.02, "paint_white", opened=35)
    # slabs: ground floor of planks, two concrete decks; an opening for the stair on the right
    span = L / 2 - 0.06
    s.inside = True; s.cluster = 11
    nb = 6; bw = (W - 0.12) / nb
    for q in (-1, 1): planks(s, *( (-L / 2 + T, -0.125) if q < 0 else (0.125, L / 2 - T)), -inner / 2, inner / 2, Z - 0.02, along="x", step=0.3, length=1.4, surface="floor")
    for q in (-1, 1):
        for i in range(4): s.timber("wood_old", (q * (L / 4 - 0.02), -inner / 2 + 0.6 + i * (inner - 1.2) / 3, Z - 0.1), (L / 2 - T - 0.13, 0.12, 0.12), pieces=2)
    s.inside = False
    stair = (0.125, 0.125 + 3.35, inner / 2 - 1.12, inner / 2)
    for n, z in enumerate((Z + F, floors[1] + F)):
        s.cluster = 12 + n
        for q in (-1, 1):
            for i in range(nb):
                y = -W / 2 + 0.06 + (i + 0.5) * bw
                x0, x1 = (-L / 2 + 0.06, -0.002) if q < 0 else (0.002, L / 2 - 0.06)
                if n == 0 and q > 0 and i == nb - 1: x0 = stair[1]
                s.concrete(((x0 + x1) / 2, y, z + slab / 2), (x1 - x0, bw - 0.004, slab), pieces=max(3, round((x1 - x0) * 1.15)), bars=[((x0 + 0.03, y + d, z + 0.05), (x1 - 0.03, y + d, z + 0.05)) for d in (-0.45, -0.15, 0.15, 0.45)])
    s.cluster = 12  # the wall goes on past the opening for the stair
    s.concrete(((0.002 + stair[1]) / 2, W / 2 - T / 2 - 0.02, Z + F + slab / 2), (stair[1] - 0.006, T - 0.06, slab), pieces=5)
    # stair up along the back wall
    s.inside = True; s.cluster = 14
    n = 16; rise = (F + slab) / n; run = 0.24
    ys = inner / 2 - 0.55
    ang = math.atan2(rise, run); ln = n * run / math.cos(ang)
    for q in (-1, 1):
        mm = T4((stair[1] - 0.02, ys + q * 0.42, Z + 0.0)) @ rot(180, "Z") @ Matrix.Rotation(-ang, 4, "Y")
        s.timber("wood_old", (ln / 2 - 0.05, 0, -0.02), (ln - 0.1, 0.06, 0.2), mm, pieces=5)
    for i in range(n - 1): s.timber("wood_old", (stair[1] - 0.12 - i * run, ys, Z + (i + 1) * rise - 0.02), (run + 0.05, 0.95, 0.04), pieces=2)
    for i in range(0, n, 3): s.timber("paint_white", (stair[1] - 0.12 - i * run, ys - 0.46, Z + i * rise + 0.55), (0.05, 0.05, 0.95), pieces=1)
    # furniture
    f = Z; s.cluster = 15
    table(s, place(-L / 2 + 1.3, -inner / 2 + 0.9, f), 1.4, 0.7); stool(s, place(-L / 2 + 1.3, -inner / 2 + 1.55, f, 180), back=True)
    cupboard(s, place(-L / 2 + T + 0.7, inner / 2 - 0.27, f), 1.2, 0.45, 2.0, glass=True); cupboard(s, place(-1.4, inner / 2 - 0.27, f), 1.0, 0.45, 2.0)
    table(s, place(-1.2, -0.6, f, 90), 1.6, 0.8); bench(s, place(-1.85, -0.6, f, 90)); bench(s, place(L / 2 - T - 0.25, -0.4, f, 90), 1.7)
    table(s, place(2.6, -inner / 2 + 0.6, f), 1.3, 0.65)
    boards(s, place(-(L / 2 - T + 0.125) / 2, 0.9, f), L / 2 - T - 0.14, F - 0.02, surface="plaster_white", step=0.24, holes=[(0.6, 1.5, -1, 2.0)])
    f = floors[1]; s.cluster = 16
    bed(s, place(-L / 2 + T + 0.6, -inner / 2 + 1.1, f)); cupboard(s, place(-0.9, inner / 2 - 0.27, f), 1.1, 0.45, 1.9); table(s, place(-L / 2 + 1.5, inner / 2 - 0.7, f), 1.2, 0.7); stool(s, place(-L / 2 + 1.5, inner / 2 - 1.3, f), back=True)
    table(s, place(3.1, -inner / 2 + 0.6, f), 1.4, 0.7); stool(s, place(3.0, -inner / 2 + 1.25, f, 170), back=True); cupboard(s, place(L / 2 - T - 0.27, 0.9, f, -90), 1.0, 0.45, 1.9, glass=True)
    boards(s, place(-(L / 2 - T + 0.125) / 2, 0.6, f), L / 2 - T - 0.14, F - 0.02, surface="wallpaper_blue", step=0.24, holes=[(0.6, 1.5, -1, 2.0)])
    for z in (Z + F, floors[1] + F):
        for x in (-2.3, 2.3): lamp(s, place(x, -1.2, z), 0.5)
    s.inside = False
    # balcony over the entrance, steps under it
    s.cluster = 17
    s.concrete((dx, -W / 2 - 0.5, floors[1] - slab / 2), (2.3, 1.1, 0.16), pieces=6, bars=[((dx + d, -W / 2 + 0.03, floors[1] - 0.13), (dx + d, -W / 2 - 1.0, floors[1] - 0.13)) for d in (-0.9, -0.3, 0.3, 0.9)])
    rail = lambda c, z: s.solid("metal", lambda k: k.box("rust", c, z), 2, 0.4)
    bx, by, bz = 1.1, -W / 2 - 1.0, floors[1] - 0.02
    rail((dx, by, bz + 0.98), (2.2, 0.04, 0.04))
    for q in (-1, 1): rail((dx + q * bx, by + 0.49, bz + 0.98), (0.04, 0.94, 0.04))
    for i in range(12): s.solid("metal", lambda k: k.box("rust", (dx - bx + i * 0.2, by, bz + 0.48), (0.022, 0.022, 0.97)), 1, 0.8)
    for q in (-1, 1):
        for i in range(1, 5): s.solid("metal", lambda k: k.box("rust", (dx + q * bx, by + i * 0.2, bz + 0.48), (0.022, 0.022, 0.97)), 1, 0.8)
    for i in range(3): s.concrete((dx, -W / 2 - 0.26 - 0.33 * i - 0.17, (Z - i * 0.15) / 2 - 0.01), (2.2, 0.33, Z - i * 0.15 - 0.02), pieces=3)
    gable_roof(s, Matrix.Identity(4), L, W, floors[1] + F + slab + 0.02, 2.1, over=0.4, cols=10, trusses=8, trim="paint_white", attic=(1, 0.7, 0.55, 0.65), sheet="metal", cover="rust", rows=2)
    return s


def barn(name="barn", seed=401):
    """Tall timber barn: posts, board cladding, rusty iron roof, a gate that stands open, hay inside."""
    s = Structure(name, seed)
    L, W, H = 8.4, 5.6, 3.0
    s.cluster = 0
    xs = [-L / 2 + i * L / 4 for i in range(5)]
    for x in xs:
        for y in (-W / 2, W / 2): s.timber("wood_old", (x, y, H / 2 - 0.1), (0.17, 0.17, H + 0.2), pieces=4)
    for y in (-1.3, 1.3):
        for x in (xs[0], xs[-1]): s.timber("wood_old", (x, y, H / 2 - 0.1), (0.15, 0.15, H + 0.2), pieces=4)
    for z in (0.35, 1.7, H - 0.09):
        for y in (-W / 2 - 0.02, W / 2 + 0.02):
            if z < 2 and y < 0:
                for x, l in ((-L / 2 + 1.4, 2.8), (L / 2 - 1.4, 2.8)): s.timber("wood_old", (x, y, z), (l, 0.09, 0.13), pieces=3)
            else: s.timber("wood_old", (0, y, z), (L + 0.1, 0.09, 0.13), pieces=7)
        for x in (-L / 2 - 0.02, L / 2 + 0.02): s.timber("wood_old", (x, 0, z), (0.09, W, 0.13), pieces=5)
    s.cluster = 1
    boards(s, place(0, -W / 2 - 0.085), L + 0.2, H, step=0.21, holes=[(-1.35, 1.35, -1, 2.62)], z=0.02)
    s.cluster = 2; boards(s, place(0, W / 2 + 0.085, 0, 180), L + 0.2, H, step=0.21, z=0.02)
    s.cluster = 3
    for x, yaw in ((-L / 2 - 0.085, -90), (L / 2 + 0.085, 90)): boards(s, place(x, 0, 0, yaw), W + 0.1, H, step=0.21, z=0.02)
    s.cluster = 4
    for q, a in ((-1, -105), (1, 28)):  # gate leaves
        g = place(q * 1.33, -W / 2 - 0.06, 0.05) @ rot(a * 1.0 if q < 0 else a, "Z")
        for i in range(6): s.timber("paint_green", (-q * (0.12 + i * 0.215), 0, 1.24), (0.21, 0.028, 2.45), g, pieces=3)
        for z in (0.35, 2.1): s.timber("wood_old", (-q * 0.66, 0.03, z), (1.28, 0.035, 0.13), g, pieces=3)
        aa = math.degrees(math.atan2(1.62, 1.1))
        s.timber("wood_old", (0, 0, 0), (1.85, 0.032, 0.12), g @ T4((-q * 0.66, 0.031, 1.22)) @ rot(q * aa * 1.0, "Y"), pieces=3)
    # hay, a loft and tools
    s.inside = True; s.cluster = 5
    for x, y, z in ((-3.3, 1.9, 0), (-3.3, 0.85, 0), (-2.0, 1.9, 0), (-3.25, 1.4, 0.5), (-2.1, 1.75, 0.5), (-0.7, 2.0, 0), (3.2, 1.9, 0)):
        s.solid("wood", lambda k: k.box("hay", (x, y, z + 0.25), (1.2, 0.9, 0.49), jitter=0.03), 3, 0.25, joint=0.4)
    for x in (xs[3], xs[4] - 0.1): s.timber("wood_old", (x, 0, 2.2), (0.12, W, 0.14), pieces=4)
    planks(s, xs[3] - 0.1, xs[4] - 0.02, -W / 2 + 0.1, W / 2 - 0.1, 2.29, along="y", step=0.25, length=2.0)
    table(s, place(3.4, -1.5, 0, 90), 1.7, 0.7, 0.85)
    s.solid("wood", lambda k: k.box("cloth", (2.0, 2.1, 0.32), (0.55, 0.45, 0.62), jitter=0.05), 1, 0.8); s.solid("wood", lambda k: k.box("cloth", (1.35, 2.05, 0.3), (0.5, 0.5, 0.58), jitter=0.05), 1, 0.8)
    s.cluster = 6
    for x in xs: s.timber("wood_old", (x, 0, H + 0.06), (0.14, W + 0.35, 0.15), pieces=5)
    s.inside = False
    gable_roof(s, Matrix.Identity(4), L, W, H + 0.13, 2.0, over=0.35, cols=9, trusses=5, sheet="metal", cover="rust", battens=5, boards=0.21)
    return s


def shed(name="shed", seed=501):
    """Small shed with one slope and a crooked door."""
    s = Structure(name, seed)
    L, W, F, B = 3.0, 2.4, 2.35, 1.95
    for x in (-L / 2, L / 2):
        s.timber("wood_old", (x, -W / 2, F / 2 - 0.1), (0.11, 0.11, F + 0.2), pieces=3); s.timber("wood_old", (x, W / 2, B / 2 - 0.1), (0.11, 0.11, B + 0.2), pieces=3)
    for z in (0.3, 1.75):
        s.timber("wood_old", (0, W / 2, z), (L - 0.12, 0.07, 0.1), pieces=3)
        for x in (-L / 2, L / 2): s.timber("wood_old", (x, 0, z), (0.07, W - 0.12, 0.1), pieces=2)
    s.timber("wood_old", (0, -W / 2, F - 0.05), (L + 0.1, 0.1, 0.1), pieces=3); s.timber("wood_old", (0, W / 2, B - 0.05), (L + 0.1, 0.1, 0.1), pieces=3)
    s.timber("wood_old", (0.62, -W / 2, 0.98), (0.08, 0.08, 2.0), pieces=2); s.timber("wood_old", (-0.3, -W / 2, 0.98), (0.08, 0.08, 2.0), pieces=2)
    boards(s, place(0, -W / 2 - 0.065), L + 0.1, F, holes=[(-0.26, 0.58, -1, 2.0)], step=0.19, z=0.02); boards(s, place(0, W / 2 + 0.065, 0, 180), L + 0.1, B, step=0.19, z=0.02, pieces=2)
    s.cluster = 1
    for q, yaw in ((-1, -90), (1, 90)):
        n = 12
        for i in range(n):
            y = -W / 2 + (i + 0.5) * W / n; h = F + (B - F) * (y + W / 2) / W
            s.timber("wood_old", (q * (L / 2 + 0.065), y, h / 2 + 0.02), (0.026, W / n - 0.005, h), pieces=2, joint=0.75)
    g = place(-0.26, -W / 2 - 0.05, 0.03) @ rot(-38, "Z")
    for i in range(4): s.timber("paint_green", (0.10 + i * 0.205, 0, 0.98), (0.2, 0.026, 1.93), g, pieces=2, joint=0.7)
    for z in (0.35, 1.6): s.timber("wood_old", (0.41, 0.03, z), (0.8, 0.03, 0.1), g, pieces=2)
    s.inside = True
    planks(s, -L / 2 + 0.06, L / 2 - 0.06, W / 2 - 0.45, W / 2 - 0.05, 1.05, along="x", length=1.2)
    for x in (-1.2, 1.2): s.timber("wood_old", (x, W / 2 - 0.25, 0.51), (0.06, 0.4, 1.02), pieces=2)
    s.inside = False
    shed_roof(s, Matrix.Identity(4), L, W, F, B, cover="rust", cols=4, battens=4, trusses=4)
    return s


def outhouse(name="outhouse", seed=521):
    s = Structure(name, seed)
    L, W, F, B = 1.05, 1.15, 2.15, 1.9
    for x in (-1, 1):
        s.timber("wood_old", (x * (L / 2 - 0.04), -W / 2 + 0.04, F / 2), (0.07, 0.07, F), pieces=2); s.timber("wood_old", (x * (L / 2 - 0.04), W / 2 - 0.04, B / 2), (0.07, 0.07, B), pieces=2)
    for z in (0.12, 1.75):
        s.timber("wood_old", (0, W / 2 - 0.04, z), (L - 0.16, 0.06, 0.08), pieces=1); s.timber("wood_old", (0, -W / 2 + 0.04, z if z < 1 else 2.05), (L - 0.16, 0.06, 0.08), pieces=1)
        for x in (-1, 1): s.timber("wood_old", (x * (L / 2 - 0.04), 0, z), (0.06, W - 0.16, 0.08), pieces=1)
    boards(s, place(0, W / 2 + 0.012, 0, 180), L, B, step=0.18, z=0.01, surface="wood_old")
    n = 6
    for q in (-1, 1):
        for i in range(n):
            y = -W / 2 + (i + 0.5) * W / n; h = F + (B - F) * (y + W / 2) / W
            s.timber("wood_old", (q * (L / 2 + 0.013), y, h / 2 + 0.01), (0.024, W / n - 0.005, h), pieces=2, joint=0.75)
    g = place(-L / 2 + 0.05, -W / 2 - 0.01, 0.06) @ rot(-24, "Z")
    for i in range(5): s.timber("paint_green", (0.1 + i * 0.19, 0, 0.98), (0.186, 0.024, 1.9 if i != 2 else 1.9), g, pieces=1, joint=0.7)
    for z in (0.35, 1.55): s.timber("wood_old", (0.48, 0.028, z), (0.9, 0.028, 0.09), g, pieces=1)
    planks(s, -L / 2 + 0.05, L / 2 - 0.05, -W / 2 + 0.05, W / 2 - 0.05, 0.18, along="x", length=1.2, step=0.22)
    s.timber("wood_old", (0, W / 2 - 0.3, 0.55), (L - 0.12, 0.5, 0.04), pieces=2); s.timber("wood_old", (0, W / 2 - 0.55, 0.36), (L - 0.12, 0.028, 0.34), pieces=2)
    shed_roof(s, Matrix.Identity(4), L, W, F, B, over=0.14, cover="rust", cols=2, battens=3, trusses=3, cluster=(0, 0))
    return s


def banya(name="banya", seed=541):
    """Bath house: small, dark, of logs, with an iron stove pipe."""
    s = Structure(name, seed)
    W, L, r, pitch, base, courses = 4.2, 3.4, 0.115, 0.205, 0.2, 10
    top = base + courses * pitch + r * 0.4
    s.cluster = 0
    for x in (-W / 2, 0, W / 2):
        for y in (-L / 2, L / 2): s.concrete((x, y, 0.08), (0.36, 0.36, 0.24), pieces=2)
    win = [(1.15 - 0.28, 1.15 + 0.28, base + 0.85, base + 1.4)]
    log_wall(s, place(0, -L / 2), W, base, courses, r, pitch, [(-1.1, -0.28, 0, base + 1.75)] + win, over=0.22)
    log_wall(s, place(0, L / 2, 0, 180), W, base, courses, r, pitch, [], over=0.22)
    s.cluster = 1
    log_wall(s, place(-W / 2, 0, 0, -90), L, base, courses, r, pitch, [], over=0.22, shift=pitch / 2)
    log_wall(s, place(W / 2, 0, 0, 90), L, base, courses, r, pitch, [(-0.25, 0.25, base + 0.9, base + 1.35)], over=0.22, shift=pitch / 2)
    window(s, place(1.15, -L / 2, base + 1.125), 0.56, 0.55, wall=2 * r, casing=None, bar=False)
    window(s, place(W / 2, 0, base + 1.125, 90), 0.5, 0.45, wall=2 * r, bar=False)
    door(s, place(-0.69, -L / 2, base + 0.06), 0.82, 1.7, "wood_old", opened=60, frame="wood_old", depth=0.18)
    s.inside = True; s.cluster = 2
    ix, iy = W / 2 - r, L / 2 - r
    planks(s, -ix, ix, -iy, iy, base + 0.04, along="x", step=0.25, length=1.6)
    for y in (-0.9, 0.9): s.timber("wood_old", (0, y, base - 0.04), (2 * ix, 0.12, 0.12), pieces=3)
    boards(s, place(0.35, 0, base + 0.06, 90), 2 * iy - 0.04, top - base - 0.1, step=0.2, holes=[(-1.2, -0.4, -1, 1.7)])
    for i, (y, z) in enumerate(((iy - 0.35, 1.05), (iy - 0.95, 0.55))):
        planks(s, 0.42, ix, y - 0.3, y + 0.3, base + z, along="x", step=0.15, length=1.8)
        for x in (0.5, ix - 0.06): s.timber("wood_old", (x, y, base + 0.05 + (z - 0.07) / 2), (0.07, 0.5, z - 0.08), pieces=1)
    s.solid("metal", lambda k: k.lathe("steel_dark", [(0, base + 0.06), (0.27, base + 0.06), (0.27, base + 0.95), (0, base + 0.95)], 14, (ix - 0.45, -iy + 0.45, 0)), 2, 0.08)
    s.solid("metal", lambda k: k.lathe("steel_dark", [(0, base + 0.95), (0.07, base + 0.95), (0.07, top + 1.9), (0, top + 1.9)], 10, (ix - 0.45, -iy + 0.45, 0)), 3, 0.12)
    s.solid("metal", lambda k: k.lathe("rust", [(0, top + 1.93), (0.14, top + 1.93), (0, top + 2.05)], 10, (ix - 0.45, -iy + 0.45, 0)), 1, 0.05)
    bench(s, place(-1.4, iy - 0.25, base + 0.06), 1.3)
    s.cluster = 3
    for i in range(4): s.timber("wood_old", (-W / 2 + 0.3 + i * (W - 0.6) / 3, 0, top + 0.05), (0.12, L + 0.5, 0.12), pieces=3)
    planks(s, -W / 2, W / 2, -L / 2, L / 2, top + 0.125, along="x", step=0.26, length=1.5)
    s.inside = False
    gable_roof(s, Matrix.Identity(4), W, L, top + 0.14, 1.15, over=0.3, cols=5, trusses=4, rows=1, battens=4)
    s.cluster = 4
    steps(s, place(-0.69, -L / 2 - r, base + 0.05), 1, 0.2, 0.4, 1.0)
    return s


def greenhouse(name="greenhouse", seed=561):
    """Timber ribs and glass, tomatoes long gone: the loudest thing in the village to break."""
    s = Structure(name, seed)
    L, W, H, rise = 5.0, 2.5, 1.35, 0.85
    n = 5; step = L / n
    for y in (-W / 2, W / 2):
        s.timber("wood_old", (0, y, 0.08), (L + 0.1, 0.1, 0.2), pieces=4)
        s.timber("paint_white", (0, y, H), (L + 0.08, 0.07, 0.07), pieces=5, joint=0.8)
        for i in range(n + 1): s.timber("paint_white", (-L / 2 + i * step, y, (H + 0.14) / 2), (0.06, 0.06, H - 0.2), pieces=2, joint=0.8)
    for x in (-L / 2, L / 2): s.timber("wood_old", (x, 0, 0.08), (0.1, W - 0.12, 0.2), pieces=2)
    s.timber("paint_white", (0, 0, H + rise), (L + 0.08, 0.06, 0.08), pieces=5, joint=0.8)
    ang = math.atan2(rise, W / 2); sl = math.hypot(rise, W / 2)
    for side in (-1, 1):
        sm = T4((0, 0, H + rise)) @ (rot(180, "Z") if side > 0 else Matrix.Identity(4)) @ Matrix.Rotation(ang, 4, "X")
        for i in range(n + 1): s.timber("paint_white", (-L / 2 + i * step, -sl / 2, 0), (0.05, sl - 0.06, 0.055), sm, pieces=2, joint=0.8)
        s.cluster = 1
        for i in range(n):
            for j in range(2):
                if s.rng.random() < 0.88: s.glass((-L / 2 + (i + 0.5) * step, -sl * (0.27 + j * 0.46), 0.012), (step - 0.044, sl * 0.45, 0.006), sm, pieces=4, joint=0.5)
        s.cluster = 0
        m = place(0, side * W / 2, 0, 180 if side > 0 else 0)
        for i in range(n):
            if s.rng.random() < 0.9:
                s.cluster = 1; s.glass((-L / 2 + (i + 0.5) * step, 0, (H + 0.15) / 2), (step - 0.054, 0.006, H - 0.22), m, pieces=6, joint=0.5); s.cluster = 0
    for x, yaw in ((-L / 2, -90), (L / 2, 90)):
        m = place(x, 0, 0, yaw)
        for q in (-1, 1): s.timber("paint_white", (q * 0.42, 0, (H + 0.55) / 2 + 0.05), (0.06, 0.06, H + 0.5), m, pieces=2, joint=0.8)
        s.timber("paint_white", (0, 0, H + 0.03), (W - 0.1, 0.05, 0.05), m, pieces=3, joint=0.8)
        for q in (-1, 1):
            s.cluster = 1; s.glass((q * 0.825, 0, (H + 0.17) / 2), (0.76, 0.006, H - 0.22), m, pieces=5, joint=0.5); s.cluster = 0
        if yaw > 0: s.cluster = 1; s.glass((0, 0, (H + 0.17) / 2), (0.782, 0.006, H - 0.22), m, pieces=5, joint=0.5); s.cluster = 0
    for y in (-0.85, 0.85):  # beds inside
        s.timber("wood_old", (0, y * 0.45, 0.14), (L - 0.3, 0.03, 0.24), pieces=4)
        for i in range(6): s.timber("wood_raw", (-L / 2 + 0.6 + i * 0.75, y, 0.55), (0.025, 0.025, 1.1), pieces=1)
    return s


ALL = {
    "izba": izba, "izba_veranda": lambda: izba("izba_veranda", 131, 6.4, 7.0, 11, True), "cottage": cottage, "two_storey": two_storey,
    "barn": barn, "shed": shed, "outhouse": outhouse, "banya": banya, "greenhouse": greenhouse,
}
LOOSE = {"outhouse"}
if __name__ == "__main__":
    out = sys.argv[1]
    for name in sys.argv[2:] or ALL:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        ALL[name]().save(f"{out}/{name}", loose=name in LOOSE)
