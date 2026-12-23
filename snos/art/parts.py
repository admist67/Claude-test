"""Pieces that village buildings are put together from: windows, doors, roofs, walls, furniture.
Local space of every piece: X along the wall, -Y outside, Z up. All sizes in metres."""
import math
from mathutils import Matrix, Vector
from kit import place
from fracture import COURSE, HALF

T4 = Matrix.Translation


def rot(deg, axis): return Matrix.Rotation(math.radians(deg), 4, axis)


def window(s, m, w, h, paint="paint_white", casing=None, depth=0.09, wall=0.25, sill="wood_old", glass=0.85, bar=True):
    """Frame, a post in the middle, a cross bar and panes; carved boards round it if casing is given."""
    t = 0.065
    for x in (-(w - t) / 2, (w - t) / 2): s.timber(paint, (x, 0, 0), (t, depth, h), m, pieces=2, joint=0.6)
    for z in (-(h - t) / 2, (h - t) / 2): s.timber(paint, (0, 0, z), (w - 2 * t, depth, t), m, pieces=2, joint=0.6)
    s.timber(paint, (0, 0, 0), (0.05, depth * 0.8, h - 2 * t), m, pieces=2, joint=0.6)
    half = (w - 2 * t - 0.05) / 2
    up = h * 0.2
    for q in (-1, 1):
        x = q * (0.025 + half / 2)
        if bar: s.timber(paint, (x, 0, up), (half, depth * 0.7, 0.04), m, pieces=1, joint=0.6)
        parts = ((-h / 2 + t, up - 0.02, 5), (up + 0.02, h / 2 - t, 3)) if bar else ((-h / 2 + t, h / 2 - t, 7),)
        for z0, z1, n in parts:
            if s.rng.random() < glass: s.glass((x, 0, (z0 + z1) / 2), (half + 0.004, 0.006, z1 - z0 + 0.004), m, pieces=n, joint=0.5)
    y = -wall / 2 - 0.028
    if sill: s.timber(sill, (0, y - 0.05, -h / 2 - 0.03), (w + 0.16, 0.15, 0.045), m, pieces=2, joint=0.7)
    if casing:
        b = 0.14
        for q in (-1, 1):
            s.timber(casing, (q * (w + b) / 2, y, 0.01), (b, 0.035, h + 0.04), m, pieces=2, joint=0.7)
            s.timber("paint_white", (q * (w + b) / 2, y - 0.028, 0.01), (0.05, 0.02, h * 0.72), m, pieces=1, joint=0.6)
        s.timber(casing, (0, y, h / 2 + 0.115), (w + 2 * b + 0.08, 0.04, 0.17), m, pieces=2, joint=0.7)
        s.timber("paint_white", (0, y - 0.03, h / 2 + 0.115), (w * 0.62, 0.02, 0.07), m, pieces=1, joint=0.6)
        for q in (-1, 1):  # little gable of the casing
            a = 17; l = (w + 2 * b + 0.16) / 2 / math.cos(math.radians(a))
            mm = m @ T4((0, y - 0.012, h / 2 + 0.215 + l * math.sin(math.radians(a)))) @ rot(q * a, "Y")
            s.timber(casing, (q * l / 2, 0, 0), (l, 0.075, 0.035), mm, pieces=1, joint=0.7)


def shutters(s, m, w, h, paint, wall=0.25):
    y = -wall / 2 - 0.05
    for q in (-1, 1):
        x = q * (w / 2 + 0.17 + w * 0.24)
        for i in (-1, 1): s.timber(paint, (x + i * w * 0.115, y, 0), (w * 0.225, 0.028, h), m, pieces=2, joint=0.6)


def door(s, m, w, h, paint, opened=0.0, frame="paint_white", depth=0.12):
    """m: middle of the threshold. The leaf hangs on the left and opens inwards."""
    t = 0.06
    for q in (-1, 1): s.timber(frame, (q * (w - t) / 2, 0, h / 2), (t, depth, h), m, pieces=2, joint=0.8)
    s.timber(frame, (0, 0, h - t / 2), (w - 2 * t, depth, t), m, pieces=2, joint=0.8)
    lw, lh = w - 2 * t - 0.012, h - t - 0.03
    hinge = m @ T4((-w / 2 + t + 0.006, 0.03, 0.015)) @ rot(opened, "Z")
    n = 4
    for i in range(n): s.timber(paint, ((i + 0.5) * lw / n, 0, lh / 2), (lw / n - 0.004, 0.034, lh), hinge, pieces=2, joint=0.7)
    for z in (0.3, lh - 0.3): s.timber(paint, (lw / 2, -0.03, z), (lw - 0.06, 0.028, 0.11), hinge, pieces=2, joint=0.8)
    s.timber("rust", (lw - 0.09, -0.05, lh * 0.47), (0.03, 0.03, 0.16), hinge, pieces=1)


