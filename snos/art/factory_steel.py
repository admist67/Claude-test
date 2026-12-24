"""Shapes that the yard of the brickworks is put together from: rolled steel, pipes, wheels, plates,
broken concrete. Low in triangles on purpose: many of these things stand in view at once.
Units are metres, Z up, like everywhere in art/."""
import math
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import tessellate_polygon
from fracture import Element, Part, voronoi
from kit import TILE, place

O = Matrix.Identity(4)
UP = Vector((0, 0, 1))
T4 = Matrix.Translation


def rot(deg, axis): return Matrix.Rotation(math.radians(deg), 4, axis)


# ---------------------------------------------------------------- drawing into a kit

def frame(a, b, up=UP):
    """Axes of a bar from a to b (X across, Y along, Z as near to `up` as it goes) and its length."""
    a, b, up = Vector(a), Vector(b), Vector(up)
    along = (b - a).normalized()
    if abs(along.dot(up)) > 0.97: up = Vector((0, 1, 0)) if abs(along.y) < 0.9 else Vector((1, 0, 0))
    side = along.cross(up).normalized()
    m = Matrix((side, along, side.cross(along))).transposed().to_4x4()
    m.translation = (a + b) / 2
    return m, (b - a).length


def plate(k, surface, center, size, m=O, **kw):
    """Box whose stains run down and go on from one plate to the next."""
    k.box(surface, center, size, m, masonry=True, **kw)


def bar(k, surface, a, b, w, h, up=UP):
    """Straight bar, w across and h high."""
    m, length = frame(a, b, up)
    k.box(surface, (0, 0, 0), (w, length, h), m)


def rolled(k, surface, outline, a, b, up=UP):
    """Steel profile drawn out from a to b. outline: (across, up)."""
    m, length = frame(a, b, up)
    ends = [[m @ Vector((x, y, z)) for x, z in outline] for y in (-length / 2, length / 2)]
    run, off = [0.0], k.rng.random() * 3
    for p, q in zip(outline, outline[1:] + outline[:1]): run.append(run[-1] + math.dist(p, q) / TILE)
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        k.quad(surface, [ends[0][i], ends[0][j], ends[1][j], ends[1][i]], [(run[i], off), (run[i + 1], off), (run[i + 1], off + length / TILE), (run[i], off + length / TILE)])
    flat = [(x / TILE, z / TILE) for x, z in outline]
    k.quad(surface, ends[0][::-1], flat[::-1]); k.quad(surface, ends[1], flat)


def angle(w, t=0.012): return [(0, 0), (w, 0), (w, t), (t, t), (t, w), (0, w)]
def channel(w, h, t=0.014): return [(0, -h / 2), (w, -h / 2), (w, -h / 2 + t), (t, -h / 2 + t), (t, h / 2 - t), (w, h / 2 - t), (w, h / 2), (0, h / 2)]
def ibeam(w, h, t=0.016): return [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, -h / 2 + t), (t / 2, -h / 2 + t), (t / 2, h / 2 - t), (w / 2, h / 2 - t), (w / 2, h / 2), (-w / 2, h / 2), (-w / 2, h / 2 - t), (-t / 2, h / 2 - t), (-t / 2, -h / 2 + t), (-w / 2, -h / 2 + t)]


def ribbed(w, waves, depth, thick=0.005):
    """Outline of a trapezoidal steel sheet of width w for rolled(): waves stand out by `depth`."""
    p = w / waves; top = []
    for i in range(waves):
        x = -w / 2 + i * p
        top += [(x, 0), (x + p * 0.32, 0), (x + p * 0.5, depth), (x + p * 0.82, depth)]
    top.append((w / 2, 0))
    return [(x, z - thick) for x, z in top] + top[::-1]


