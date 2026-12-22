"""Rocks, landmarks and dry plants -> one GLB. Run: bpy-python art/nature/rocks.py OUT.glb [--preview DIR]"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "lib"))
import numpy as np  # noqa: E402
from kit import *  # noqa: E402,F403
from noise import fbm, smooth, value  # noqa: E402

reset()
ROCK = material("rock", (0.45, 0.2, 0.1), 0.9)
GRASS = material("grass", (0.55, 0.42, 0.2), 0.9)
BUSH = material("bush", (0.27, 0.25, 0.13), 0.9)
TWIG = material("twig", (0.2, 0.14, 0.09), 0.9)


def grid_mesh(name, P, mat, wrap=True, angle=180):
    nv, nu = P.shape[:2]
    faces = [(j * nu + i, j * nu + (i + 1) % nu, (j + 1) * nu + (i + 1) % nu, (j + 1) * nu + i) for j in range(nv - 1) for i in range(nu if wrap else nu - 1)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(P.reshape(-1, 3).tolist(), [], faces)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    return link(name, me, mat, angle=angle)


def strata(z, seed, scale):
    """Hard and soft layers: how far each height sticks out, with sharp ledges."""
    a = value(z / scale, 3.3, 0, seed)
    b = value(z / scale * 2.7, 8.1, 0, seed + 1)
    return np.tanh(a * 4) * 0.6 + np.tanh(b * 3) * 0.4


def butte(name, R, H, seed, talus=0.9, squash=1.0, lean=0.0, taper=0.12, nu=150, nv=100, layers=7.0):
    th = np.linspace(0, 2 * np.pi, nu, endpoint=False)
    t = np.linspace(0, 1, nv) ** 0.95
    T, V = np.meshgrid(th, t)
    cx, cy = np.cos(T), np.sin(T)
    z = V * H
    outline = 1 + 0.42 * fbm(cx * 1.4 + seed, cy * 1.4, 0, 3, seed)
    body = 1 - taper * V
    warp = fbm(cx * 1.5, cy * 1.5, V * 2, 3, seed + 5)
    led = strata(z + warp * H * 0.03, seed + 9, H / layers)
    crack = np.abs(fbm(cx * 3.2 + seed, cy * 3.2, V * 0.7 + led * 0.05, 3, seed + 20))
    crack = -np.exp(-(crack / 0.055) ** 2) * 0.13
    col = fbm(cx * 6, cy * 6, V * 1.5, 3, seed + 30) * 0.05
    fine = fbm(cx * R * 1.1, cy * R * 1.1, z * 1.1, 3, seed + 40) * 0.028
    r = R * (outline * body + led * 0.045 + (crack + col) * smooth(0.12, 0.35, V) + fine)
    # scree cone at the foot
    foot = np.clip(1 - V / 0.36, 0, 1)
    gully = 1 + 0.16 * fbm(cx * 3, cy * 3, 0, 4, seed + 50)
    r = np.where(V < 0.36, np.maximum(r * (1 - 0.0 * foot), R * outline * (0.98 + talus * foot**1.25 * gully)), r)
    top = smooth(0.93, 1.0, V)
    r = r * (1 - 0.10 * top)
    x = r * cx * squash + lean * V * H
    y = r * cy
    P = [np.stack([x, y, z], -1)]
    # cap
    rim = P[0][-1]
    c = rim.mean(0)
    for f in (0.85, 0.65, 0.42, 0.2, 0.0):
        ring = c + (rim - c) * f
        ring[:, 2] = H + 0.02 * H * (1 - f) + fbm(ring[:, 0] / R * 2, ring[:, 1] / R * 2, 0, 3, seed + 60) * H * 0.03
        P.append(ring[None])
    return grid_mesh(name, np.concatenate(P), ROCK)


def arch(name, W, H, R, seed, nu=70, nv=150):
    s = np.linspace(-0.06, 1.06, nv)
    a = np.pi * s
    C = np.stack([-np.cos(a) * W / 2 * (1 + 0.10 * np.sin(a * 2)), 0.12 * W * np.sin(a * 1.5), np.sin(a) * H], -1)
    tan = np.gradient(C, axis=0)
    tan /= np.linalg.norm(tan, axis=1, keepdims=True)
    side = np.array([0, 1.0, 0])
    P = np.zeros((nv, nu, 3))
    for j in range(nv):
        n = np.cross(side, tan[j])
        n /= np.linalg.norm(n)
        b = np.cross(tan[j], n)
        th = np.linspace(0, 2 * np.pi, nu, endpoint=False)
        leg = 1 + 1.1 * abs(s[j] - 0.5) ** 1.6 * 2 + 0.25 * (s[j] > 0.62)
        d = np.cos(th)[:, None] * n * 0.85 + np.sin(th)[:, None] * b * 1.15
        P[j] = C[j] + d * R * leg
    q = P / R
    nrm = P - C[:, None]
    nrm /= np.linalg.norm(nrm, axis=2, keepdims=True)
    led = strata(P[..., 2] + fbm(q[..., 0], q[..., 1], 0, 2, seed) * 0.3, seed + 3, H / 7)
    disp = led * 0.10 + fbm(q[..., 0] * 0.8, q[..., 1] * 0.8, q[..., 2] * 0.8, 4, seed + 5) * 0.55 - np.exp(-(fbm(q[..., 0] * 1.2, q[..., 1] * 1.2, q[..., 2] * 0.8, 3, seed + 8) / 0.05) ** 2) * 0.12
    return grid_mesh(name, P + nrm * (disp * R)[..., None], ROCK)


def boulder(name, size, seed, squash=(1, 0.8, 0.65), sub=5):
    rng = np.random.default_rng(seed)
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    bm.to_mesh(me)
    bm.free()
    D = np.array([v.co for v in me.vertices])
    D /= np.linalg.norm(D, axis=1, keepdims=True)
    N = rng.normal(size=(15, 3))
    N /= np.linalg.norm(N, axis=1, keepdims=True)
    k = rng.uniform(0.62, 1.0, 15)
    c = D @ N.T
    r = np.where(c > 0.05, k / np.maximum(c, 0.05), 9)
    r = np.sort(r, 1)
    soft = r[:, 0] - 0.025 * np.exp(-(r[:, 1] - r[:, 0]) / 0.05)
    r = np.minimum(soft, 1.25)
    p = D * r[:, None]
    r2 = fbm(p[:, 0] * 2, p[:, 1] * 2, p[:, 2] * 2, 4, seed) * 0.09 - np.exp(-(fbm(p[:, 0] * 1.7, p[:, 1] * 1.7, p[:, 2] * 1.7, 2, seed + 4) / 0.03) ** 2) * 0.05
    r2 = r2 + strata(p[:, 2] + 0.1 * p[:, 0], seed + 7, 0.35) * 0.02
    p = (p + D * r2[:, None]) * np.array(squash) * size
    me.vertices.foreach_set("co", p.ravel())
    return link(name, me, ROCK, angle=180)


def blades(name, n, h, spread, seed, mat, width=0.006, curl=0.6):
    rng = np.random.default_rng(seed)
    V, F = [], []
    for _ in range(n):
        a = rng.uniform(0, 2 * np.pi)
        lean = rng.uniform(0.05, 1.0) ** 0.8
        L = h * rng.uniform(0.55, 1.1)
        base = np.array([math.cos(a), math.sin(a), 0]) * rng.uniform(0, 0.10) * spread
        out = np.array([math.cos(a), math.sin(a), 0])
        sd = np.array([-out[1], out[0], 0]) * width * rng.uniform(0.7, 1.4)
        i0 = len(V)
        for k in range(5):
            t = k / 4
            p = base + out * spread * lean * (t**1.6) + np.array([0, 0, L * (t - curl * lean * t * t * 0.55)])
            w = (1 - t) ** 0.7
            V += [p - sd * w, p + sd * w]
        for k in range(4):
            F.append((i0 + 2 * k, i0 + 2 * k + 1, i0 + 2 * k + 3, i0 + 2 * k + 2))
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in V], [], F)
    return link(name, me, mat, angle=180)


def bush(name, seed, h=0.7):
    rng = np.random.default_rng(seed)
    parts, tips = [], []

    def grow(p, d, L, r, depth):
        q = p + d * L
        parts.append(tube([p, p + d * L * 0.5 + rng.normal(size=3) * L * 0.08, q], [r, r * 0.65], TWIG, sides=4, bend=0.05))
        if depth == 0:
            tips.append((q, d))
            return
        for _ in range(3 if depth > 1 else 4):
            nd = d + rng.normal(size=3) * 0.55
            nd[2] = nd[2] * 0.7 + 0.18
            grow(p + d * L * rng.uniform(0.55, 1.0), nd / np.linalg.norm(nd), L * rng.uniform(0.55, 0.8), r * 0.62, depth - 1)

    for i in range(7):
        a = 2 * math.pi * i / 7 + rng.uniform(-0.3, 0.3)
        d = np.array([math.cos(a) * 0.8, math.sin(a) * 0.8, rng.uniform(0.4, 1.0)])
        grow(np.zeros(3), d / np.linalg.norm(d), h * 0.5, 0.013, 2)
    V, F = [], []
    for q, d in tips:
        for _ in range(9):
            c = q - d * rng.uniform(0, 0.16) + rng.normal(size=3) * 0.025
            u = rng.normal(size=3)
            u /= np.linalg.norm(u)
            w = np.cross(u, rng.normal(size=3))
            w /= np.linalg.norm(w)
            s = rng.uniform(0.018, 0.034)
            i0 = len(V)
            V += [c - u * s, c + w * s * 0.4, c + u * s, c - w * s * 0.4]
            F.append((i0, i0 + 1, i0 + 2, i0 + 3))
    me = bpy.data.meshes.new(name + "_l")
    me.from_pydata([tuple(v) for v in V], [], F)
    parts.append(link(name + "_l", me, BUSH, angle=180))
    return join(parts, name)


groups = {
    "butte_a": lambda: butte("butte_a", 34, 62, 3),
    "butte_b": lambda: butte("butte_b", 60, 48, 11, talus=0.7, squash=1.7, taper=0.06, layers=6),
    "butte_c": lambda: butte("butte_c", 15, 58, 23, talus=1.5, taper=0.32, layers=9),
    "spire": lambda: butte("spire", 5.5, 26, 31, talus=0.9, taper=0.35, lean=0.05, layers=8),
    "ledge": lambda: butte("ledge", 9, 6.5, 47, talus=0.45, squash=1.6, taper=0.05, layers=3.5),
    "arch": lambda: arch("arch", 34, 24, 4.6, 5),
    "boulder_a": lambda: boulder("boulder_a", 1.0, 2),
    "boulder_b": lambda: boulder("boulder_b", 1.0, 9, (1, 0.9, 0.85)),
    "boulder_c": lambda: boulder("boulder_c", 1.0, 14, (1.2, 0.8, 0.45)),
    "pebble": lambda: boulder("pebble", 1.0, 25, (1, 0.8, 0.6), 2),
    "grass_a": lambda: blades("grass_a", 70, 0.42, 0.34, 1, GRASS),
    "grass_b": lambda: blades("grass_b", 34, 0.26, 0.26, 2, GRASS),
    "bush_a": lambda: bush("bush_a", 4, 0.62),
    "bush_b": lambda: bush("bush_b", 8, 0.42),
}
import time  # noqa: E402

objs = []
only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else list(groups)
for name in only:
    t0 = time.time()
    o = groups[name]()
    t1 = time.time()
    size = max(o.dimensions)
    bake_ao([o], rays=20, dist=size * 0.22, floor_z=0.0 if "boulder" not in name else -9, strength=1.0 if "b" == name[0] and "bush" not in name else 0.9)
    objs.append(o)
    print("TIME", name, tris([o]), round(t1 - t0, 1), round(time.time() - t1, 1), flush=True)
print("TRIS", {o.name: tris([o]) for o in objs})
export(sys.argv[1], objs)
if "--preview" in sys.argv:
    out = sys.argv[sys.argv.index("--preview") + 1]
    x = 0
    for o in objs:
        f = 3.0 / max(o.dimensions) * (1.6 if o.name in ("butte_b", "arch") else 1)
        o.scale = (f, f, f)
        i = objs.index(o)
        o.location = ((i % 7 - 3) * 3.6, (0.5 - i // 7) * 5.2, 0)
    studio(out, (0, 0, 0.8), 24, [("rocks", 180, 24)], (1300, 560), 8, lens=50)
