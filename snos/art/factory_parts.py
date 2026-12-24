"""Pieces of the brickworks: curved brickwork, rolled steel, steel sashes, precast concrete with openings.
Space as in parts.py: X along the wall, -Y outside, Z up. Metres."""
import math
from mathutils import Matrix, Vector
from kit import place
from fracture import COURSE, HALF, TILE, scatter, voronoi
from parts import T4, rot

NUDGE = 0.004  # texture shift that keeps neighbouring flat faces apart, so that no concave polygon comes out


def aim(a, b, up=(0, 0, 1)):
    """Matrix with X from a to b, Z as near to `up` as it gets, origin in the middle; and the length."""
    a, b = Vector(a), Vector(b)
    x = (b - a).normalized()
    y = Vector(up).cross(x).normalized()
    m = Matrix((x, y, x.cross(y))).transposed().to_4x4()
    m.translation = (a + b) / 2
    return m, (b - a).length


# ---------------------------------------------------------------- steel

def bar(k, surface, a, b, w=0.06, h=0.06, up=(0, 0, 1), m=None):
    """Straight bar with a rectangular section, w across and h along `up`."""
    at, length = aim(a, b, up)
    k.box(surface, (0, 0, 0), (length, w, h), (m or Matrix.Identity(4)) @ at)


def ibeam(k, surface, a, b, h=0.3, w=0.15, t=0.022, up=(0, 0, 1), m=None):
    """Rolled I-beam: two flanges and a web, 36 triangles."""
    at, length = aim(a, b, up)
    at = (m or Matrix.Identity(4)) @ at
    for q in (-1, 1): k.box(surface, (0, 0, q * (h - t) / 2), (length, w, t), at)
    k.box(surface, (0, 0, 0), (length, t * 0.8, h - 2 * t), at)


def along(a, b, n):
    """Seeds that cut a long thing across into n lengths."""
    a, b = Vector(a), Vector(b)
    return [a.lerp(b, (i + 0.5) / n) for i in range(n)]


def ladder(k, surface, a, b, w=0.4, step=0.33, out=(0, -1, 0), wall=0.0, cage=False):
    """From a up to b, both on the wall side; `out` looks away from the wall, brackets reach back over `wall` metres."""
    at, length = aim(a, b, out)  # X runs up, Z away from the wall, Y sideways
    for q in (-1, 1): k.box(surface, (0, q * w / 2, 0), (length, 0.035, 0.05), at)
    n = round(length / step)
    for i in range(n): k.box(surface, (-length / 2 + (i + 0.5) * length / n, 0, 0), (0.025, w - 0.03, 0.025), at)
    if wall:
        for x in (-length * 0.32, length * 0.32):
            for q in (-1, 1): k.box(surface, (x, q * w / 2, -wall / 2), (0.05, 0.02, wall), at)
    if cage:
        arc = [(0.36 * math.sin(t), 0.02 + 0.72 * math.cos(t / 2.1) ** 1.2) for t in (-2.5, -1.5, -0.5, 0.5, 1.5, 2.5)]
        for i in range(round(length / 1.05)):
            x = -length / 2 + 0.3 + i * 1.05
            for p, q in zip(arc, arc[1:]): bar(k, surface, (x, *p), (x, *q), 0.012, 0.045, (1, 0, 0), at)
        for p in arc[1:-1]: k.box(surface, (0, p[0], p[1] + 0.012), (length, 0.035, 0.01), at)


# ---------------------------------------------------------------- brick

def clip(points, uvs, axis, at, keep):
    """The part of a convex polygon on one side of a plane across `axis`; keep is -1 below, 1 above."""
    out_p, out_u = [], []
    n = len(points)
    for i in range(n):
        p, q, u, v = points[i], points[(i + 1) % n], uvs[i], uvs[(i + 1) % n]
        dp, dq = (p[axis] - at) * keep, (q[axis] - at) * keep
        if dp >= -1e-9: out_p.append(p); out_u.append(u)
        if (dp > 1e-9 and dq < -1e-9) or (dp < -1e-9 and dq > 1e-9):
            t = dp / (dp - dq)
            out_p.append(p.lerp(q, t)); out_u.append((u[0] + (v[0] - u[0]) * t, u[1] + (v[1] - u[1]) * t))
    return out_p, out_u


def slice_at(polys, axis, lines):
    """Cuts polygons of a part along the given lines."""
    for line in lines:
        out = []
        for pts, uvs, surf, smooth, cut in polys:
            lo, hi = min(p[axis] for p in pts), max(p[axis] for p in pts)
            if lo < line - 1e-6 and hi > line + 1e-6:
                for keep in (-1, 1): out.append((*clip(pts, uvs, axis, line, keep), surf, smooth, cut))
            else: out.append((pts, uvs, surf, smooth, cut))
        polys = out
    return polys


def round_wall(s, radius, z0, rows, start, facets, turn, thick, density, outside="brick", inside="brick_dark", breaks=(), paint=None, joint=1.0, cols=None, shade=1.0, m=None):
    """Curved brickwork that breaks along its joints. radius(z) is the outer one, start the angle of its first edge in
    degrees, `facets` flat faces of `turn` degrees each; the outer skin shades round. paint(facet, z) -> surface."""
    m = m or Matrix.Identity(4)
    r_mid = radius(z0 + rows * COURSE / 2)
    cols = cols or round(math.radians(facets * turn) * r_mid / HALF)
    face = cols * HALF / facets
    e = s.masonry(Matrix.Identity(4), 0, z0, cols, rows, thick, density, joint, inside, outside)
    angle = lambda x: math.radians(start + turn * x / face)

    def bend(p):
        i = min(int(p.x / face + 1e-6), facets - 1)
        t = p.x / face - i
        r = radius(p.z) - (p.y + thick / 2)
        a, b = angle(i * face), angle((i + 1) * face)
        return m @ Vector((r * (math.cos(a) * (1 - t) + math.cos(b) * t), r * (math.sin(a) * (1 - t) + math.sin(b) * t), p.z))

    for part in [e.whole, *e.shards]:
        polys = slice_at(slice_at(part.polys, 0, [i * face for i in range(1, facets)]), 2, breaks)
        part.polys = []
        for pts, uvs, surf, _, cut in polys:
            outer = surf == outside and all(abs(p.y + thick / 2) < 1e-6 for p in pts)
            if outer:
                mid = sum(pts, Vector()) / len(pts)
                if paint: surf = paint(int(mid.x / face), mid.z)
                part.look[len(part.polys)] = ([m.to_3x3() @ Vector((math.cos(angle(p.x)), math.sin(angle(p.x)), 0)) for p in pts], [shade] * len(pts))
            part.polys.append(([bend(p) for p in pts], uvs, surf, False, cut))
        part.hull = [bend(p) for p in part.hull]
    e.inner = [(a, b, area, bend(mid)) for a, b, area, mid in e.inner]
    return e