def pipe(k, surface, points, r, sides=6, end=None):
    """Round pipe through the points with mitred bends."""
    points = [Vector(p) for p in points]
    ways = [(b - a).normalized() for a, b in zip(points, points[1:])]
    side = ways[0].cross(UP if abs(ways[0].z) < 0.9 else Vector((1, 0, 0))).normalized()
    rings, run = [], [0.0]
    for i, p in enumerate(points):
        before, after = ways[max(i - 1, 0)], ways[min(i, len(ways) - 1)]
        cut = (before + after).normalized()
        top = side.cross(before)
        ring = []
        for q in range(sides):
            a = math.tau * (q + 0.5) / sides
            v = (side * math.cos(a) + top * math.sin(a)) * r
            ring.append(p + v - before * (v.dot(cut) / before.dot(cut)))
        rings.append(ring)
        side = before.rotation_difference(after) @ side
        if i: run.append(run[-1] + (p - points[i - 1]).length)
    loft(k, surface, rings, sides > 4, end, run)


def loft(k, surface, rings, smooth=False, end=None, run=None, around=False):
    """Skin over rings of equally many points, closed at both ends. The grain runs along, or
    around if asked: stains have to run down a bonnet that lies."""
    n = len(rings[0]); wide = [0.0]
    big = max(rings, key=lambda r: sum((r[i] - r[i - 1]).length for i in range(n)))
    for i in range(n): wide.append(wide[-1] + (big[(i + 1) % n] - big[i]).length / TILE)
    run = run or [0.0]
    if len(run) < len(rings):
        for a, b in zip(rings, rings[1:]): run.append(run[-1] + (b[0] - a[0]).length)
    for ra, rb, u0, u1 in zip(rings, rings[1:], run, run[1:]):
        for i in range(n):
            j = (i + 1) % n
            uv = [(wide[i], u0 / TILE), (wide[i + 1], u0 / TILE), (wide[i + 1], u1 / TILE), (wide[i], u1 / TILE)]
            k.quad(surface, [ra[i], ra[j], rb[j], rb[i]], [(b, a) for a, b in uv] if around else uv, smooth)
    mid = sum(big, Vector()) / n
    for ring, turn in ((rings[0], -1), (rings[-1], 1)):
        a = (ring[1] - ring[0]).normalized(); b = (ring[-1] - ring[0]); b = (b - a * b.dot(a)).normalized()
        uv = [((p - mid).dot(a) / TILE, (p - mid).dot(b) / TILE) for p in ring]
        k.quad(end or surface, ring[::turn], uv[::turn])


def turned(k, surface, profile, sides=12, m=O):
    """Turned body like Kit.lathe, but lids and floors stay flat and their edges sharp."""
    first = len(k.faces)
    k.lathe(surface, profile, sides, m=m)
    way = (m.to_3x3() @ UP).normalized()
    for i in range(first, len(k.faces)):
        p = [k.verts[v] for v in k.faces[i]]
        n = (p[1] - p[0]).cross(p[2] - p[0])
        if n.length > 1e-12 and abs(n.normalized().dot(way)) > 0.85: k.smooth[i] = False


def lying(x, y, z, axis="X"):
    """Place whose Z axis lies along X or Y: wheels, drums, barrels on their side."""
    return T4((x, y, z)) @ (rot(90, "Y") if axis == "X" else rot(-90, "X"))


# ---------------------------------------------------------------- elements

def sheet(s, surface, outline, a, b, up=UP, pieces=2, joint=1.0):
    """Ribbed steel sheet with its ribs along a-b, see ribbed()."""
    e = steel(s, lambda k: rolled(k, surface, outline, a, b, up), pieces, 0.5, joint)
    edgeless(e)
    return e


def steel(s, draw, pieces=1, fill=1.0, joint=1.0, seeds=None):
    return s.solid("metal", draw, pieces, fill, joint, seeds)


def ladder(s, surface, a, b, wide=0.42, step=0.4, pieces=1):
    """Steel ladder; both stringers and the rungs hold together."""
    a, b = Vector(a), Vector(b)
    axis, length = frame(a, b, Vector((0, -1, 0)))
    def draw(k):
        for q in (-1, 1): k.box(surface, (q * wide / 2, 0, 0), (0.035, length, 0.05), axis)
        n = max(1, round(length / step))
        for i in range(n): k.box(surface, (0, (i + 0.5) * length / n - length / 2, 0), (wide - 0.034, 0.024, 0.024), axis, skip=("-x", "+x"))
    return steel(s, draw, pieces)


