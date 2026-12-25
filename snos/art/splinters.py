"""Second cut: big shards of a finished building get smaller pieces of their own, which the game
shows only once such a shard breaks. Works on the files that fracture.py wrote and leaves
everything in them as it is: python splinters.py ../buildings/linden …"""
import json, math, os, sys, zlib
from collections import defaultdict
import bpy  # brings mathutils along
import numpy as np
from mathutils import Vector
from mathutils.geometry import tessellate_polygon
from scipy.spatial import ConvexHull

TILE = 2.08
MATERIALS = ["brick", "wood", "concrete", "glass", "metal", "slate"]
CORE = {"brick": "brick_core", "wood": "wood_raw", "concrete": "concrete_core", "slate": "slate_core"}
# Longer than this it breaks once more, metres; into pieces about so long; not if smaller, cubic metres.
LONG = {"brick": 1.15, "wood": 1.45, "concrete": 1.0, "slate": 1.5}
AIM = {"brick": 0.7, "wood": 0.75, "concrete": 0.75, "slate": 0.9}
LEAST = {"brick": 0.02, "wood": 0.006, "concrete": 0.01, "slate": 0.004}
THICK, WIDE, LONG_LOG, AIM_LOG = 0.1, 0.6, 0.8, 0.5  # trunks, posts and beams break shorter than boards
MOST, DEPTH = 4, 2
MANY, HOUSE = 300, 1.4  # in a house of so many shards only longer ones break again
AGAIN = 1.5  # how much longer than that a piece must be to break a second time
SPLINTERY = 0.8  # how much a break in wood follows the grain
ROD_IN, ROD_OUT, RODS = 0.1, 0.08, 0.4  # rebar shows only where it sticks out of a break
V, N, T, U, C = slice(0, 3), slice(3, 6), slice(6, 10), slice(10, 12), slice(12, 16)


def is_loose(surface):
    """Not a closed solid: goes to one piece or the other as it is."""
    return surface in ("wire", "rope", "cable") or surface.startswith("leaves")


class Building:
    def __init__(self, folder):
        self.path = f"{folder}/{os.path.basename(os.path.normpath(folder))}"
        self.info = json.load(open(self.path + ".json"))
        self.raw = zlib.decompress(open(self.path + ".bin", "rb").read())

    def array(self, key, kind="<f4", width=1):
        at, size = self.info["arrays"][key][:2]
        a = np.frombuffer(self.raw[at:at + size], kind)
        return a.reshape(-1, width) if width > 1 else a


def clip(tris, origin, normal):
    """Keeps what is behind the plane. Returns triangles and the edges they were cut along."""
    d = (tris[:, :, V] - origin) @ normal
    d[np.abs(d) < 1e-6] = 0.0
    inside = d <= 0
    count = inside.sum(1)
    out, edges = [tris[count == 3]], []
    for n in (1, 2):
        for t, q in zip(tris[count == n], d[count == n]):
            k = int(np.argmax((q <= 0) == (n == 1)))  # the corner that is alone on its side
            a, b, c = t[k], t[(k + 1) % 3], t[(k + 2) % 3]
            p = a + (b - a) * (q[k] / (q[k] - q[(k + 1) % 3])); r = a + (c - a) * (q[k] / (q[k] - q[(k + 2) % 3]))
            if n == 1: out.append(np.stack([a, p, r])[None]); edges.append((p[V], r[V]))
            else: out.append(np.stack([p, b, c])[None]); out.append(np.stack([p, c, r])[None]); edges.append((r[V], p[V]))
    return np.concatenate(out), edges


class Weld:
    """Numbers points; those closer than a hair get the same number."""

    def __init__(self): self.points, self.names = [], {}

    def number(self, p):
        x, y, z = (int(math.floor(c / 4e-4 + 0.5)) for c in p)
        for key in ((x, y, z), *((x + i, y + j, z + k) for i in (-1, 0, 1) for j in (-1, 0, 1) for k in (-1, 0, 1))):
            if key in self.names: return self.names[key]
        self.names[x, y, z] = len(self.points); self.points.append(p)
        return self.names[x, y, z]