def brick_box(s, surface, center, size, n=3, m=None, joint=1.0):
    """Pier, cornice or other small brickwork: whole courses in the picture, broken across into n lumps."""
    long = max(range(3), key=lambda i: size[i])
    m = m or Matrix.Identity(4)
    end = Vector([size[i] / 2 if i == long else 0 for i in range(3)])
    seeds = [m @ (p + Vector([s.rng.uniform(-0.2, 0.2) * v for v in size])) for p in along(Vector(center) - end, Vector(center) + end, n)]
    return s.solid("brick", lambda k: k.box(surface, center, size, m, masonry=True), n, seeds=seeds, joint=joint)


# ---------------------------------------------------------------- openings

def steel_window(s, m, w, h, cols, rows, glass=0.7, surface="rust", pieces=3, bar_w=0.045, opened=(), material="metal"):
    """Steel sash of a workshop: rolled bars and small panes, some gone, some with only teeth left in the frame.
    m: middle of the opening. opened: panes (column, row) that are never glazed."""
    t = 0.06
    pw, ph = (w - 2 * t) / cols, (h - 2 * t) / rows
    def frame(k):
        for q in (-1, 1):
            k.box(surface, (q * (w - t) / 2, 0, 0), (t, 0.07, h), m)
            k.box(surface, (0, 0, q * (h - t) / 2), (w - 2 * t, 0.07, t), m)
        for i in range(1, cols): k.box(surface, (-w / 2 + t + i * pw, 0, 0), (bar_w, 0.05, h - 2 * t), m)
        for i in range(1, rows): k.box(surface, (0, 0, -h / 2 + t + i * ph), (w - 2 * t, 0.034, bar_w * 0.8), m)
    long = Vector((w / 2, 0, 0)) if w > h else Vector((0, 0, h / 2))
    s.solid(material, frame, pieces, 0.5 if material == "metal" else 1.0, 0.8, seeds=[m @ p for p in along(-long, long, pieces)])
    seeds, draws = [], []
    for c in range(cols):
        for r in range(rows):
            at = (-w / 2 + t + (c + 0.5) * pw, 0, -h / 2 + t + (r + 0.5) * ph)
            if s.rng.random() < glass and (c, r) not in opened:
                draws.append(lambda k, at=at: k.box("glass", at, (pw - 0.014, 0.006, ph - 0.014), m)); seeds.append(m @ Vector(at))
            elif s.rng.random() < 0.3:
                draws.append(lambda k, at=at, u=s.rng.choice((-1, 1)), v=s.rng.choice((-1, 1)), a=s.rng.uniform(0.3, 0.95), b=s.rng.uniform(0.3, 0.8): tooth(k, m @ T4(at), (pw - 0.014) * u, (ph - 0.014) * v, a, b)); seeds.append(m @ Vector(at))
    if seeds:
        e = s.solid("glass", lambda k: [d(k) for d in draws], len(seeds), seeds=seeds, joint=0.5)
        assert len(e.shards) == len(seeds), "a pane was cut"


def tooth(k, m, pw, ph, a, b):
    """What is left of a pane in one corner of its frame."""
    y = 0.003
    p = [(pw / 2, ph / 2), (pw / 2 - pw * a, ph / 2), (pw / 2 - pw * a * 0.35, ph / 2 - ph * b * 0.4), (pw / 2, ph / 2 - ph * b)]
    if pw * ph > 0: p = p[::-1]
    f = [m @ Vector((x, -y, z)) for x, z in p]; g = [m @ Vector((x, y, z)) for x, z in p]
    uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
    k.quad("glass", f[::-1], uv); k.quad("glass", g, uv)
    for i in range(4): j = (i + 1) % 4; k.quad("glass", [f[i], f[j], g[j], g[i]], uv)


def gate_leaf(s, m, w, h, surface="rust", trim="rust", pieces=4):
    """Steel leaf that hangs on its left edge: sheet on a frame of angles with a brace. m: foot of the hinge."""
    def draw(k):
        k.box(surface, (w / 2, 0, h / 2), (w, 0.02, h), m)
        for q in (0.04, w - 0.04): k.box(trim, (q, 0.035, h / 2), (0.08, 0.05, h), m)
        for z in (0.04, h * 0.5, h - 0.04): k.box(trim, (w / 2, 0.035, z), (w - 0.16, 0.05, 0.08), m)
        bar(k, trim, (0.09, 0.03, 0.09), (w - 0.09, 0.03, h * 0.5 - 0.05), 0.04, 0.07, m=m)
        bar(k, trim, (0.09, 0.03, h * 0.5 + 0.05), (w - 0.09, 0.03, h - 0.09), 0.04, 0.07, m=m)
        for z in (h * 0.14, h * 0.86): k.box(trim, (-0.05, 0.0, z), (0.16, 0.05, 0.12), m)
    s.solid("metal", draw, pieces, 0.3)


def raw_car(s, m, bricks="brick_raw", gone=0.1):
    """Kiln car: steel frame on four wheels, firebrick deck, bricks set on it in open stacks. On rails 0.9 m apart."""
    def frame(k):
        for q in (-1, 1):
            k.box("rust", (0, q * 0.5, 0.33), (1.9, 0.1, 0.14), m); k.box("rust", (q * 0.7, 0, 0.33), (0.12, 0.9, 0.12), m)
            for x in (-0.6, 0.6): k.log("iron", m @ Vector((x, q * 0.40, 0.17)), m @ Vector((x, q * 0.49, 0.17)), 0.17, "iron", 6, 0)
    s.solid("metal", frame, 2, 0.5)
    s.solid("concrete", lambda k: k.box("brick_core", (0, 0, 0.4625), (1.95, 1.4, 0.125), m, masonry=True), 3)
    cells = [((x - 1.5) * 0.47, (y - 0.5) * 0.66, 0.7875 + z * 0.525) for x in range(4) for y in range(2) for z in range(2)]
    keep = [c for i, c in enumerate(cells) if s.rng.random() > gone]
    blocks(s, "brick", bricks, [c for c in keep if c[2] < 1 or any(o[:2] == c[:2] and o[2] < 1 for o in keep)], (0.40, 0.60, 0.525), m, 0.75)


def blocks(s, material, surface, centres, size, m=None, fill=1.0, joint=0.5):
    """Things stacked in equal lots, each lot a shard: bricks on a car, boxes, folders on a shelf."""
    m = m or Matrix.Identity(4)
    size = [v - 0.005 for v in size]
    e = s.solid(material, lambda k: [k.box(surface, c, size, m, masonry=True) for c in centres], len(centres), fill, joint, seeds=[m @ Vector(c) for c in centres])
    assert len(e.shards) == len(centres), "a lot was cut"
    return e