def gable_roof(s, m, L, W, base, rise, over=0.4, sheet="slate", cover="slate", cols=7, rows=2, trusses=6, gable="wood_old", trim=None, clusters=(20, 21, 22), battens=5, skip=lambda x, d, side: False, boards=0.19, attic=None):
    """Ridge along X. Frame, battens, covering, boarded gables, barge boards."""
    half = W / 2 + over
    ang = math.atan2(rise, W / 2); slope = half / math.cos(ang); ridge = base + rise
    s.cluster = clusters[0]
    s.inside = False
    at = [-L / 2 + 0.12 + i * (L - 0.24) / (trusses - 1) for i in range(trusses)]
    s.timber("wood_old", (0, 0, ridge - 0.11), (L + 2 * over - 0.1, 0.055, 0.16), m, pieces=max(4, round(L / 1.2)))
    s.inside = True
    for x in (at[1], at[-2]): s.timber("wood_old", (x, 0, base + (rise - 0.2) / 2), (0.09, 0.09, rise - 0.21), m, pieces=2)
    s.inside = False
    sides = []
    for side in (-1, 1):
        sm = m @ T4((0, 0, ridge)) @ (rot(180, "Z") if side > 0 else Matrix.Identity(4)) @ Matrix.Rotation(ang, 4, "X")
        sides.append((side, sm))
        for x in at: s.timber("wood_old", (x, -slope / 2 - 0.02, -0.075), (0.065, slope - 0.04, 0.12), sm, pieces=max(3, round(slope / 0.95)))
        for i in range(battens):
            d = 0.1 + (slope - 0.18) * i / (battens - 1)
            s.timber("wood_old", (0, -d, 0.0), (L + 2 * over - 0.06, 0.085, 0.028), sm, pieces=max(4, round(L / 1.15)))
    s.cluster = clusters[1]
    w = (L + 2 * over) / (cols - 0.05 * (cols - 1))
    for side, sm in sides:
        for r in range(rows):
            top = -r * (slope / rows - 0.02); l = slope / rows + 0.09
            for c in range(cols):
                x = -(L + 2 * over) / 2 + w / 2 + c * w * 0.95
                if skip(x * -side, r, side): continue
                tilt = T4((x, top - l, 0.043 + 0.013 * (rows - 1 - r) + 0.004 * (c % 2))) @ rot(s.rng.uniform(-0.5, 0.5), "Z")
                if sheet == "slate": s.sheet(cover, "slate", sm @ tilt, w, l, 5, joint=0.8, waves=5, steps=3)
                else: s.sheet(cover, "metal", sm @ tilt, w, l, 3, joint=0.8, waves=5, steps=3, amp=0.018, thick=0.0025)
    for q, tiltx in ((-1, -ang), (1, ang)):  # ridge cap
        s.timber("wood_old" if sheet == "slate" else cover, (0, q * 0.075, ridge + 0.075), (L + 2 * over, 0.17, 0.022), m @ T4((0, 0, 0)), pieces=max(3, round(L / 1.6)), joint=0.7)
    s.cluster = clusters[2]
    n = round(W / boards)
    for e in (-1, 1):
        for i in range(n):
            y = -W / 2 + (i + 0.5) * W / n
            h = (rise - 0.13) * (1 - abs(y) / (W / 2)) + 0.05
            if h < 0.14: continue
            z0 = base
            if attic and e == attic[0] and abs(y) < attic[1] / 2 + 0.01:  # window of the attic
                lo, hi = attic[2], attic[2] + attic[3]
                if lo > 0.1: s.timber(gable, (e * (L / 2 - 0.02), y, base + lo / 2), (0.028, W / n - 0.005, lo), m, pieces=1, joint=0.7)
                if h - hi > 0.12: s.timber(gable, (e * (L / 2 - 0.02), y, base + (hi + h) / 2), (0.028, W / n - 0.005, h - hi), m, pieces=1, joint=0.7)
                continue
            s.timber(gable, (e * (L / 2 - 0.02), y, z0 + h / 2), (0.028, W / n - 0.005, h), m, pieces=2 if h > 0.9 else 1, joint=0.7)
        if attic and e == attic[0]:
            window(s, m @ T4((e * (L / 2 - 0.02), 0, base + attic[2] + attic[3] / 2)) @ rot(90 * e, "Z"), attic[1], attic[3], casing=trim, wall=0.03, sill=None, bar=False, depth=0.07)
        if trim:
            s.timber(trim, (e * (L / 2 + 0.012), 0, base + 0.02), (0.03, W + 0.3, 0.17), m, pieces=4, joint=0.8)
            for side, sm in sides:
                s.timber(trim, (-e * side * (L / 2 + over - 0.012), -slope / 2, -0.04), (0.03, slope, 0.17), sm, pieces=3, joint=0.8)
    return at