def chain(edges):
    """Directed edges -> closed loops, and whether all of them closed."""
    after = defaultdict(list)
    for i, j in edges:
        if i != j: after[i].append(j)
    loops, whole = [], True
    while after:
        start = next(iter(after)); loop, at = [start], start
        while True:
            if at not in after: whole = False; break
            to = after[at].pop()
            if not after[at]: del after[at]
            if to == start: break
            loop.append(to); at = to
        if len(loop) > 2: loops.append(loop)
    return loops, whole


def straighten(loop, points):
    """Drops what lies on a straight line between its neighbours."""
    while len(loop) > 3:
        for k in range(len(loop)):
            a, p, c = (points[loop[(k + s) % len(loop)]] for s in (-1, 0, 1))
            d = c - a; long = np.linalg.norm(d)
            if np.linalg.norm(np.cross(p - a, d)) < 4e-4 * long and -1e-6 < (p - a) @ d <= long * long:
                loop = loop[:k] + loop[k + 1:]; break
        else: break
    return loop


def fill_loops(loops, points, normal):
    u = np.cross(normal, [0, 0, 1.0] if abs(normal[2]) < 0.9 else [1.0, 0, 0]); u /= np.linalg.norm(u); v = np.cross(normal, u)
    loops = [q for q in (straighten(loop, points) for loop in loops) if len(q) > 2]
    flat, out = [i for loop in loops for i in loop], []
    for f in tessellate_polygon([[Vector((points[i] @ u, points[i] @ v, 0)) for i in loop] for loop in loops]) if loops else []:
        way = np.cross(points[flat[f[1]]] - points[flat[f[0]]], points[flat[f[2]]] - points[flat[f[0]]])
        if np.linalg.norm(way) > 1e-9: out.append([flat[i] for i in (f if way @ normal > 0 else f[::-1])])
    return out, u, v


def cap(edges, normal):
    """Closes the cut. Its triangles face along the normal."""
    weld = Weld()
    loops, whole = chain([(weld.number(a), weld.number(b)) for a, b in edges])
    faces, u, v = fill_loops(loops, weld.points, normal)
    t = np.zeros((len(faces), 3, 16)); t[:, :, N] = normal; t[:, :, T] = (*u, 1.0); t[:, :, C] = 0.8
    for tri, f in zip(t, faces):
        tri[:, V] = [weld.points[i] for i in f]; tri[:, U] = np.stack([tri[:, V] @ u, -(tri[:, V] @ v)], 1) / TILE * 1.7
    return t, whole


def tidy(tris):
    """Cutting leaves flat faces in slivers: puts every face together again out of as few triangles as it takes."""
    p = tris[:, :, V]; way = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); area = np.linalg.norm(way, axis=1)
    tris, way, area = tris[area > 1e-9], way[area > 1e-9], area[area > 1e-9]
    faces, out = defaultdict(list), []
    for k, (t, n) in enumerate(zip(tris, way / area[:, None])): faces[tuple(np.round([*(n * 50), n @ t[0, V] * 500]).astype(int))].append(k)
    for own in faces.values():
        if len(own) < 3: out.append(tris[own]); continue
        weld, looks, edges, clear = Weld(), {}, {}, True
        for t in tris[own]:
            f = [weld.number(q[V]) for q in t]
            for i, q in zip(f, t): clear &= np.abs(looks.setdefault(i, q)[N.start:U.stop] - q[N.start:U.stop]).max() < 0.02
            for e in zip(f, f[1:] + f[:1]):
                if e[::-1] in edges: del edges[e[::-1]]
                else: edges[e] = True
        loops, whole = chain(edges); normal = way[own].sum(0); normal /= np.linalg.norm(normal)
        new = fill_loops(loops, weld.points, normal)[0] if clear and whole else []
        new = np.array([[looks[i] for i in f] for f in new]).reshape(-1, 3, 16); q = new[:, :, V]
        same = abs(np.linalg.norm(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]), axis=1).sum() - area[own].sum()) < area[own].sum() * 0.01
        out.append(new if same and len(new) < len(own) else tris[own])
    return np.concatenate(out) if out else tris