# ---------------------------------------------------------------- hall steel

def truss(s, x, half, low, top, panels, surface="rust", bar_w=0.085, pieces=3):
    """Triangular roof truss across Y in two halves. low: middle of the lower chord, top(y): middle of the upper one,
    panels: distances of the joints from the ridge, the last one is the bearing."""
    for q in (-1, 1):
        def draw(k):
            at = lambda y, z: (x, q * y, z)
            bar(k, surface, at(0, low), at(panels[-1] + 0.12, low), 0.12, bar_w)
            bar(k, surface, at(0, top(0)), at(half, top(half)), 0.12, bar_w)
            for a, b in zip([0.0] + list(panels), panels):
                if b < panels[-1]: bar(k, surface, at(b, low + 0.04), at(b, top(b) - 0.04), 0.06, 0.06, (0, 1, 0))
                bar(k, surface, at(a, top(a) - 0.05), at(b, low + 0.05), 0.05, 0.06, (0, 1, 0))
            if q > 0: bar(k, surface, at(0, low + 0.04), at(0, top(0) - 0.04), 0.06, 0.06, (0, 1, 0))
        s.solid("metal", draw, pieces, 0.35, seeds=along((x, 0, (low + top(0)) / 2), (x, q * half, (low + top(half)) / 2), pieces))


def crane(s, x, span, rail, trolley_y, hook):
    """Overhead travelling crane: two girders across Y on end carriages, a trolley, a cab, a hook on ropes."""
    paint, gap = "crane_yellow", 0.62
    for q in (-1, 1):
        def carriage(k):
            k.box(paint, (x, q * span / 2, rail + 0.29), (2.5, 0.22, 0.3))
            for e in (-0.95, 0.95): k.log("iron", (x + e, q * span / 2 - 0.05, rail + 0.15), (x + e, q * span / 2 + 0.05, rail + 0.15), 0.15, "iron", 8, 0)
        s.solid("metal", carriage, 2, 0.35)
        def girder(k):
            ibeam(k, paint, (x + q * gap, -span / 2 - 0.1, rail + 0.72), (x + q * gap, span / 2 + 0.1, rail + 0.72), 0.56, 0.24, 0.03)
            k.box("steel_dark", (x + q * gap, 0, rail + 1.03), (0.05, span, 0.06))
        s.solid("metal", girder, 4, 0.45, seeds=along((x + q * gap, -span / 2, rail + 0.72), (x + q * gap, span / 2, rail + 0.72), 4))
    def rail_guard(k):  # walkway along one girder
        k.box("rust", (x + gap + 0.40, 0, rail + 0.98), (0.56, span - 0.6, 0.03))
        k.box("rust", (x + gap + 0.66, 0, rail + 1.45), (0.03, span - 0.6, 0.03))
        for i in range(6): k.box("rust", (x + gap + 0.66, -span / 2 + 0.33 + i * (span - 0.66) / 5, rail + 1.22), (0.03, 0.03, 0.46))
    s.solid("metal", rail_guard, 3, 0.35, seeds=along((x + gap + 0.4, -span / 2, rail + 1.1), (x + gap + 0.4, span / 2, rail + 1.1), 3))
    top = rail + 1.06
    s.solid("metal", lambda k: [k.box("machine_green", (x, trolley_y, top + 0.11), (1.5, 0.9, 0.22)), k.log("steel_dark", (x - 0.45, trolley_y, top + 0.38), (x + 0.45, trolley_y, top + 0.38), 0.17, "steel_dark", 10, 0), k.box("machine_green", (x + 0.5, trolley_y + 0.16, top + 0.36), (0.3, 0.44, 0.3))], 2, 0.35)
    for q in (-1, 1): s.solid("metal", lambda k: k.log("wire", (x + q * 0.09, trolley_y, hook + 0.62), (x + q * 0.09, trolley_y, top + 0.02), 0.012, "wire", 4, 0), 1, 0.6, seeds=along((x, trolley_y, hook), (x, trolley_y, top), 1))
    def block(k):
        k.box(paint, (x, trolley_y, hook + 0.5), (0.34, 0.16, 0.34))
        k.box("iron", (x, trolley_y, hook + 0.28), (0.07, 0.07, 0.14))
        arc = [(0.0, 0.22), (0.13, 0.12), (0.12, -0.02), (0.0, -0.1), (-0.13, -0.04), (-0.13, 0.05)]
        for a, b in zip(arc, arc[1:]): bar(k, "iron", (x + a[0], trolley_y, hook + a[1]), (x + b[0], trolley_y, hook + b[1]), 0.06, 0.07, (0, 1, 0))
    s.solid("metal", block, 1, 0.8)
    y = -span / 2 + 0.95  # the driver's cab under the girders
    def cab(k):
        for z in (0.0, 1.665): k.box(paint, (x + 0.1, y, rail + 0.4 - 1.65 + z), (1.3, 1.1, 0.05))
        for a in (-0.52, 0.72):
            for b in (-0.52, 0.52): k.box(paint, (x + a, y + b, rail + 0.4 - 0.815), (0.05, 0.05, 1.62))
        for b in (-0.52, 0.52): k.box(paint, (x + 0.1, y + b, rail + 0.4 - 1.3), (1.2, 0.02, 0.66))
        for a in (-0.52, 0.72): k.box(paint, (x + a, y, rail + 0.4 - 1.3), (0.02, 1.0, 0.66))
    s.solid("metal", cab, 3, 0.35)
    s.solid("glass", lambda k: [k.box("glass", (x + 0.1, y + 0.52, rail - 0.52), (1.2, 0.006, 0.86)), k.box("glass", (x - 0.52, y, rail - 0.52), (0.006, 1.0, 0.86))], 2, joint=0.5, seeds=[Vector((x + 0.3, y + 0.52, rail - 0.5)), Vector((x - 0.52, y - 0.4, rail - 0.5))])


def pitched_sheet(s, x, y0, y1, side, top, w, surface="slate", pieces=3, lift=0.0, slip=0.0, waves=5, material="slate"):
    """Corrugated sheet on a slope that falls away from the ridge: from y0 near the ridge down to y1, side is -1 or 1.
    top(y): height of the purlins' upper side."""
    a, b = (x, side * y0, top(y0)), (x, side * y1, top(y1))
    ang = math.atan2(top(y0) - top(y1), y1 - y0); length = (y1 - y0) / math.cos(ang)
    m = T4(b) @ rot(0 if side < 0 else 180, "Z") @ Matrix.Rotation(ang, 4, "X") @ T4((0, -slip, 0.035 + lift)) @ rot(s.rng.uniform(-0.4, 0.4), "Z")
    wave_sheet(s, surface, material, m, w, length, pieces, waves, 0.006 if material == "slate" else 0.003)