def railing(s, surface, points, high=1.0, step=1.2):
    """Handrail with a middle rail and posts along the points."""
    points = [Vector(p) for p in points]
    def draw(k):
        for h in (high, high * 0.55): pipe(k, surface, [p + UP * h for p in points], 0.021, 4)
        for i, (a, b) in enumerate(zip(points, points[1:])):
            n = max(1, round((b - a).length / step))
            for j in range(n + (i == len(points) - 2)):
                p = a.lerp(b, j / n)
                bar(k, surface, p, p + UP * (high - 0.01), 0.035, 0.035)
    return steel(s, draw)


def lattice(s, surface, chords, bays, w, t=0.01, clusters=1, both=False):
    """Flat bars between two chords, given as (a0, a1) and (b0, b1): a post and a diagonal per bay,
    crossed ones if `both`. Every `clusters` bays make one shard."""
    (a0, a1), (b0, b1) = [[Vector(p) for p in c] for c in chords]
    flat = (a1 - a0).cross(b0 - a0).normalized()
    for first in range(0, bays, clusters):
        def draw(k):
            for i in range(first, min(first + clusters, bays)):
                p, q = a0.lerp(a1, i / bays), a0.lerp(a1, (i + 1) / bays)
                r, u = b0.lerp(b1, i / bays), b0.lerp(b1, (i + 1) / bays)
                if both:
                    bar(k, surface, p + flat * t, u + flat * t, w, t, flat); bar(k, surface, r - flat * t, q - flat * t, w, t, flat)
                else:
                    bar(k, surface, *((p, u) if i % 2 == 0 else (r, q)), w, t, flat)
                if i: bar(k, surface, p, r, w, t, flat)
        steel(s, draw)


def decal(element, surface, points, uvs=None):
    """Lays a flat patch on an element: on the whole one and on the shard it belongs to."""
    points = [Vector(p) for p in points]
    middle = sum(points, Vector()) / len(points)
    a = (points[1] - points[0]).normalized(); n = a.cross(points[-1] - points[0]).normalized(); b = n.cross(a)
    uvs = uvs or [((p - middle).dot(a) / TILE, (p - middle).dot(b) / TILE) for p in points]
    own = min(element.shards, key=lambda q: min((p - middle).length for p in [c for f in q.polys if not f[4] for c in (sum(f[0], Vector()) / len(f[0]),)]))
    for part in (element.whole, own): part.polys.append((points, uvs, surface, False, False))


def drop(element, test):
    """Takes faces out of the whole element that nobody gets to see; the shards keep theirs."""
    def middle(points): return sum(points, Vector()) / len(points)
    element.whole.polys = [p for p in element.whole.polys if not test(middle(p[0]), normal(p[0]))]


def upright(element):
    """Turns the grain of a round shell that lies on its side: stains run down, not along."""
    for part in (element.whole, *element.shards):
        part.polys = [(points, uvs if cut else [(v, u) for u, v in uvs], surface, smooth, cut) for points, uvs, surface, smooth, cut in part.polys]


def edgeless(element):
    """The whole sheet without its thin edges: they cost as much as the sheet and are not seen."""
    def area(points): return sum(((b - points[0]).cross(c - points[0]) for b, c in zip(points[1:], points[2:])), Vector()).length / 2
    element.whole.polys = [q for p in element.whole.polys for q in convex(p) if area(q[0]) > 0.0025]