def volume_of(tris):
    p = tris[:, :, V]
    return abs(np.einsum("ij,ij->i", p[:, 0], np.cross(p[:, 1], p[:, 2])).sum()) / 6


def hull_points(points, limit=14):
    p = np.unique(np.round(points, 4), axis=0)
    try: p = p[ConvexHull(p, qhull_options="QJ").vertices]
    except Exception: pass
    while len(p) > limit:  # drop the vertex that matters least
        c = p.mean(0); d = np.linalg.norm(p[:, None] - p[None], axis=-1) + np.eye(len(p)) * 9
        a, b = np.unravel_index(d.argmin(), d.shape)
        p = np.delete(p, a if np.linalg.norm(p[a] - c) < np.linalg.norm(p[b] - c) else b, 0)
    return p


class Piece:
    """solid: {surface: triangles}. loose: [(surface, triangles)]. rods: [(from, to, end is out, end is out)]."""

    def __init__(self, solid, loose, rods, volume):
        self.solid, self.loose, self.rods, self.volume = solid, loose, rods, volume
        self.points = np.concatenate([t[:, :, V].reshape(-1, 3) for t in solid.values()])
        self.hull = hull_points(self.points)
        self.center = self.hull.mean(0)
        q = self.hull - self.center
        # The box round the hull that fits it best, longest side first.
        self.axes = np.linalg.svd(q, full_matrices=False)[2]
        w = q @ self.axes.T; self.low, self.high = w.min(0), w.max(0)
        order = np.argsort(self.low - self.high); self.axes, self.low, self.high = self.axes[order], self.low[order], self.high[order]
        self.size = self.high - self.low

    def count(self, material, depth, house):
        long, wide, thick = self.size; more = (AGAIN if depth else 1.0) * (HOUSE if house else 1.0)
        if self.volume < LEAST[material] * 2 and not (material == "wood" and thick > THICK * 0.6 and not house): return 1
        if material == "wood" and thick > THICK and wide < WIDE:
            return 1 if long < LONG_LOG * more else min(max(2, round(long / AIM_LOG)), MOST)
        if long < LONG[material] * more: return 1
        aim = AIM[material]
        return min(max(2, round(max(long / aim, 1) * (max(wide / aim, 1) if material != "wood" else 1))), MOST)

    def seeds(self, material, n, rng):
        span = self.high - self.low
        if material == "wood":
            w = [[(i + 0.5 + rng.uniform(-0.18, 0.18)) / n, rng.uniform(0.15, 0.85), rng.uniform(0.15, 0.85)] for i in range(n)]
        else:
            w = []
            for _ in range(n):
                tries = rng.uniform(0.08, 0.92, (14, 3)); real = tries * span
                w.append(max(range(14), key=lambda i: min([np.linalg.norm(real[i] - np.array(q) * span) for q in w] or [1]))); w[-1] = list(tries[w[-1]])
        return self.center + (self.low + np.array(w) * span) @ self.axes

    def cut(self, material, core, n, rng):
        """The cells of n seeds, or nothing if the shape does not close."""
        seeds = self.seeds(material, n, rng)
        squash = np.eye(3) - SPLINTERY * np.outer(self.axes[0], self.axes[0]) if material == "wood" else np.eye(3)
        back, flat = np.linalg.inv(squash), seeds @ squash.T
        cells = []
        for i in range(n):
            solid, rods, planes = dict(self.solid), self.rods, []
            for j in sorted(range(n), key=lambda j: np.linalg.norm(flat[j] - flat[i])):
                if i == j or not solid: continue
                normal = squash.T @ (flat[j] - flat[i]); normal /= np.linalg.norm(normal)
                origin = back @ (flat[i] + flat[j]) / 2
                left, edges = {}, []
                for surface, tris in solid.items():
                    kept, cut = clip(tris, origin, normal); edges += cut
                    if len(kept): left[surface] = kept
                solid = left
                if not edges: continue
                lid, whole = cap(edges, normal)
                if not whole: return []
                if len(lid): solid[core] = np.concatenate([solid[core], lid]) if core in solid else lid
                planes.append((origin, normal))
                rods = [r for r in (shorten(r, origin, normal) for r in rods) if r]
            if solid: cells.append((i, {s: tidy(q) for s, q in solid.items()}, rods))
        volumes = [volume_of(np.concatenate(list(solid.values()))) for _, solid, _ in cells]
        if abs(sum(volumes) - volume_of(np.concatenate(list(self.solid.values())))) > self.volume * 0.03 + 1e-6: return []
        loose = defaultdict(list)
        for surface, tris in self.loose:
            middle = squash @ tris[:, :, V].reshape(-1, 3).mean(0)
            loose[min((c[0] for c in cells), key=lambda i: np.linalg.norm(flat[i] - middle))].append((surface, tris))
        out = [Piece(solid, loose[i], rods, vol * self.volume / sum(volumes)) for (i, solid, rods), vol in zip(cells, volumes) if vol > self.volume * 0.02]
        return out if len(out) > 1 else []