def wave_sheet(s, surface, material, m, w, l, pieces, waves=5, thick=0.006, amp=0.028, joint=0.8):
    """Corrugated sheet like Structure.sheet, but with only two faces to a wave: a hall has hundreds of waves."""
    n = 2 * waves
    pos = lambda i, y, d: m @ Vector((-w / 2 + w * i / n, y, (amp if i % 2 else -amp) + d))
    shift = s.rng.random() * 3
    def draw(k):
        for i in range(n):
            u0, u1 = shift + w * i / n / 2.08, shift + w * (i + 1) / n / 2.08
            uv = [(u0, 0), (u1, 0), (u1, l / 2.08), (u0, l / 2.08)]
            k.quad(surface, [pos(i, 0, thick), pos(i + 1, 0, thick), pos(i + 1, l, thick), pos(i, l, thick)], uv)
            k.quad(surface, [pos(i, l, -thick), pos(i + 1, l, -thick), pos(i + 1, 0, -thick), pos(i, 0, -thick)], uv[::-1])
            for y in (0, l):
                q = [pos(i, y, -thick), pos(i + 1, y, -thick), pos(i + 1, y, thick), pos(i, y, thick)]
                v = NUDGE * (i % 2); k.quad(surface, q if y == 0 else q[::-1], [(u0, v), (u1, v), (u1, v + 0.01), (u0, v + 0.01)])
        for i in (0, n):
            q = [pos(i, 0, -thick), pos(i, 0, thick), pos(i, l, thick), pos(i, l, -thick)]
            k.quad(surface, q if i == 0 else q[::-1], [(0, 0), (0.01, 0), (0.01, l / 2.08), (0, l / 2.08)])
    axis = (m.to_3x3() @ Vector((0, 1, 0))).normalized()
    rows = [(m @ Vector((0, l * i / 5, 0)), axis) for i in range(1, 5)] if material == "metal" else None  # joints to buckle at
    k = s._kit(); draw(k)
    s._add(voronoi(k, material, scatter(s.rng, (-w / 2, 0, 0), (w / 2, l, 0), pieces, m), slices=rows), joint)


def gable_plate(k, surface, x, half, z0, eave, ridge, thick=0.02, m=None):
    """Upright plate across Y with a gable."""
    m = m or Matrix.Identity(4)
    out = [(-half, z0), (half, z0), (half, eave), (0, ridge), (-half, eave)]
    f = [m @ Vector((x - thick / 2, y, z)) for y, z in out]; g = [m @ Vector((x + thick / 2, y, z)) for y, z in out]
    uv = [(y / 2, z / 2) for y, z in out]
    k.quad(surface, f[::-1], uv[::-1]); k.quad(surface, g, uv)
    for i in range(5): j = (i + 1) % 5; k.quad(surface, [f[i], f[j], g[j], g[i]])


# ---------------------------------------------------------------- precast concrete

def cast(s, draw, seeds, bars=(), joint=1.0, m=None, keep=None):
    """Concrete of any shape with bars in it. seeds and bars are local to m; keep(point): which shards are still there."""
    m = m or Matrix.Identity(4)
    k = s._kit(); draw(k)
    e = s._add(voronoi(k, "concrete", [m @ Vector(p) for p in seeds], rods=[(m @ Vector(a), m @ Vector(b), 0.009) for a, b in bars]), joint)
    if keep:
        back = m.inverted()
        broken(e, lambda p: keep(back @ p))
    return e


def precast(s, surface, boxes, m=None, pieces=6, bars=(), joint=1.0, keep=None):
    """Concrete cast in one piece out of boxes (centre, size, own surface or none) that touch without sharing corners."""
    def draw(k):
        for c, size, *own in boxes: k.box(own[0] if own else surface, c, size, m)
    lo, hi = [[f(c[i] + q * size[i] / 2 for c, size, *_ in boxes) for i in range(3)] for f, q in ((min, -1), (max, 1))]
    return cast(s, draw, scatter(s.rng, lo, hi, pieces), bars, joint, m, keep)


def broken(e, keep):
    """Takes shards out of an element: what is left ends in broken faces."""
    middle = lambda part: sum(part.hull, Vector()) / len(part.hull)
    stay = [i for i, part in enumerate(e.shards) if keep(middle(part))]
    assert stay, "nothing is left"
    parts = [e.shards[i] for i in stay]
    cuts = [(j, sum(poly[0], Vector()) / len(poly[0])) for j, part in enumerate(parts) for poly in part.polys if poly[4] and poly[2] != "rebar"]
    e.whole.polys = []
    for j, part in enumerate(parts):
        for n, (pts, uvs, surf, smooth, cut) in enumerate(part.polys):
            mid = sum(pts, Vector()) / len(pts)
            if cut and (surf == "rebar" or any(o != j and (c - mid).length < 2e-3 for o, c in cuts)): continue
            part.polys[n] = (pts, uvs, surf, smooth, False)
            e.whole.polys.append(part.polys[n])
    e.whole.hull = [p for part in parts for p in part.hull]
    e.whole.volume = sum(part.volume for part in parts)
    e.shards = parts
    e.inner = [(stay.index(a), stay.index(b), area, mid) for a, b, area, mid in e.inner if a in stay and b in stay]


def rebars(s, pairs, r=0.013, joint=1.0):
    """Bare bars that hang out of broken concrete, each a bent line of points."""
    for points in pairs: s.solid("metal", lambda k: k.tube("steel_dark", [Vector(p) for p in points], r, 5, end="steel_dark"), 1, 1.0, joint)


def rubble(s, x0, x1, y0, y1, z, count, size=(0.18, 0.5), surface="concrete"):
    """Lumps that lie about on the floor."""
    for i in range(count):
        a = [s.rng.uniform(*size) for _ in range(3)]
        a[2] *= 0.6
        m = place(s.rng.uniform(x0, x1), s.rng.uniform(y0, y1), z + a[2] * 0.42, s.rng.uniform(0, 180), s.rng.uniform(-9, 9), s.rng.uniform(-9, 9))
        s.solid("concrete" if surface != "brick_white" else "brick", lambda k: k.box(surface, (0, 0, 0), a, m, jitter=min(a) * 0.2), 1, joint=0.5)


# ---------------------------------------------------------------- press shop

def funnel(k, surface, c, low, up, z0, z1, t=0.03):
    """Four sloping plates from a square `low` wide at z0 to one `up` wide at z1."""
    for q in range(4):
        m = T4(c) @ rot(90 * q, "Z")
        def face(d, e): return [m @ Vector((x * (r - d) * e, -(r - d), z)) for r, z in ((low / 2, z0), (up / 2, z1)) for x in (-1, 1)]
        a = face(0.0, 0.985); b = face(t, 0.985)
        o = [a[0], a[1], a[3], a[2]]; i = [b[0], b[1], b[3], b[2]]
        k.quad(surface, o); k.quad(surface, i[::-1])
        for j in range(4): n = (j + 1) % 4; k.quad(surface, [o[n], o[j], i[j], i[n]])


