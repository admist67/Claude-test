"""Turns a building into elements, cuts every element into shards beforehand and finds what holds what.
Writes <name>.json (layout) and <name>.bin (arrays) that the game loads as they are.
Python and Blender space is Z up; files are in game space: (x, z, -y)."""
import json, math, random, zlib
from collections import defaultdict
import bmesh, bpy
import numpy as np
from mathutils import Matrix, Vector
from scipy.spatial import ConvexHull, cKDTree
from kit import Kit, TILE

MATERIALS = ["brick", "wood", "concrete", "glass", "metal", "slate"]
CORE = {"brick": "brick_core", "wood": "wood_raw", "concrete": "concrete_core", "glass": "glass", "metal": "rebar", "slate": "slate_core"}
COURSE, HALF = 0.075, 0.13
REACH = 2.4  # metres above the ground that a hammer gets to


class Part:
    """Polygons of one solid: (points, uvs, surface name, smooth, is_cut)."""

    def __init__(self):
        self.polys, self.volume, self.hull = [], 0.0, []
        self.look = {}  # polygon number -> (corner normals, colour) for leaves, which are not baked


class Element:
    def __init__(self, material, cluster, whole, shards, joint=1.0):
        self.material, self.cluster, self.whole, self.shards, self.joint = material, cluster, whole, shards, joint
        self.inner = []  # (shard, shard, area, middle)
        self.fill = 1.0  # share of the solid that is really material: a barrel is mostly air
        self.inside = False  # rooms are not drawn from afar and cast no shadow


def part_from_bmesh(bm, names, uv, cut_layer):
    p = Part()
    p.volume = bm.calc_volume()
    for f in bm.faces:
        p.polys.append(([l.vert.co.copy() for l in f.loops], [tuple(l[uv].uv) for l in f.loops], names[f.material_index], f.smooth, f[cut_layer] >= 0))
    p.hull = [v.co.copy() for v in bm.verts]
    return p