def shorten(rod, origin, normal):
    a, b, a_out, b_out = rod
    da, db = (a - origin) @ normal, (b - origin) @ normal
    if da > 0 and db > 0: return None
    if da > 0: return (a + (b - a) * da / (da - db), b, True, b_out)
    if db > 0: return (a, a + (b - a) * da / (da - db), a_out, True)
    return rod


def stubs(rods, rng):
    """Ends of the rebar as thin prisms: what is inside the concrete nobody sees."""
    out = []
    for a, b, a_out, b_out in rods:
        long = np.linalg.norm(b - a)
        if long < 0.03: continue
        d = (b - a) / long
        for end, way, is_out in ((a, -d, a_out), (b, d, b_out)):
            if not is_out or rng.random() > RODS: continue
            p, q = end - way * min(ROD_IN, long * 0.8), end + way * ROD_OUT * rng.uniform(0.5, 1.4)
            s = np.cross(d, [0, 0, 1.0] if abs(d[2]) < 0.9 else [1.0, 0, 0]); s /= np.linalg.norm(s); u = np.cross(way, s)
            ring = [s * math.cos(k * math.tau / 3) + u * math.sin(k * math.tau / 3) for k in range(3)]
            for k in range(3):
                n0, n1 = ring[k], ring[(k + 1) % 3]; quad = []
                for at, n, v in ((p, n0, 0), (p, n1, 0), (q, n1, 0.1), (q, n0, 0.1)):
                    c = np.zeros(16); c[V] = at + n * 0.01; c[N] = n; c[T] = (*way, 1.0); c[U] = (k * 0.02, v); c[C] = 0.8; quad.append(c)
                out += [np.stack([quad[0], quad[1], quad[2]]), np.stack([quad[0], quad[2], quad[3]])]
    return np.array(out).reshape(-1, 3, 16)