def clay_press(s, m):
    """Extruder: motor and gearbox at -X, hopper over the barrel, a column of clay comes out at +X onto a cutting table."""
    metal = lambda draw, n=1, fill=0.4, seeds=None: s.solid("metal", draw, n, fill, seeds=[m @ Vector(p) for p in seeds] if seeds else None)
    at = lambda *p: m @ Vector(p)
    green = "machine_green"
    metal(lambda k: [k.box("steel_dark", (-0.45, q * 0.46, 0.14), (4.7, 0.16, 0.28), m) for q in (-1, 1)] + [k.box("steel_dark", (x, 0, 0.16), (0.16, 0.74, 0.2), m) for x in (-2.3, -0.9, 0.5, 1.6)], 4, 0.5, along((-2.6, 0, 0.1), (1.8, 0, 0.1), 4))
    def gearbox(k):
        k.box(green, (-1.35, 0, 0.88), (1.0, 1.0, 1.18), m); k.box(green, (-1.35, 0, 1.5), (1.1, 1.1, 0.05), m); k.box(green, (-1.35, 0, 0.85), (1.12, 1.12, 0.06), m)
        for x in (-1.72, -0.98): k.log("steel_dark", at(x, -0.62, 1.12), at(x, -0.5, 1.12), 0.17, "steel_dark", 10, 0)
    metal(gearbox, 4, 0.5)
    def wheel(k):  # flywheel with six openings, rim and spokes
        for i in range(12):
            a, b = [math.radians(30 * (i + q)) for q in (0, 1)]
            bar(k, "iron", (-1.72 + 0.62 * math.cos(a), -0.80, 1.12 + 0.62 * math.sin(a)), (-1.72 + 0.62 * math.cos(b), -0.80, 1.12 + 0.62 * math.sin(b)), 0.16, 0.1, (0, 0, 1) if i % 6 not in (2, 3) else (1, 0, 0), m)
        for i in range(3): bar(k, "iron", *[(-1.72 + q * 0.56 * math.cos(i * math.pi / 3 + 0.3), -0.80, 1.12 + q * 0.56 * math.sin(i * math.pi / 3 + 0.3)) for q in (-1, 1)], 0.05, 0.09, (0, 1, 0), m)
        k.log("steel_dark", at(-1.72, -0.95, 1.12), at(-1.72, -0.62, 1.12), 0.09, "steel_dark", 8, 0)
    metal(wheel, 3, 0.8)
    metal(lambda k: [k.log(green, at(-2.95, -0.55, 0.52), at(-2.95, 0.35, 0.52), 0.3, green, 12, 0), k.box("steel_dark", (-2.95, -0.1, 0.14), (0.7, 0.9, 0.26), m), k.log("iron", at(-2.95, -0.88, 0.52), at(-2.95, -0.72, 0.52), 0.16, "iron", 10, 0)], 2, 0.6)
    metal(lambda k: [bar(k, "rubber", (-2.95, -0.8, 0.52 + q * 0.155), (-1.72, -0.8, 1.12 + q * 0.66), 0.1, 0.012, m=m) for q in (-1, 1)], 2, 0.6)  # belt
    def barrel(k):
        k.log(green, at(-0.84, 0, 0.92), at(1.35, 0, 0.92), 0.42, green, 14, 0)
        for x in (-0.76, 0.42, 1.28): k.log("steel_dark", at(x - 0.04, 0, 0.92), at(x + 0.04, 0, 0.92), 0.52, "steel_dark", 14, 0)
        for x in (-0.55, 1.0): k.box(green, (x, 0, 0.4), (0.14, 0.7, 0.24), m)
    metal(barrel, 4, 0.35, along((-0.8, 0, 0.9), (1.35, 0, 0.9), 4))
    metal(lambda k: funnel(k, "rust", m @ Vector((-0.2, 0, 0)), 0.7, 1.35, 1.27, 2.15), 4, 1.0)
    metal(lambda k: [k.box("rust", (-0.2 + q * 0.62, w * 0.62, 1.17), (0.06, 0.06, 1.78), m) for q in (-1, 1) for w in (-1, 1)], 4, 0.6)
    def mouth(k):
        a = [at(1.36, y, z) for y, z in ((-0.4, 0.62), (0.4, 0.62), (0.4, 1.22), (-0.4, 1.22))]
        b = [at(1.85, y, z) for y, z in ((-0.17, 0.86), (0.17, 0.86), (0.17, 1.02), (-0.17, 1.02))]
        k.quad(green, a[::-1]); k.quad(green, b)
        for i in range(4): j = (i + 1) % 4; k.quad(green, [a[i], a[j], b[j], b[i]])
    metal(mouth, 1, 0.6)
    s.solid("brick", lambda k: k.box("clay", (2.62, 0, 0.94), (1.5, 0.26, 0.13), m), 5, seeds=[m @ p for p in along((1.9, 0, 0.94), (3.4, 0, 0.94), 5)], joint=0.6)
    blocks(s, "brick", "clay", [(3.52 + i * 0.12, 0, 0.94) for i in range(6)], (0.09, 0.26, 0.13), m)
    def table(k):
        for q in (-1, 1): k.box("rust", (3.2, q * 0.3, 0.80), (2.5, 0.06, 0.1), m)
        for x in (2.1, 4.3):
            for q in (-1, 1): k.box("rust", (x, q * 0.3, 0.42), (0.07, 0.07, 0.66), m)
        for i in range(9): k.log("iron", at(2.05 + i * 0.28, -0.26, 0.838), at(2.05 + i * 0.28, 0.26, 0.838), 0.035, "iron", 6, 0)
    metal(table, 4, 0.5, along((2.0, 0, 0.7), (4.4, 0, 0.7), 4))
    metal(lambda k: [*(k.box("crane_yellow", (3.42, q * 0.34, 1.16), (0.06, 0.05, 0.62), m) for q in (-1, 1)), k.box("crane_yellow", (3.42, 0, 1.49), (0.08, 0.8, 0.05), m), *(k.box("wire", (3.42, y, 1.15), (0.006, 0.006, 0.62), m) for y in (-0.1, 0.1))], 2, 0.5)