def voronoi(kit, material, seeds, squash=None, rods=(), slices=None):
    """Cuts the solid collected in `kit` by the Voronoi cells of the seeds.
    squash: matrix that shortens the solid along the grain, so that cells come out long."""
    ob = kit.build("cut")
    names = [m.name for m in ob.data.materials]
    core = CORE[material]
    if core not in names:
        names.append(core)
    core_index = names.index(core)
    base = bmesh.new(); base.from_mesh(ob.data)
    bpy.data.objects.remove(ob)
    bmesh.ops.remove_doubles(base, verts=base.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(base, faces=base.faces)
    bmesh.ops.dissolve_limit(base, angle_limit=0.001, verts=base.verts, edges=base.edges, delimit={"MATERIAL", "UV"})
    uv = base.loops.layers.uv.active
    cut = base.faces.layers.int.new("cut")
    for f in base.faces: f[cut] = -1
    whole = part_from_bmesh(base, names, uv, cut)
    for origin, normal in slices or []:
        bmesh.ops.bisect_plane(base, geom=base.verts[:] + base.edges[:] + base.faces[:], plane_co=origin, plane_no=normal, dist=1e-6)
    uv, cut = base.loops.layers.uv.active, base.faces.layers.int["cut"]
    squash = squash or Matrix.Identity(3)
    back = squash.inverted()
    pts = [squash @ s for s in seeds]
    shards, owner = [], {}
    links = defaultdict(lambda: [0.0, Vector()])
    for i, a in enumerate(pts):
        bm = base.copy()
        uv, cut = bm.loops.layers.uv.active, bm.faces.layers.int["cut"]
        planes = []
        for j in sorted(range(len(pts)), key=lambda j: (pts[j] - a).length):
            if i == j or not bm.verts: continue
            n = pts[j] - a
            reach = max((squash @ v.co - a).length for v in bm.verts)
            if n.length / 2 > reach: break
            mid = (pts[j] + a) / 2
            normal = (squash.transposed() @ n).normalized()
            origin = back @ mid
            r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=origin, plane_no=normal, clear_outer=True, dist=1e-6)
            edges = [e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
            if not edges: continue
            planes.append((origin, normal))
            for f in bmesh.ops.holes_fill(bm, edges=edges, sides=0)["faces"]:
                f.material_index = core_index; f.smooth = False; f[cut] = j
                u = normal.orthogonal().normalized(); v = normal.cross(u)
                for l in f.loops:
                    l[uv].uv = (l.vert.co.dot(u) / TILE * 1.7, l.vert.co.dot(v) / TILE * 1.7)
        if len(bm.faces) < 4: bm.free(); continue
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        owner[i] = len(shards)
        for f in bm.faces:
            if f[cut] >= 0 and f[cut] != i:
                key = tuple(sorted((i, f[cut]))); area = f.calc_area()
                links[key][0] += area / 2; links[key][1] += f.calc_center_median() * area / 2
        shard = part_from_bmesh(bm, names, uv, cut)
        for a0, b0, r0 in rods:
            add_rod(shard, a0, b0, r0, planes)
        shards.append(shard); bm.free()
    base.free()
    total = sum(s.volume for s in shards)
    assert abs(total - whole.volume) < whole.volume * 0.004 + 1e-7, f"{material}: shards {total:.5f} != solid {whole.volume:.5f}"
    e = Element(material, 0, whole, shards)
    e.inner = [(owner[a], owner[b], ar, mid / ar) for (a, b), (ar, mid) in links.items() if a in owner and b in owner and ar > 1e-6]
    return e


def add_rod(part, a, b, r, planes):
    """Rebar inside a shard, sticking out of the broken faces."""
    d = b - a; t0, t1 = 0.0, 1.0
    for o, n in planes:
        den, num = d.dot(n), (o - a).dot(n)
        if abs(den) < 1e-9:
            if num < 0: return
        elif den > 0: t1 = min(t1, num / den)
        else: t0 = max(t0, num / den)
    if t1 - t0 < 0.02: return
    ext = 0.085 / d.length
    p, q = a + d * (t0 - (ext if t0 > 0 else -ext * 0.2)), a + d * (t1 + (ext if t1 < 1 else -ext * 0.2))
    k = Kit(1); k.tube("rebar", [p, q], r, 5)
    for i, f in enumerate(k.faces):
        part.polys.append(([k.verts[v] for v in f], k.uvs[i], "rebar", True, True))


def scatter(rng, lo, hi, count, m=None, tries=12):
    """Seeds spread evenly over a box (best of several candidates)."""
    out = []
    for _ in range(count):
        best = max((Vector([rng.uniform(l, h) for l, h in zip(lo, hi)]) for _ in range(tries)), key=lambda p: min([(p - q).length for q in out] or [1]))
        out.append(best)
    return [m @ p for p in out] if m else out


class Structure:
    def __init__(self, name, seed=1):
        self.name, self.rng, self.elements, self.cluster = name, random.Random(seed), [], 0
        self.seed = seed
        self.inside = False
        self.fine = True  # whatever a hammer reaches is cut finer
        self.fuel = 0  # joules it goes off with when broken
        self.frame = False  # floors on columns: a collapse goes up through all of them
        self.mast = False  # goes over whole like a chimney, however far its arms reach
        self.legs = False  # a bridge: comes down as soon as one end has no legs any more

    def _kit(self):
        self.seed += 1
        return Kit(self.seed)

    def _add(self, e, joint=1.0):
        e.cluster, e.joint, e.inside = self.cluster, joint, self.inside
        self.elements.append(e)
        return e

    def timber(self, surface, center, size, m=None, pieces=None, end="wood_end", joint=1.0, jitter=0.0):
        """Beam, post or board: breaks across into a few lengths with long slanted splinters."""
        k = self._kit(); k.box(surface, center, size, m, ends=end, jitter=jitter)
        long = max(range(3), key=lambda i: size[i])
        n = pieces or max(2, round(size[long] / 0.75) + (2 if min(size) > 0.09 else 0))
        m = m or Matrix.Identity(4)
        c, h = Vector(center), Vector(size) / 2
        return self._add(self._grain(k, m, c, h, long, n), joint)

    def _grain(self, k, m, c, h, long, n):
        axis = (m.to_3x3() @ Vector([1 if i == long else 0 for i in range(3)])).normalized()
        squash = Matrix.Identity(3) - Matrix([[axis[i] * axis[j] * 0.80 for j in range(3)] for i in range(3)])
        length = 2 * h[long]
        if (m @ c).z > REACH: n = min(n, max(1, round(length / 1.35)))
        elif self.fine: n = max(n, math.ceil(length / 0.9 - 0.2))
        seeds = []
        for i in range(n):  # one after another along the grain, so that no piece comes out much longer
            p = Vector([self.rng.uniform(-0.8, 0.8) * h[a] for a in range(3)])
            p[long] = ((i + 0.5 + (self.rng.uniform(-0.2, 0.2) if n > 1 else 0)) / n * 2 - 1) * h[long]
            seeds.append(m @ (c + p))
        return voronoi(k, "wood", seeds, squash)

    def log(self, a, b, r, pieces=None, joint=1.0):
        a, b = Vector(a), Vector(b)
        k = self._kit(); k.log("log", a, b, r, sides=10, wobble=0.04)
        length = (b - a).length
        q = (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()
        m = Matrix.Translation((a + b) / 2) @ q
        return self._add(self._grain(k, m, Vector(), Vector((r * 0.7, r * 0.7, length / 2)), 2, pieces or max(2, round(length / 0.6) + 1)), joint)

    def concrete(self, center, size, m=None, pieces=6, bars=(), joint=1.0):
        k = self._kit(); k.box("concrete", center, size, m, masonry=True)
        c, h = Vector(center), Vector(size) / 2
        seeds = scatter(self.rng, c - h * 0.9, c + h * 0.9, pieces, m)
        m = m or Matrix.Identity(4)
        return self._add(voronoi(k, "concrete", seeds, rods=[(m @ Vector(a), m @ Vector(b), 0.009) for a, b in bars]), joint)

    def glass(self, center, size, m=None, pieces=9, joint=1.0):
        """Pane: shards fan out from a point near the middle."""
        k = self._kit(); k.box("glass", center, size, m)
        c = Vector(center); m = m or Matrix.Identity(4)
        thin = min(range(3), key=lambda i: size[i]); a, b = [i for i in range(3) if i != thin]
        hub = (self.rng.uniform(-0.2, 0.2) * size[a], self.rng.uniform(-0.2, 0.2) * size[b])
        seeds = []
        for i in range(pieces):
            t = (i + self.rng.uniform(-0.25, 0.25)) * math.tau / pieces; q = self.rng.uniform(0.16, 0.5)
            p = c.copy(); p[a] += hub[0] + math.cos(t) * q * size[a]; p[b] += hub[1] + math.sin(t) * q * size[b]
            seeds.append(m @ p)
        return self._add(voronoi(k, "glass", seeds), joint)

    def sheet(self, surface, material, m, w, l, pieces, joint=1.0, amp=0.027, thick=0.006, waves=6, steps=4):
        k = self._kit(); k.sheet(surface, m, w, l, waves, amp, thick, steps=steps)
        cols = waves * steps  # close the sides and the upper edge, the kit leaves them open
        pos = lambda x, y, d: m @ Vector((x, y, d))
        z = lambda i: math.sin(i / steps * math.tau) * amp
        for i, s in ((0, 1), (cols, -1)):
            x = -w / 2 + w * i / cols
            q = [pos(x, 0, z(i) + thick), pos(x, l, z(i) + thick), pos(x, l, z(i) - thick), pos(x, 0, z(i) - thick)]
            k.quad(surface, q if s > 0 else q[::-1])
        for i in range(cols):
            x0, x1 = -w / 2 + w * i / cols, -w / 2 + w * (i + 1) / cols
            k.quad(surface, [pos(x1, l, z(i + 1) - thick), pos(x0, l, z(i) - thick), pos(x0, l, z(i) + thick), pos(x1, l, z(i + 1) + thick)])
        for i, v in enumerate(k.verts): k.verts[i] = Vector([round(c, 6) for c in v])
        k.smooth = [False] * len(k.smooth)
        seeds = scatter(self.rng, (-w / 2, 0, 0), (w / 2, l, 0), pieces, m)
        rows = [(m @ Vector((0, l * i / 7, 0)), (m.to_3x3() @ Vector((0, 1, 0))).normalized()) for i in range(1, 7)] if material == "metal" else None
        return self._add(voronoi(k, material, seeds, slices=rows), joint)

    def masonry(self, m, x0, z0, cols, rows, thick, density=9.0, joint=1.0, inside="plaster", outside="brick"):
        """Brick panel: local X along, Y through (outside is -Y), Z up. Cut along the joints only."""
        w, h = cols * HALF, rows * COURSE
        if (m @ Vector((x0, 0, z0 + h / 2))).z < REACH: density *= 1.35
        n = max(3, round(w * h * density))
        seeds = [(p.x, p.y) for p in scatter(self.rng, (x0, z0, 0), (x0 + w, z0 + h, 0), n)]
        grid = np.zeros((rows, cols), int)
        for r in range(rows):
            for c in range(cols):
                # whole bricks stay whole: joints shift by half a brick every course
                pair = (c + (r + round(z0 / COURSE)) % 2) // 2 * 2 - (r + round(z0 / COURSE)) % 2 + 1
                x, z = x0 + min(max(pair, 0.3), cols - 0.3) * HALF, z0 + (r + 0.5) * COURSE
                grid[r, c] = min(range(n), key=lambda i: (seeds[i][0] - x) ** 2 + (seeds[i][1] - z) ** 2)
        grid = connected(grid)
        ids = sorted(set(grid.flat)); grid = np.vectorize({v: i for i, v in enumerate(ids)}.get)(grid)
        e = Element("brick", 0, masonry_part(m, np.zeros((rows, cols), int), 0, x0, z0, thick, inside, outside), [], joint)
        for i in range(len(ids)):
            e.shards.append(masonry_part(m, grid, i, x0, z0, thick, inside, outside))
        assert abs(sum(s.volume for s in e.shards) - w * h * thick) < 1e-6
        links = defaultdict(lambda: [0.0, Vector()])
        for r in range(rows):
            for c in range(cols):
                for r2, c2, area in ((r, c + 1, COURSE * thick), (r + 1, c, HALF * thick)):
                    if r2 < rows and c2 < cols and grid[r, c] != grid[r2, c2]:
                        l = links[tuple(sorted((int(grid[r, c]), int(grid[r2, c2]))))]
                        l[0] += area; l[1] += m @ Vector((x0 + (c + c2 + 1) / 2 * HALF, 0, z0 + (r + r2 + 1) / 2 * COURSE)) * area
        e.inner = [(a, b, ar, mid / ar) for (a, b), (ar, mid) in links.items()]
        return self._add(e, joint)

    def solid(self, material, draw, pieces=1, fill=1.0, joint=1.0, seeds=None):
        """Any closed solid that draw(kit) makes, broken into a few lumps."""
        k = self._kit(); draw(k)
        lo, hi = [[f(v[i] for v in k.verts) for i in range(3)] for f in (min, max)]
        e = self._add(voronoi(k, material, seeds or scatter(self.rng, lo, hi, pieces)), joint)
        e.fill = fill
        return e

    def shell(self, surface, material, profile, a0, a1, thick, pieces=1, joint=1.0, steps=4, m=None):
        """Part of a round wall: profile is (radius, height) from bottom to top, angles in degrees."""
        m = m or Matrix.Identity(4)
        ring = [math.radians(a0 + (a1 - a0) * i / steps) for i in range(steps + 1)]
        at = lambda i, j, d: m @ Vector(((profile[j][0] - d) * math.cos(ring[i]), (profile[j][0] - d) * math.sin(ring[i]), profile[j][1]))
        def draw(k):
            run = [0]
            for a, b in zip(profile, profile[1:]): run.append(run[-1] + math.dist(a, b))
            wide = max(p[0] for p in profile)
            uv = lambda i, j: (ring[i] * wide / TILE, run[j] / TILE)
            n = len(profile) - 1
            for i in range(steps):
                for j in range(n):
                    k.quad(surface, [at(i, j, 0), at(i + 1, j, 0), at(i + 1, j + 1, 0), at(i, j + 1, 0)], [uv(i, j), uv(i + 1, j), uv(i + 1, j + 1), uv(i, j + 1)], True)
                    k.quad(surface, [at(i + 1, j, thick), at(i, j, thick), at(i, j + 1, thick), at(i + 1, j + 1, thick)], [uv(i + 1, j), uv(i, j), uv(i, j + 1), uv(i + 1, j + 1)], True)
                k.quad(surface, [at(i, 0, thick), at(i + 1, 0, thick), at(i + 1, 0, 0), at(i, 0, 0)])
                k.quad(surface, [at(i, n, 0), at(i + 1, n, 0), at(i + 1, n, thick), at(i, n, thick)])
            for j in range(n):
                k.quad(surface, [at(0, j, thick), at(0, j, 0), at(0, j + 1, 0), at(0, j + 1, thick)])
                k.quad(surface, [at(steps, j, 0), at(steps, j, thick), at(steps, j + 1, thick), at(steps, j + 1, 0)])
        return self.solid(material, draw, pieces, 1.0, joint)

    def save(self, folder, ground=0.06, loose=False):
        """ground: shards reaching below this height stand on the earth. loose: it only stands there
        by its own weight, so a good knock sends the whole thing flying."""
        import os
        os.makedirs(folder, exist_ok=True)
        shards, element_of, mat_of = [], [], []
        first = [0]
        for i, e in enumerate(self.elements):
            shards += e.shards; element_of += [i] * len(e.shards); mat_of += [MATERIALS.index(e.material)] * len(e.shards); first.append(len(shards))
        hulls = [hull_points(s.hull) for s in shards]
        centers = [h.mean(0) for h in hulls]
        bonds = []
        for i, e in enumerate(self.elements):
            bonds += [(first[i] + a, first[i] + b, ar, tuple(mid), 1.0) for a, b, ar, mid in e.inner]
        bonds += [(a, b, ar, mid, min(self.elements[element_of[a]].joint, self.elements[element_of[b]].joint) * 0.6) for a, b, ar, mid in touching(shards, element_of)]
        bonds += steady(shards, bonds, [h[:, 2].min() < ground for h in hulls])
        game = lambda a: np.stack([a[..., 0], a[..., 2], -a[..., 1]], -1).astype("<f4")
        blob, layout = bytearray(), {}

        def put(key, arr):
            layout[key] = [len(blob), arr.nbytes]; blob.extend(arr.tobytes())

        put("center", game(np.array(centers)))
        put("fill", np.array([self.elements[e].fill for e in element_of], "<f4"))
        put("volume", np.array([s.volume for s in shards], "<f4"))
        put("radius", np.array([np.linalg.norm(h - c, axis=1).max() for h, c in zip(hulls, centers)], "<f4"))
        put("material", np.array(mat_of, "<i4")); put("element", np.array(element_of, "<i4"))
        put("anchored", np.array([int(h[:, 2].min() < ground) for h in hulls], "<i4"))
        put("hull_first", np.cumsum([0] + [len(h) for h in hulls]).astype("<i4"))
        put("hull", np.concatenate([game((h - c) * 0.985) for h, c in zip(hulls, centers)]))
        put("element_first", np.array(first, "<i4")); put("element_cluster", np.array([e.cluster for e in self.elements], "<i4"))
        put("bond_a", np.array([b[0] for b in bonds], "<i4")); put("bond_b", np.array([b[1] for b in bonds], "<i4"))
        put("bond_area", np.array([b[2] for b in bonds], "<f4")); put("bond_joint", np.array([b[4] for b in bonds], "<f4"))
        put("bond_middle", game(np.array([b[3] for b in bonds], float).reshape(-1, 3)))
        occlusion = bake(self.elements)
        surfaces = []
        jobs = [("whole", c) for c in sorted({e.inside for e in self.elements})] + [("shards", c) for c in sorted({e.cluster for e in self.elements})]
        for kind, cluster in jobs:
                groups = defaultdict(list)
                for i, e in enumerate(self.elements):
                    if (e.inside if kind == "whole" else e.cluster) != cluster: continue
                    parts = [(e.whole, len(shards) + i)] if kind == "whole" else [(s, first[i] + j) for j, s in enumerate(e.shards)]
                    for part, ident in parts:
                        mid = np.mean([list(p) for p in part.hull], 0)
                        normals = part_normals(part)
                        for n, (pts, uvs, surf, smooth, cut) in enumerate(part.polys):
                            own, shade = part.look.get(n) or (normals[n], occlusion.get((ident, n), 0.8))
                            groups[surf].append((pts, uvs, own, shade, ident, mid, e.material))
                for surf, polys in groups.items():
                    key = f"s{len(surfaces)}"
                    surfaces.append({"cluster": int(cluster), "kind": kind, "surface": surf, "key": key, "count": write_surface(put, key, polys, game)})
        info = {"name": self.name, "shards": len(shards), "elements": len(self.elements), "bonds": len(bonds), "surfaces": surfaces, "arrays": layout, "bytes": len(blob), "loose": loose}
        if self.fuel: info["fuel"] = self.fuel
        if self.frame: info["frame"] = True
        if self.mast: info["mast"] = True
        if self.legs: info["legs"] = True
        json.dump(info, open(f"{folder}/{self.name}.json", "w"))
        open(f"{folder}/{self.name}.bin", "wb").write(zlib.compress(bytes(blob), 9))
        if not self.name.endswith("_far"):  # those are only looked at
            import splinters
            splinters.split(folder)
        tris = {k: sum(s["count"][1] // 3 for s in surfaces if s["kind"] == k) for k in ("whole", "shards")}
        print(f"{self.name}: {len(self.elements)} elements, {len(shards)} shards, {len(bonds)} bonds, tris {tris}, {len(blob) // 1024} KB")
        return self


def connected(grid):
    """Stray bricks join the neighbour they touch most."""
    rows, cols = grid.shape
    near = lambda r, c: [(r + a, c + b) for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0)) if 0 <= r + a < rows and 0 <= c + b < cols]
    seen = np.zeros_like(grid, bool); blobs = defaultdict(list)
    for r in range(rows):
        for c in range(cols):
            if seen[r, c]: continue
            blob, stack = [], [(r, c)]; seen[r, c] = True
            while stack:
                p = stack.pop(); blob.append(p)
                for q in near(*p):
                    if not seen[q] and grid[q] == grid[p]: seen[q] = True; stack.append(q)
            blobs[grid[r, c]].append(blob)
    for v, parts in blobs.items():
        for blob in sorted(parts, key=len)[:-1]:
            votes = defaultdict(int)
            for p in blob:
                for q in near(*p):
                    if grid[q] != v: votes[grid[q]] += 1
            for p in blob: grid[p] = max(votes, key=votes.get)
    return grid


def masonry_part(m, grid, ident, x0, z0, thick, inside, outside="brick"):
    rows, cols = grid.shape
    part = Part(); part.volume = float((grid == ident).sum()) * COURSE * HALF * thick
    y0, y1 = -thick / 2, thick / 2
    at = lambda r, c: grid[r, c] if 0 <= r < rows and 0 <= c < cols else -1
    X = lambda c: x0 + c * HALF
    Z = lambda r: z0 + r * COURSE

    def quad(pts, u, v, surf, cut):
        uv = lambda p: (p[u] / TILE, p[v] / (2.1 if v == 2 else TILE))
        part.polys.append(([m @ Vector(p) for p in pts], [uv(p) for p in pts], surf, False, cut))

    r = 0
    runs = lambda r: [(a, b) for a, b in spans([at(r, c) == ident for c in range(cols)])]
    while r < rows:
        rr = runs(r); r2 = r + 1
        while r2 < rows and runs(r2) == rr: r2 += 1
        for a, b in rr:
            quad([(X(a), y0, Z(r)), (X(b), y0, Z(r)), (X(b), y0, Z(r2)), (X(a), y0, Z(r2))], 0, 2, outside, False)
            quad([(X(b), y1, Z(r)), (X(a), y1, Z(r)), (X(a), y1, Z(r2)), (X(b), y1, Z(r2))], 0, 2, inside, False)
        r = r2
    for c, s in [(c, s) for c in range(cols + 1) for s in (-1, 1)]:  # side faces
        for a, b, cut in runs_by([(at(r, c) == ident and at(r, c - 1) != ident and at(r, c - 1)) if s < 0 else (at(r, c - 1) == ident and at(r, c) != ident and at(r, c)) for r in range(rows)]):
            q = [(X(c), y1, Z(a)), (X(c), y0, Z(a)), (X(c), y0, Z(b)), (X(c), y1, Z(b))]
            quad(q if s < 0 else q[::-1], 1, 2, "brick_core" if cut else outside, cut)
    for r, s in [(r, s) for r in range(rows + 1) for s in (-1, 1)]:  # top and bottom faces
        for a, b, cut in runs_by([(at(r, c) == ident and at(r - 1, c) != ident and at(r - 1, c)) if s < 0 else (at(r - 1, c) == ident and at(r, c) != ident and at(r, c)) for c in range(cols)]):
            q = [(X(a), y1, Z(r)), (X(b), y1, Z(r)), (X(b), y0, Z(r)), (X(a), y0, Z(r))]
            quad(q if s < 0 else q[::-1], 0, 1, "brick_core", cut)
    # the collider follows the middle of the toothed edge, so neighbours do not overlap
    cells = np.argwhere(grid == ident)
    pts = np.array([(X(c + 0.5), Z(r + 0.5)) for r, c in cells])
    for y in (y0, y1):
        for dx, dz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            for p in extreme(pts):
                part.hull.append(m @ Vector((p[0] + dx * HALF * 0.42, y, p[1] + dz * COURSE * 0.48)))
    return part


def extreme(pts):
    if len(pts) < 4: return pts
    try: return pts[ConvexHull(pts, qhull_options="QJ").vertices]
    except Exception: return pts


def spans(flags):
    out, start = [], None
    for i, f in enumerate(list(flags) + [False]):
        if f and start is None: start = i
        elif not f and start is not None: out.append((start, i)); start = None
    return out


def runs_by(marks):
    """marks: False, or the neighbour's id (-1 is the panel edge) -> runs (a, b, is_cut)."""
    kind = [None if m is False or m is np.False_ else bool(m >= 0) for m in marks]
    out, i = [], 0
    while i < len(kind):
        j = i
        while j < len(kind) and kind[j] == kind[i]: j += 1
        if kind[i] is not None: out.append((i, j, kind[i]))
        i = j
    return out


def hull_points(points, limit=16):
    p = np.unique(np.round(np.array([list(v) for v in points]), 4), axis=0)
    try: p = p[ConvexHull(p, qhull_options="QJ").vertices]
    except Exception: pass
    while len(p) > limit:  # drop the vertex that matters least
        c = p.mean(0); d = np.linalg.norm(p[:, None] - p[None], axis=-1) + np.eye(len(p)) * 9
        a, b = np.unravel_index(d.argmin(), d.shape)
        p = np.delete(p, a if np.linalg.norm(p[a] - c) < np.linalg.norm(p[b] - c) else b, 0)
    return p


def touching(shards, element_of, step=0.05, gap=0.032):
    """Contacts between shards of different elements, from points sampled on their skins."""
    rng = np.random.default_rng(1); pts, own = [], []
    for i, s in enumerate(shards):
        for poly, _, surf, _, cut in s.polys:
            if cut or surf in ("rebar", "leaves"): continue
            v = np.array([list(p) for p in poly])
            for t in range(1, len(v) - 1):
                a, b, c = v[0], v[t], v[t + 1]; area = np.linalg.norm(np.cross(b - a, c - a)) / 2
                n = int(area / step ** 2 + rng.random())
                if n:
                    r = rng.random((n, 2)); f = r.sum(1) > 1; r[f] = 1 - r[f]
                    pts.append(a + r[:, :1] * (b - a) + r[:, 1:] * (c - a)); own += [i] * n
    pts, own = np.concatenate(pts), np.array(own); el = np.array(element_of)[own]
    found = defaultdict(list)
    for a, near in enumerate(cKDTree(pts).query_ball_point(pts, gap)):
        for o in {own[b] for b in near if el[b] != el[a]}:
            found[tuple(sorted((int(own[a]), int(o))))].append(pts[a])
    return [(a, b, max(len(p) * step ** 2 / 2, 0.0015), tuple(np.mean(p, 0))) for (a, b), p in found.items()]


def steady(shards, bonds, anchored):
    """What touches nothing would drop at once: ties every loose island to its nearest neighbour."""
    group = list(range(len(shards) + 1)); earth = len(shards)

    def root(i):
        while group[i] != i: group[i] = group[group[i]]; i = group[i]
        return i

    for i, a in enumerate(anchored):
        if a: group[root(i)] = root(earth)
    for b in bonds: group[root(b[0])] = root(b[1])
    points = [np.array([list(p) for q in s.polys if q[2] != "leaves" for p in [*q[0], sum(q[0], Vector()) / len(q[0])]]) for s in shards]
    every, own = np.concatenate(points), np.repeat(np.arange(len(shards)), [len(p) for p in points])
    ties = []
    while True:
        roots = np.array([root(i) for i in range(len(shards))])
        loose = [r for r in set(roots) if r != root(earth)]
        if not loose or root(earth) not in roots: break
        mine = roots[own] == loose[0]
        gap, at = cKDTree(every[~mine]).query(every[mine]); n = gap.argmin()
        a, b = int(own[mine][n]), int(own[~mine][at[n]])
        if gap[n] > 0.12: print(f"  a loose piece hangs {gap[n]:.2f} m from the rest at {np.round(every[mine][n], 2)}")
        ties.append((a, b, 0.004, tuple((every[mine][n] + every[~mine][at[n]]) / 2), 0.6)); group[root(a)] = root(b)
    return ties


def part_normals(part):
    flat = []
    for pts, *_ in part.polys:
        n = Vector()
        for a, b in zip(pts, pts[1:] + pts[:1]): n += a.cross(b)
        flat.append(n.normalized() if n.length > 1e-12 else Vector((0, 0, 1)))
    share = defaultdict(Vector)
    key = lambda p: (round(p.x, 4), round(p.y, 4), round(p.z, 4))
    for (pts, _, surf, smooth, _), n in zip(part.polys, flat):
        if smooth:
            for p in pts: share[key(p), surf] += n
    return [[(share[key(p), surf].normalized() if smooth else n) for p in pts] for (pts, _, surf, smooth, _), n in zip(part.polys, flat)]


def bake(elements):
    """Occlusion per polygon corner. Cut faces are hidden now and get an even value later."""
    from kit import bake_ao
    total = sum(len(e.shards) for e in elements)
    out, objs = {}, []
    for kind in ("whole", "shards"):
        k, keys, ident = Kit(1), [], 0
        for i, e in enumerate(elements):
            for part in ([e.whole] if kind == "whole" else e.shards):
                me = total + i if kind == "whole" else ident
                ident += 1
                for n, (pts, uvs, surf, smooth, cut) in enumerate(part.polys):
                    if not cut: k.quad("m", pts, uvs); keys.append((me, n, len(pts)))
        me = bpy.data.meshes.new(kind); me.from_pydata([tuple(v) for v in k.verts], [], k.faces); me.materials.append(bpy.data.materials.get("m") or bpy.data.materials.new("m"))
        ob = bpy.data.objects.new(kind, me); bpy.context.collection.objects.link(ob)
        bpy.ops.mesh.primitive_plane_add(size=100); floor = bpy.context.object
        for o in bpy.data.objects: o.hide_render = o not in (ob, floor)
        bake_ao([ob], samples=20)
        col = np.zeros(len(me.loops) * 4, "f4"); me.color_attributes["Color"].data.foreach_get("color", col)
        at = 0
        for ident_, n, count in keys:
            out[ident_, n] = [float(v) for v in col[at * 4:(at + count) * 4:4]]; at += count
        bpy.data.objects.remove(floor); bpy.data.objects.remove(ob)
    return out


def write_surface(put, key, polys, game):
    V, N, T, U, C, D, I = [], [], [], [], [], [], []
    reach, facing = {}, {}
    for pts, _, normals, _, ident, mid, material in polys:
        if material == "metal":
            reach[ident] = max([reach.get(ident, 0.01)] + [np.linalg.norm(np.array(list(q)) - mid) for q in pts])
            n = np.array(list(normals[0])); facing.setdefault(ident, n if (ident % 3) else -n)
    for pts, uvs, normals, ao, ident, mid, material in polys:
        base = len(V)
        p = [np.array(list(q)) for q in pts]
        # tangent from the widest corner of the polygon
        best, tangent, sign = 0, np.array([1.0, 0, 0]), 1.0
        for t in range(1, len(p) - 1):
            e1, e2 = p[t] - p[0], p[t + 1] - p[0]
            du1, dv1 = uvs[t][0] - uvs[0][0], uvs[t][1] - uvs[0][1]; du2, dv2 = uvs[t + 1][0] - uvs[0][0], uvs[t + 1][1] - uvs[0][1]
            det = du1 * dv2 - du2 * dv1
            if abs(det) > best:
                best = abs(det); tangent = (e1 * dv2 - e2 * dv1) / det; bit = (e2 * du1 - e1 * du2) / det
                sign = 1.0 if np.dot(np.cross(np.array(list(normals[0])), tangent), bit) > 0 else -1.0
        for j, q in enumerate(p):
            n = np.array(list(normals[j])); t = tangent - n * np.dot(n, tangent); t /= np.linalg.norm(t) + 1e-12
            V.append(q); N.append(n); T.append((*t, sign)); U.append((uvs[j][0], 1 - uvs[j][1])); C.append(ao if isinstance(ao, tuple) else (ao[j] if isinstance(ao, list) else ao,) * 4)
            pull = mid - q  # how the vertex moves when the shard cracks loose or the metal bends
            if material == "metal":
                pull = facing[ident] * max(0.0, 1 - (np.linalg.norm(pull) / (reach[ident] * 0.95)) ** 2)
            else:
                pull = pull / (np.linalg.norm(pull) + 1e-9)
            D.append((ident, *game(pull)))
        for t in range(1, len(p) - 1): I += [base, base + t + 1, base + t]
    T = np.array(T); tg = game(T[:, :3])
    # Binary fractions instead of full floats: nothing to see, half the size once packed.
    fit = lambda a, bits: (np.round(np.asarray(a, "f8") * 2 ** bits) / 2 ** bits).astype("<f4")
    put(key + "_v", fit(game(np.array(V)), 13)); put(key + "_n", fit(game(np.array(N)), 7))
    put(key + "_t", fit(np.concatenate([tg, T[:, 3:].astype("<f4")], 1), 6))
    put(key + "_u", fit(U, 11)); put(key + "_c", fit(C, 6))
    put(key + "_d", fit(D, 6)); put(key + "_i", np.array(I, "<i4"))
    return [len(V), len(I)]