def read_shards(b, wanted):
    """Shard -> what it is made of."""
    n = b.info["shards"]
    solid, loose, rods = defaultdict(dict), defaultdict(list), defaultdict(list)
    for s in b.info["surfaces"]:
        if s["kind"] != "shards": continue
        k = s["key"]; d = b.array(k + "_d", width=4)
        every = np.concatenate([b.array(k + "_v", width=3), b.array(k + "_n", width=3), b.array(k + "_t", width=4), b.array(k + "_u", width=2), b.array(k + "_c", width=4)], 1).astype("f8")
        index = b.array(k + "_i", "<i4").reshape(-1, 3)[:, ::-1]  # the game winds them the other way
        owner = d[index[:, 0], 0].astype(int)
        order = np.argsort(owner, kind="stable"); owner, index = owner[order], index[order]
        at = np.searchsorted(owner, np.arange(n + 1))
        for i in wanted:
            mine = index[at[i]:at[i + 1]]
            if not len(mine): continue
            if s["surface"] == "rebar":  # tubes of five sides, four corners each
                own = np.unique(mine)
                for t in own.reshape(-1, 20) if len(own) % 20 == 0 else []:
                    q = every[t][:, V].reshape(5, 4, 3); rods[i].append((q[:, :2].mean((0, 1)), q[:, 2:].mean((0, 1)), True, True))
            elif is_loose(s["surface"]):
                for part in connected(mine): loose[i].append((s["surface"], every[part]))
            else: solid[i][s["surface"]] = every[mine]
    return solid, loose, rods


def connected(faces):
    group = {}

    def root(a):
        while group.setdefault(a, a) != a: a = group[a]
        return a

    for f in faces:
        for q in f[1:]: group[root(int(q))] = root(int(f[0]))
    parts = defaultdict(list)
    for f in faces: parts[root(int(f[0]))].append(f)
    return [np.array(p) for p in parts.values()]


def write_surface(put, key, parts):
    """parts: [(ident, middle, triangles)] -> arrays laid out as fracture.py does."""
    rows = []
    for ident, middle, tris in parts:
        q = tris.reshape(-1, 16); pull = middle - q[:, V]
        n = q[:, N] / (np.linalg.norm(q[:, N], axis=1, keepdims=True) + 1e-12)
        rows.append(np.concatenate([np.round(q[:, V] * 2 ** 13) / 2 ** 13, np.round(n * 2 ** 7) / 2 ** 7, np.round(q[:, T] * 2 ** 6) / 2 ** 6, np.round(q[:, U] * 2 ** 11) / 2 ** 11, np.round(q[:, C] * 2 ** 6) / 2 ** 6,
            np.full((len(q), 1), ident), np.round(pull / (np.linalg.norm(pull, axis=1, keepdims=True) + 1e-9) * 2 ** 6) / 2 ** 6], 1).astype("<f4"))
    rows = np.concatenate(rows)
    _, first, index = np.unique(rows, axis=0, return_index=True, return_inverse=True)
    order = np.argsort(first); place = np.empty_like(order); place[order] = np.arange(len(order))
    rows, index = rows[first[order]], place[index.reshape(-1)].reshape(-1, 3)[:, ::-1]
    for name, part in (("_v", V), ("_n", N), ("_t", T), ("_u", U), ("_c", C), ("_d", slice(16, 20))): put(key + name, rows[:, part])
    put(key + "_i", index.reshape(-1).astype("<i4"))
    return [len(rows), index.size]