def conveyor(s, a, b, legs, w=0.6, load=()):
    """Belt conveyor from a up to b: channels, belt, idlers, trestles that stand at the given shares of its length."""
    a, b = Vector(a), Vector(b)
    m, length = aim(a, b)
    metal = lambda draw, n=1, fill=0.4, seeds=None: s.solid("metal", draw, n, fill, 0.9, seeds=seeds)
    cut = lambda n: along(a, b, n)
    for q in (-1, 1): metal(lambda k: [k.box("rust", (0, q * (w / 2 + 0.07), 0), (length, 0.035, 0.18), m)], 5, 0.9, cut(5))
    metal(lambda k: [k.box("rust", (-length / 2 + (i + 0.5) * length / 7, 0, -0.03), (0.06, w + 0.09, 0.08), m) for i in range(7)], 7, 0.6, cut(7))
    for x, r in ((-length / 2 + 0.12, 0.13), (length / 2 - 0.12, 0.16)): metal(lambda k: k.log("iron", m @ Vector((x, -w / 2 - 0.05, 0)), m @ Vector((x, w / 2 + 0.05, 0)), r, "steel_dark", 10, 0), 1, 0.5)
    metal(lambda k: [k.box("rubber", (0, 0, 0.115), (length - 0.1, w, 0.014), m), k.box("rubber", (0, 0, -0.13), (length - 0.3, w, 0.012), m)], 6, 1.0, cut(6))
    metal(lambda k: [k.log("steel_dark", m @ Vector((x, -w / 2 - 0.05, 0.075)), m @ Vector((x, w / 2 + 0.05, 0.075)), 0.033, "steel_dark", 6, 0) for x in [-length / 2 + 0.6 + i * (length - 1.2) / 8 for i in range(9)]], 5, 0.6, cut(5))
    metal(lambda k: [k.box("machine_green", (length / 2 - 0.3, w / 2 + 0.27, 0.03), (0.46, 0.34, 0.3), m), k.box("steel_dark", (length / 2 - 0.3, w / 2 + 0.12, -0.13), (0.6, 0.12, 0.06), m)], 1, 0.6)
    for share in legs:
        p = a.lerp(b, share)
        def trestle(k):
            for q in (-1, 1): bar(k, "rust", (p.x, p.y + q * (w / 2 + 0.24), 0.08), (p.x, p.y + q * (w / 2 + 0.07), p.z - 0.09), 0.07, 0.07, (1, 0, 0))
            for z in (0.3, 0.75): h = 0.08 + (p.z - 0.17) * z; k.box("rust", (p.x, p.y, h), (0.05, w + 0.42 - 0.3 * z, 0.05))
        metal(trestle, 3 if p.z > 1.4 else 1, 0.5)
    for x, y, size in load: s.solid("brick", lambda k: k.box("clay", (x * length / 2, y, 0.12 + size * 0.4), (size * 1.3, size, size * 0.8), m, jitter=size * 0.16), 1, joint=0.4)


def drying_rack(s, m, w=2.2, d=0.66, levels=3, bricks="brick_raw", gone=0.25):
    """Steel rack with raw bricks on boards."""
    h = 0.28 + (levels - 1) * 0.62 + 0.5
    def frame(k):
        for x in (-1, 1):
            for y in (-1, 1): k.box("rust", (x * (w / 2 + 0.03), y * (d / 2 - 0.03), h / 2), (0.05, 0.05, h), m)
            for i in range(levels): k.box("rust", (x * (w / 2 + 0.03), 0, 0.2 + i * 0.62), (0.04, d - 0.12, 0.05), m)
        bar(k, "rust", (-w / 2 - 0.03, d / 2 + 0.005, 0.1), (w / 2 + 0.03, d / 2 + 0.005, h - 0.08), 0.02, 0.05, (0, 0, 1), m)
    s.solid("metal", frame, 4, 0.4)
    for i in range(levels):
        z = 0.2 + i * 0.62
        for q in (-1, 1): s.timber("wood_old", (0, q * d / 4, z + 0.04), (w + 0.09, d / 2 - 0.02, 0.028), m, pieces=2, joint=0.8)
        lots = [((x - 1.5) * w / 4, 0, z + 0.057 + 0.13) for x in range(4) if s.rng.random() > gone]
        if lots: blocks(s, "brick", bricks, lots, (w / 4 - 0.06, d - 0.08, 0.262), m, 0.7)
    return h