def crumbled(s, material, draw, seeds, move, rods=(), joint=1.0, fill=1.0):
    """A solid that is broken already. move(i, middle) says where piece i went: a matrix, or None
    when it is gone. Every piece becomes an element of its own, so the cracks stay to be seen."""
    k = s._kit(); draw(k)
    for i, piece in enumerate(voronoi(k, material, seeds, rods=rods).shards):
        middle = sum(piece.hull, Vector()) / len(piece.hull)
        m = move(i, middle)
        if m is None: continue
        parts = [moved(piece, T4(middle) @ m @ T4(-middle)) for _ in range(2)]
        e = s._add(Element(material, 0, parts[0], [parts[1]]), joint)
        e.fill = fill


def moved(part, m):
    """Copy of a shard at another place; its broken faces count as skin now."""
    out = Part(); out.volume = part.volume
    out.polys = [([m @ p for p in pts], uvs, surface, smooth, surface == "rebar") for pts, uvs, surface, smooth, _ in part.polys]
    out.hull = [m @ p for p in part.hull]
    return out


# ---------------------------------------------------------------- before saving

def normal(points):
    n = Vector()
    for a, b in zip(points, points[1:] + points[:1]): n += a.cross(b)
    return n.normalized()


def finish(s):
    """Call before save(): cuts hollow faces into triangles and throws hidden ones away."""
    for e in s.elements:
        for part in [e.whole, *e.shards]: part.polys = [q for p in part.polys for q in convex(p)]
        # Sills and heads of openings in the wall's own brick: a surface less to draw.
        if e.material == "brick": repaint(e, "brick_core", e.whole.polys[0][2])
    hide_covered(s)
    return s


def repaint(element, old, new):
    """Another surface for the whole element; its shards keep theirs."""
    element.whole.polys = [(points, uvs, new if surface == old else surface, smooth, cut) for points, uvs, surface, smooth, cut in element.whole.polys]


def convex(poly):
    """The game draws faces as fans, which only works for convex ones."""
    points, uvs, surface, smooth, cut = poly
    n = normal(points); count = len(points)
    if count < 4 or all((points[i] - points[i - 1]).cross(points[(i + 1) % count] - points[i]).dot(n) > -1e-9 for i in range(count)): return [poly]
    out = []
    for t in tessellate_polygon([points]):
        if normal([points[i] for i in t]).dot(n) < 0: t = t[::-1]
        out.append(([points[i] for i in t], [uvs[i] for i in t], surface, smooth, cut))
    return out


def hide_covered(s):
    """A whole element never moves: what faces its neighbour or the ground is never seen. As soon
    as a joint between the two breaks, both are drawn as shards, which have all their faces."""
    trees = []
    for e in s.elements:
        points, faces = [], []
        for p in e.whole.polys: faces.append(range(len(points), len(points) + len(p[0]))); points += p[0]
        lo, hi = [Vector([f(p[i] for p in points) for i in range(3)]) for f in (min, max)]
        trees.append((BVHTree.FromPolygons(points, faces), lo, hi))
    for i, e in enumerate(s.elements):
        lo, hi = trees[i][1], trees[i][2]
        near = [t for j, t in enumerate(trees) if j != i and s.elements[j].material != "glass" and (e.inside or not s.elements[j].inside) and all(t[1][a] < hi[a] + 0.03 and t[2][a] > lo[a] - 0.03 for a in range(3))]
        e.whole.polys = [p for p in e.whole.polys if not covered(p[0], [t[0] for t in near])]


def covered(points, trees):
    n = normal(points); middle = sum(points, Vector()) / len(points)
    if n.z < -0.9 and max(p.z for p in points) < 0.02: return True
    spots = [middle] + [p.lerp(middle, 0.06) for p in points] + [((a + b) / 2).lerp(middle, 0.06) for a, b in zip(points, points[1:] + points[:1])]
    return all(any(hidden(p, n, t) for t in trees) for p in spots)


def hidden(spot, n, tree):
    """Something touches the skin here, or the spot lies inside another solid."""
    for start, far in ((spot - n * 0.004, 0.016), (spot + n * 0.0005, 30.0)):
        _, face, _, _ = tree.ray_cast(start, n, far)
        if face and (face.dot(n) < -0.9 if far < 1 else face.dot(n) > 0.01): return True
    return False