def split(folder):
    b = Building(folder); info = b.info; n = info["shards"]
    strip(b)
    material, element, volume = b.array("material", "<i4"), b.array("element", "<i4"), b.array("volume")
    center, first, hull = b.array("center", width=3), b.array("hull_first", "<i4"), b.array("hull", width=3)
    fill, cluster = b.array("fill"), b.array("element_cluster", "<i4")
    wanted = [i for i in range(n) if MATERIALS[material[i]] in CORE and np.ptp(hull[first[i]:first[i + 1]], axis=0).max() > 0.5]
    solid, loose, rods = read_shards(b, wanted)
    seed = zlib.crc32(info["name"].encode())
    ranges, bits, open_ones = [], [], 0
    queue = [(i, None, 0) for i in range(n)]; at = 0
    while at < len(queue):  # in this order the pieces of one shard stand next to each other
        i, piece, depth = queue[at]; own = i if piece is None else piece.shard; kind = MATERIALS[material[own]]; parts = []
        if piece is None and solid.get(i): piece = Piece(solid[i], loose[i], rods[i], float(volume[i])); piece.shard = i
        if piece and depth < DEPTH and piece.count(kind, depth, n > MANY) > 1:
            inside = [s for s in piece.solid if s.endswith("_core") or s in ("wood_raw", "wood_end")]
            core = CORE[kind] if CORE[kind] in inside or not inside else inside[0]
            for again in range(4):
                parts = piece.cut(kind, core, piece.count(kind, depth, n > MANY), np.random.default_rng([seed, at, again]))
                if parts: break
            else: open_ones += 1
        for p in parts: p.shard = own; queue.append((None, p, depth + 1)); bits.append(p)
        ranges.append(len(parts)); at += 1
    if not bits: return print(f"{info['name']}: nothing to split")
    blob, layout = bytearray(b.raw), info["arrays"]

    def put(key, a):
        layout[key] = [len(blob), a.nbytes]; blob.extend(a.tobytes())

    own = np.array([p.shard for p in bits]); f4 = lambda a: np.asarray(a, "<f4")
    info["bits"] = {"count": len(bits), "from": len(b.raw)}
    put("bits_center", f4([p.center for p in bits])); put("bits_volume", f4([p.volume for p in bits])); put("bits_fill", fill[own])
    put("bits_radius", f4([np.linalg.norm(p.hull - p.center, axis=1).max() for p in bits]))
    put("bits_material", material[own]); put("bits_element", element[own])
    put("bits_hull", np.concatenate([f4((p.hull - p.center) * 0.985) for p in bits])); put("bits_hull_first", np.cumsum([0] + [len(p.hull) for p in bits]).astype("<i4"))
    parts = np.cumsum([0] + ranges).astype("<i4")  # the pieces of a shard, then the pieces of a piece
    put("bits_of_shard", parts[:n + 1]); put("bits_of_bit", parts[n:])
    groups = defaultdict(list); rng = np.random.default_rng(seed)
    for i, p in enumerate(bits):
        ident = n + info["elements"] + i  # the game counts shards, whole elements, then these
        for surface, tris in [*p.solid.items(), *p.loose, ("rebar", stubs(p.rods, rng))]:
            if len(tris): groups[int(cluster[element[p.shard]]), surface].append((ident, p.center, tris))
    for (c, surface), parts in sorted(groups.items(), key=lambda g: g[0]):
        key = f"s{len(info['surfaces'])}"
        info["surfaces"].append({"cluster": c, "kind": "bits", "surface": surface, "key": key, "count": write_surface(put, key, parts)})
    info["bytes"] = len(blob)
    json.dump(info, open(b.path + ".json", "w"))
    open(b.path + ".bin", "wb").write(zlib.compress(bytes(blob), 9))
    tris = {k: sum(s["count"][1] // 3 for s in info["surfaces"] if s["kind"] == k) for k in ("shards", "bits")}
    broken = sum(1 for r in ranges[:n] if r)
    ends = [p.size[0] for p, r in zip(bits, ranges[n:]) if not r]
    print(f"{info['name']}: {broken} of {n} shards split into {len(bits)} pieces, the last ones {np.mean(ends):.2f} m, longest {max(ends):.2f} m; tris {tris}; not closed {open_ones}; {len(b.raw) // 1024} -> {len(blob) // 1024} KB")


def strip(b):
    """Takes an earlier second cut out again."""
    old = b.info.pop("bits", None)
    if not old: return
    b.raw = b.raw[:old["from"]]; b.info["surfaces"] = [s for s in b.info["surfaces"] if s["kind"] != "bits"]
    b.info["arrays"] = {k: v for k, v in b.info["arrays"].items() if v[0] < old["from"]}


if __name__ == "__main__":
    for folder in sys.argv[1:]: split(folder)