def shed_roof(s, m, L, W, front, back, over=0.25, cover="rust", cols=4, battens=4, trusses=4, rows=1, cluster=(20, 21)):
    """One slope down to the back. front/back: heights of the walls."""
    ang = math.atan2(front - back, W); slope = (W + 2 * over) / math.cos(ang)
    top = front + over * math.tan(ang) + 0.13
    sm = m @ T4((0, -W / 2 - over, top)) @ rot(180, "Z") @ Matrix.Rotation(ang, 4, "X")
    s.cluster = cluster[0]
    for i in range(trusses): s.timber("wood_old", (-L / 2 + 0.08 + i * (L - 0.16) / (trusses - 1), -slope / 2, -0.075), (0.06, slope - 0.02, 0.11), sm, pieces=max(2, round(slope / 1.0)))
    for i in range(battens): s.timber("wood_old", (0, -0.08 - (slope - 0.16) * i / (battens - 1), -0.005), (L + 2 * over, 0.08, 0.026), sm, pieces=max(2, round(L / 1.1)))
    s.cluster = cluster[1]
    w = (L + 2 * over) / (cols - 0.05 * (cols - 1)); l = slope / rows + 0.05
    for r in range(rows):
        for c in range(cols):
            x = -(L + 2 * over) / 2 + w / 2 + c * w * 0.95
            t = T4((x, -r * (slope / rows) - l + 0.02, 0.034 + 0.01 * (rows - 1 - r) + 0.004 * (c % 2)))
            if cover == "slate": s.sheet("slate", "slate", sm @ t, w, l, 4, joint=0.8, waves=5, steps=3)
            else: s.sheet(cover, "metal", sm @ t, w, l, 2, joint=0.8, waves=5, steps=3, amp=0.018, thick=0.0025)


def brick_wall(s, m, length, height, thick, holes, density=5.0, outside="brick", inside="plaster", z0=0, wide=12, tall=14):
    """Brick wall cut into panels round its openings. holes: (first half-brick, count, first course, count)."""
    cols, rows = round(length / HALF), round(height / COURSE)
    def chop(edges, most):
        out = [edges[0]]
        for a, b in zip(edges, edges[1:]):
            n = math.ceil((b - a) / most)
            out += [a + round((b - a) * (i + 1) / n) for i in range(n)]
        return out
    xs = chop(sorted({0, cols} | {h[0] for h in holes} | {h[0] + h[1] for h in holes}), wide)
    zs = chop(sorted({0, rows} | {h[2] for h in holes} | {h[2] + h[3] for h in holes}), tall)
    for a, b in zip(xs, xs[1:]):
        for c, d in zip(zs, zs[1:]):
            if any(h[0] <= a < h[0] + h[1] and h[2] <= c < h[2] + h[3] for h in holes): continue
            s.masonry(m, a * HALF - length / 2, (c + z0) * COURSE, b - a, d - c, thick, density, inside=inside, outside=outside)


def log_wall(s, m, length, base, courses, r, pitch, holes, over=0.26, shift=0.0, piece=1.15, surface="log"):
    """holes: (x0, x1, z0, z1). Logs run along X, every stretch between openings is its own log."""
    for c in range(courses):
        z = base + r + c * pitch + shift
        spans = [(-length / 2 - over, length / 2 + over)]
        for x0, x1, z0, z1 in holes:
            if z0 - r * 0.4 < z < z1 + r * 0.4:
                spans = [p for a, b in spans for p in ((a, min(b, x0)), (max(a, x1), b)) if p[1] - p[0] > 0.08]
        for a, b in spans:
            a -= s.rng.uniform(0, 0.05) if a < -length / 2 else 0
            b += s.rng.uniform(0, 0.05) if b > length / 2 else 0
            s.log(m @ Vector((a, 0, z)), m @ Vector((b, 0, z)), r, pieces=max(1, round((b - a) / piece)))