def cabin(s, m, w, d, h, sill=0.95, paint="paint_blue"):
    """Glazed booth without a floor: sheet below, panes above; the way in is at the +X end of the front (-Y)."""
    metal = lambda draw, n=1, fill=0.3: s.solid("metal", draw, n, fill, 0.8)
    door = 1.0
    posts = [(-w / 2, -d / 2), (w / 2 - door, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (0, d / 2), (-w / 2, d / 2)]
    s.solid("metal", lambda k: [k.box("steel_dark", (x, y, h / 2), (0.06, 0.06, h), m) for x, y in posts], 6, 0.4, 0.8, seeds=[m @ Vector((x, y, h / 2)) for x, y in posts])
    runs = [((-w / 2, -d / 2), (w / 2 - door, -d / 2), 2), ((w / 2, -d / 2), (w / 2, d / 2), 2), ((0, d / 2), (-w / 2, d / 2), 1), ((w / 2, d / 2), (0, d / 2), 1), ((-w / 2, d / 2), (-w / 2, -d / 2), 2)]
    for a, b, n in runs:
        at, length = aim((*a, 0), (*b, 0)); at = m @ at
        inner = length - 0.064
        metal(lambda k: [k.box(paint, (0, 0, sill / 2 + 0.01), (inner, 0.03, sill - 0.02), at), *(k.box("steel_dark", (0, 0, z), (inner, 0.05, 0.05), at) for z in (sill + 0.025, h - 0.025))], 2, 0.35)
        for i in range(n):
            if s.rng.random() < 0.7: s.glass(((i + 0.5) * inner / n - inner / 2, 0, (sill + h) / 2), (inner / n - 0.02, 0.006, h - sill - 0.11), at, pieces=5, joint=0.5)
    metal(lambda k: k.box("rust", (0, 0, h + 0.03), (w + 0.3, d + 0.3, 0.05), m), 4, 0.3)


# ---------------------------------------------------------------- office

def grid_wall(s, material, m, xs, zs, thick, holes=(), front="panel", back="plaster_white", density=0.9, bevel=0.0, joint=1.0, bars=(), edge=None):
    """Wall panel with openings, X along, Z up, front to -Y. xs, zs: lines of a grid, holes: cells (column, row) left out;
    front, back: surface or function (column, row) -> surface. bevel: slanted edge that draws the joint between panels;
    edge: surface of the narrow sides; bars: (y, z) of the steel. Every pier and lintel is an element of its own: a shard
    that reached round a corner would close the opening to whoever walks through."""
    nx, nz = len(xs) - 1, len(zs) - 1
    gaps = [[j for j in range(nz) if (i, j) in holes] for i in range(nx)]
    out, i = [], 0
    while i < nx:
        k = i
        while k < nx and gaps[k] == gaps[i]: k += 1
        j = 0
        for stop in [*gaps[i], nz]:
            if stop > j: out.append(wall_slab(s, material, m, xs, zs, (i, k, j, stop), thick, front, back, density, bevel, joint, bars, edge))
            j = stop + 1
        i = k
    return out


def wall_slab(s, material, m, xs, zs, part, thick, front, back, density, bevel, joint, bars, edge):
    """Cells (from column, to, from row, to) of a grid_wall."""
    i0, i1, j0, j1 = part
    nx, nz = len(xs) - 1, len(zs) - 1
    skin = lambda f, i, j: f(i, j) if callable(f) else f
    du, dv = s.rng.random() * 3, s.rng.random() * 3
    def at(i, j, y):
        x, z = xs[i], zs[j]
        if y < 0: x += bevel * ((i == 0) - (i == nx)); z += bevel * ((j == 0) - (j == nz))
        return m @ Vector((x, y * thick / 2, z))
    def draw(k):
        for i in range(i0, i1):
            for j in range(j0, j1):
                uv = [(xs[a] / TILE + du, zs[b] / TILE + dv) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
                k.quad(skin(front, i, j), [at(i, j, -1), at(i + 1, j, -1), at(i + 1, j + 1, -1), at(i, j + 1, -1)], uv)
                k.quad(skin(back, i, j), [at(i + 1, j, 1), at(i, j, 1), at(i, j + 1, 1), at(i + 1, j + 1, 1)], [uv[1], uv[0], uv[3], uv[2]])
                for last, a, b in ((j == j0, (i + 1, j), (i, j)), (i == i1 - 1, (i + 1, j + 1), (i + 1, j)), (j == j1 - 1, (i, j + 1), (i + 1, j + 1)), (i == i0, (i, j), (i, j + 1))):
                    if not last: continue
                    w, l = [(xs[p[0]] if a[1] == b[1] else zs[p[1]]) / TILE for p in (a, b)]
                    k.quad(edge or skin(front, i, j), [at(*a, -1), at(*a, 1), at(*b, 1), at(*b, -1)], [(w, 0), (w, thick / TILE), (l, thick / TILE), (l, 0)])
    lo, hi = Vector((xs[i0], 0, zs[j0])), Vector((xs[i1], 0, zs[j1]))
    pieces = max(2, round((hi.x - lo.x) * (hi.z - lo.z) * density))
    k = s._kit(); draw(k)
    rods = [(m @ Vector((lo.x, y, z)), m @ Vector((hi.x, y, z)), 0.008) for y, z in bars if lo.z + 0.05 < z < hi.z - 0.05]
    return s._add(voronoi(k, material, scatter(s.rng, lo, hi, pieces, m), rods=rods), joint)


def prism(k, surface, outline, y0, y1, m):
    """Convex outline (x, z), counter-clockwise seen from the front, drawn out from y0 (front) to y1."""
    f = [m @ Vector((x, y0, z)) for x, z in outline]; g = [m @ Vector((x, y1, z)) for x, z in outline]
    uv = [(x / TILE, z / TILE) for x, z in outline]
    k.quad(surface, f, uv); k.quad(surface, g[::-1], uv[::-1])
    for i in range(len(f)): j = (i + 1) % len(f); k.quad(surface, [f[i], g[i], g[j], f[j]], [(0, 0), (0, 0.02), (0.1, 0.02), (0.1, 0)])


def relief(s, m, shapes, thick=0.035):
    """Coloured slabs of an ornament on a wall, every one a shard: shapes are (surface, outline)."""
    seeds = [m @ Vector((sum(p[0] for p in o) / len(o), -thick / 2, sum(p[1] for p in o) / len(o))) for _, o in shapes]
    e = s.solid("concrete", lambda k: [prism(k, c, o, -thick, 0, m) for c, o in shapes], len(shapes), seeds=seeds, joint=0.8)
    assert len(e.shards) >= len(shapes)


def flight(s, m, count=9, rise=0.16, run=0.25, w=1.32, rail=1):
    """Stair flight that goes up towards +Y from the origin; one more rise leads onto the landing. rail: side of it."""
    top = (count * run, count * rise)
    slope = math.hypot(*top); ang = math.atan2(top[1], top[0])
    tilt = m @ rot(math.degrees(ang), "X")
    precast(s, "concrete", [((0, slope / 2, -0.062), (w, slope, 0.12))], tilt, 5, [((x, 0, -0.09), (x, slope, -0.09)) for x in (-0.4, 0, 0.4)])
    def draw(k):
        for i in range(count):
            y, z, e = i * run, i * rise, 0.001
            f, g = [[m @ Vector((x, *p)) for p in ((y + e, z + 0.002), (y + run - e, z + rise - 0.001), (y + e, z + rise))] for x in (-w / 2, w / 2)]
            k.quad("concrete", g); k.quad("concrete", f[::-1])
            k.quad("concrete", [f[1], g[1], g[2], f[2]]); k.quad("concrete", [f[2], g[2], g[0], f[0]]); k.quad("concrete", [f[0], g[0], g[1], f[1]])
    cast(s, draw, [(0, (i + 0.35) * run, (i + 0.7) * rise) for i in range(count)], m=m)
    if rail:
        x = rail * (w / 2 - 0.04)
        def rails(k):
            for i in (0, 4, 8): k.box("rust", (x, (i + 0.45) * run, i * rise + rise + 0.425), (0.035, 0.035, 0.85), m)
            for h in (0.42, 0.86): bar(k, "wood_old" if h > 0.5 else "rust", (x, 0.02, h + 0.12), (x, top[0] - 0.02, top[1] + h + 0.1), 0.05, 0.04, m=m)
        s.solid("metal", rails, 3, 0.4, 0.8, seeds=[m @ p for p in along((x, 0, 0.6), (x, *top), 3)])


def radiator(s, m, n=5):
    """Cast iron radiator with its pipe; back to +Y, on the wall."""
    def draw(k):
        for i in range(n):
            x = (i - (n - 1) / 2) * 0.095
            prism(k, "paint_white", [(x - 0.046, 0.06), (x, -0.07), (x + 0.046, 0.06)], -0.70, -0.14, m @ rot(-90, "X"))
        k.box("paint_white", (0, 0.03, 0.17), (n * 0.095 + 0.15, 0.05, 0.05), m)
        k.box("paint_white", (n * 0.0475 + 0.09, 0.03, 1.36), (0.035, 0.035, 2.32), m)
    s.solid("metal", draw, 2, 0.45, 0.8)


def desk(s, m, w=1.3, d=0.66, surface="wood_old", pulled=None):
    """Writing desk: drawers on the right as one sits at it (from -Y)."""
    pulled = s.rng.randrange(3) if pulled is None else pulled
    def draw(k):
        k.box(surface, (0, 0, 0.745), (w, d, 0.03), m)
        k.box(surface, (-w / 2 + 0.03, 0, 0.36), (0.03, d - 0.08, 0.735), m)
        k.box(surface, (w / 2 - 0.23, 0.02, 0.385), (0.40, d - 0.1, 0.685), m)
        for i in range(2):
            out = 0.16 if i == pulled else 0.0
            k.box("wood_raw", (w / 2 - 0.23, -d / 2 + 0.039 - out / 2, 0.22 + i * 0.33), (0.37, 0.02 + out, 0.31), m)
    s.solid("wood", draw, 4, 0.7, 0.8)


def chair(s, m, surface="wood_old"):
    """One sits on it looking towards +Y."""
    def draw(k):
        k.box(surface, (0, 0, 0.45), (0.42, 0.42, 0.035), m)
        for x in (-1, 1):
            k.box(surface, (x * 0.18, 0.17, 0.215), (0.045, 0.045, 0.43), m); k.box(surface, (x * 0.18, -0.225, 0.45), (0.045, 0.028, 0.9), m)
        k.box(surface, (0, -0.225, 0.78), (0.31, 0.02, 0.2), m)
    s.solid("wood", draw, 2, 0.8, 0.7)


def cabinet(s, m, w=0.9, d=0.42, h=1.9, surface="wood_old", front=None, material="wood", open_=0.0):
    """Cupboard with its back to +Y; one door may stand open."""
    front = front or surface
    def draw(k):
        k.box(surface, (0, 0.012, h / 2), (w, d - 0.024, h), m)
        k.box(front, (-w / 4, -d / 2 - 0.001, h / 2), (w / 2 - 0.012, 0.022, h - 0.08), m)
        k.box(front, (w / 4 - 0.006, 0, h / 2), (w / 2 - 0.012, 0.022, h - 0.08), m @ T4((w / 4, -d / 2 - 0.001, 0)) @ rot(-open_, "Z") @ T4((-w / 4, 0, 0)))
    s.solid(material, draw, 4, 0.25 if material == "wood" else 0.12, 0.7)


def folder_shelf(s, m, w=1.1, d=0.32, h=2.0, levels=4, full=0.85):
    """Open shelves with office files, back to +Y."""
    step = (h - 0.12) / levels
    def frame(k):
        for q in (-1, 1): k.box("wood_old", (q * (w / 2 - 0.012), 0, h / 2), (0.024, d, h), m)
        for i in range(levels + 1): k.box("wood_old", (0, 0, 0.08 + i * step), (w - 0.05, d - 0.01, 0.022), m)
    s.solid("wood", frame, 5, 1.0, 0.8)
    for i in range(levels):
        z, x, files = 0.092 + i * step, -w / 2 + 0.03, []
        while x < w / 2 - 0.18:
            t = s.rng.uniform(0.10, 0.17)
            if s.rng.random() < full: files.append((s.rng.choice(("paint_brown", "paint_red", "paint_grey", "cloth", "paint_blue", "wood_raw")), x + t / 2, t, s.rng.uniform(0.26, 0.36)))
            x += t + 0.003
        if files: s.solid("wood", lambda k: [k.box(c, (x, -0.01, z + tall / 2), (t - 0.004, 0.23, tall), m) for c, x, t, tall in files], 2, 0.6, 0.5, seeds=[m @ Vector((q * w / 4, 0, z + 0.1)) for q in (-1, 1)])


def lockers(s, m, n=5, h=1.75):
    """Row of steel lockers with their back to +Y."""
    def draw(k):
        for i in range(n):
            x = (i - (n - 1) / 2) * 0.36
            k.box("paint_grey", (x, 0, h / 2 + 0.05), (0.352, 0.46, h - 0.1), m); k.box("paint_blue", (x, -0.241, h / 2 + 0.05), (0.32, 0.018, h - 0.16), m)
            k.box("steel_dark", (x + 0.12, -0.258, h * 0.55), (0.02, 0.014, 0.1), m)
    s.solid("metal", draw, n, 0.1, 0.7, seeds=[m @ Vector(((i - (n - 1) / 2) * 0.36, 0, h / 2)) for i in range(n)])


def basin(s, m):
    """Wash basin on the wall (+Y) with its tap and waste pipe."""
    def draw(k):
        k.box("paint_white", (0, 0, 0.80), (0.5, 0.4, 0.05), m)
        for q in (-1, 1): k.box("paint_white", (q * 0.23, 0, 0.87), (0.04, 0.4, 0.09), m); k.box("paint_white", (0, q * 0.18, 0.87), (0.42, 0.04, 0.09), m)
        k.box("rust", (0, 0.1, 0.42), (0.05, 0.05, 0.7), m); k.box("rust", (0, 0.13, 1.03), (0.03, 0.12, 0.03), m)
    s.solid("concrete", draw, 2, 0.8, 0.7)


def door_leaf(s, m, w, h, opened=0.0, surface="paint_white", glazed=False):
    """Leaf on hinges at the origin, closed along +X; opened swings it towards -Y."""
    m = m @ rot(-opened, "Z")
    z = h * 0.55 if glazed else h
    def draw(k):
        if glazed:
            k.box(surface, (w / 2, 0, z / 2), (w, 0.04, z), m)
            for x in (0.05, w - 0.05): k.box(surface, (x, 0, (z + h) / 2), (0.1, 0.04, h - z), m)
            k.box(surface, (w / 2, 0, h - 0.06), (w - 0.2, 0.04, 0.12), m)
        else:
            k.box(surface, (w / 2, 0, h / 2), (w, 0.036, h), m)
            k.box(surface, (w / 2, -0.022, h * 0.5), (w - 0.24, 0.008, h - 0.26), m)
        k.box("steel_dark", (w - 0.07, -0.045, 1.02), (0.025, 0.05, 0.12), m)
    s.solid("wood", draw, 3, 1.0, 0.7)
    if glazed and s.rng.random() < 0.7: s.glass((w / 2, 0, (z + h - 0.12) / 2), (w - 0.21, 0.006, h - z - 0.13), m, pieces=4, joint=0.5)


def tube_lamp(s, m, hang=0.0):
    """Ceiling light; hang: degrees that one end has come down by."""
    m = m @ T4((-0.6, 0, 0)) @ rot(hang, "Y")
    s.solid("metal", lambda k: [k.box("paint_white", (0.6, 0, -0.03), (1.24, 0.2, 0.05), m), k.box("wall_white", (0.6, 0, -0.07), (1.16, 0.09, 0.03), m)], 1, 0.2, 0.6)