def boards(s, m, length, h, thick=0.026, step=0.17, surface="wood_old", z=0.0, holes=(), pieces=2, y=0.0, joint=0.75):
    """Upright boards side by side. holes: (x0, x1, z0, z1)."""
    n = max(1, round(length / step))
    for i in range(n):
        x = -length / 2 + (i + 0.5) * length / n
        spans = [(z, z + h)]
        for x0, x1, z0, z1 in holes:
            if x0 < x < x1: spans = [p for a, b in spans for p in ((a, min(b, z0)), (max(a, z1), b)) if p[1] - p[0] > 0.06]
        for a, b in spans:
            s.timber(surface, (x, y, (a + b) / 2), (length / n - 0.005, thick, b - a), m, pieces=pieces if b - a > 1.1 else 1, joint=joint)


def planks(s, x0, x1, y0, y1, z, step=0.2, thick=0.03, along="x", length=1.3, surface="wood_old", holes=(), m=None):
    """Floor or ceiling. holes: (x0, x1, y0, y1)."""
    a0, a1, b0, b1 = (x0, x1, y0, y1) if along == "x" else (y0, y1, x0, x1)
    s.fine = False  # nobody hammers at the floor
    n = max(1, round((b1 - b0) / step)); w = (b1 - b0) / n
    for i in range(n):
        c = b0 + (i + 0.5) * w
        spans = [(a0, a1)]
        for h in holes:
            ha0, ha1, hb0, hb1 = h if along == "x" else (h[2], h[3], h[0], h[1])
            if hb0 - w / 2 < c < hb1 + w / 2: spans = [p for a, b in spans for p in ((a, min(b, ha0)), (max(a, ha1), b)) if p[1] - p[0] > 0.1]
        for a, b in spans:
            mid = (a + b) / 2
            s.timber(surface, (mid, c, z) if along == "x" else (c, mid, z), (b - a, w - 0.005, thick) if along == "x" else (w - 0.005, b - a, thick), m, pieces=max(1, round((b - a) / length)), joint=0.8)
    s.fine = True


def steps(s, m, count, rise=0.16, run=0.27, w=1.1, surface="wood_old"):
    """Goes down towards -Y from the origin (top edge)."""
    for i in range(count):
        z = -(i + 1) * rise
        s.timber(surface, (0, -(i + 0.5) * run, z + rise - 0.02 - rise * 0.0), (w, run + 0.02, 0.04), m, pieces=2, joint=0.8)
    drop = count * rise
    for q in (-1, 1):
        for i in range(count):
            h = drop - i * rise - 0.04
            s.timber(surface, (q * (w / 2 - 0.05), -(i + 0.5) * run, -drop + h / 2), (0.06, run - 0.02, h), m, pieces=1)


# ---------------------------------------------------------------- furniture

def table(s, m, w=1.2, d=0.7, h=0.75, surface="wood_old"):
    s.timber(surface, (0, 0, h - 0.02), (w, d, 0.04), m, pieces=4)
    for x in (-1, 1):
        for y in (-1, 1): s.timber(surface, (x * (w / 2 - 0.07), y * (d / 2 - 0.07), (h - 0.04) / 2), (0.06, 0.06, h - 0.042), m, pieces=1)


def stool(s, m, h=0.45, w=0.36, surface="wood_old", back=False):
    s.timber(surface, (0, 0, h - 0.015), (w, w, 0.03), m, pieces=2)
    for x in (-1, 1):
        for y in (-1, 1): s.timber(surface, (x * (w / 2 - 0.04), y * (w / 2 - 0.04), (h - 0.03) / 2), (0.04, 0.04, h - 0.032), m, pieces=1)
    if back:
        for x in (-1, 1): s.timber(surface, (x * (w / 2 - 0.03), w / 2 - 0.018, h + 0.22), (0.035, 0.03, 0.44), m, pieces=1)
        s.timber(surface, (0, w / 2 - 0.018, h + 0.36), (w - 0.1, 0.025, 0.12), m, pieces=1)


def bench(s, m, w=1.4, h=0.45, d=0.28, surface="wood_old"):
    s.timber(surface, (0, 0, h - 0.02), (w, d, 0.045), m, pieces=3)
    for q in (-1, 1): s.timber(surface, (q * (w / 2 - 0.16), 0, (h - 0.045) / 2), (0.05, d - 0.05, h - 0.045), m, pieces=1)


def bed(s, m, w=0.95, l=1.95, cloth="cloth"):
    for y, h in ((-l / 2, 0.75), (l / 2, 1.0)):
        for q in (-1, 1): s.solid("metal", lambda k: k.box("rust", (q * (w / 2 - 0.02), y, h / 2), (0.035, 0.035, h), m), 1, 0.35)
        s.solid("metal", lambda k: k.box("rust", (0, y, h - 0.03), (w - 0.08, 0.025, 0.03), m), 1, 0.35)
        s.solid("metal", lambda k: k.box("rust", (0, y, h * 0.6), (w - 0.08, 0.02, 0.025), m), 1, 0.35)
    s.timber("wood_old", (0, 0, 0.36), (w - 0.06, l - 0.04, 0.05), m, pieces=3)
    s.solid("wood", lambda k: k.box(cloth, (0, 0, 0.45), (w - 0.05, l - 0.08, 0.13), m, jitter=0.015), 2, 0.35)
    s.solid("wood", lambda k: k.box("paint_white", (0, l / 2 - 0.27, 0.565), (w - 0.35, 0.38, 0.1), m, jitter=0.02), 1, 0.3)


def cupboard(s, m, w=0.9, d=0.42, h=1.8, surface="wood_old", glass=False):
    """Stands with its back to +Y."""
    for q in (-1, 1): s.timber(surface, (q * (w / 2 - 0.012), 0, h / 2), (0.024, d, h), m, pieces=2)
    for z in (0.05, h * 0.36, h * 0.68, h - 0.012): s.timber(surface, (0, 0.005, z), (w - 0.05, d - 0.02, 0.022), m, pieces=2)
    s.timber(surface, (0, d / 2 - 0.008, h / 2), (w - 0.05, 0.012, h - 0.03), m, pieces=3)
    z1 = h * 0.5 if glass else h - 0.03
    for q in (-1, 1): s.timber(surface, (q * w / 4, -d / 2 + 0.012, (z1 + 0.07) / 2), (w / 2 - 0.03, 0.02, z1 - 0.07), m, pieces=2, joint=0.7)
    if glass:
        for q in (-1, 1): s.glass((q * w / 4, -d / 2 + 0.012, (z1 + h) / 2), (w / 2 - 0.028, 0.006, h - z1 - 0.035), m, pieces=5, joint=0.5)


def lamp(s, m, drop=0.5):
    s.solid("metal", lambda k: k.log("wire", m @ Vector((0, 0, 0)), m @ Vector((0, 0, -drop)), 0.008, "wire", 5, 0), 1, 0.2)
    s.solid("metal", lambda k: k.lathe("paint_white", [(0, -drop - 0.10), (0.17, -drop - 0.11), (0.05, -drop - 0.01), (0, -drop + 0.006)], 12, m=m), 1, 0.05)


def stove(s, m, base, top, w=10, d=1.15, courses=20):
    """Whitewashed stove with a chimney through the roof. base: floor height in metres."""
    s.masonry(m @ T4((0, 0, base)), -w * HALF / 2, 0, w, courses, d, 6.0, inside="plaster_white", outside="plaster_white")
    k = s._kit()
    s.solid("metal", lambda k: k.box("steel_dark", (0.1, -d / 2 - 0.012, base + 0.42), (0.3, 0.02, 0.26), m), 1, 0.6)
    s.solid("metal", lambda k: k.box("steel_dark", (0.1, -d / 2 - 0.012, base + 0.17), (0.3, 0.02, 0.12), m), 1, 0.6)


def chimney(s, m, z0, z1, w=4, thick=0.5, outside="brick"):
    rows = round((z1 - z0) / COURSE)
    n = math.ceil(rows / 14)
    for i in range(n):
        a, b = round(rows * i / n), round(rows * (i + 1) / n)
        s.masonry(m @ T4((0, 0, z0)), -w * HALF / 2, a * COURSE, w, b - a, thick, 6.0, inside=outside, outside=outside)
    s.masonry(m @ T4((0, 0, z0)), -(w + 1) * HALF / 2, rows * COURSE, w + 1, 2, thick + 0.12, 6.0, inside=outside, outside=outside)
