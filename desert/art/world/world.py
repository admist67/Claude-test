"""The desert, 4×4 km: four sub-biomes blended by weights. x east, z south, metres, start at (0, 0).
Preview: bpy-python art/world/world.py OUT.png"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
from noise import fbm, smooth, value  # noqa: E402

HALF = 2000.0
BIOMES = ("gold", "red", "haze", "dusk")                 # weight channels r g b a
SUN = (42, 14)                                           # azimuth from north to east, elevation: one for the whole map
DUNES = {"gold": [(125, 20.0), (34, 2.8)], "red": [(60, 1.8)], "haze": [(80, 6.0), (24, 1.2)], "dusk": [(165, 27.0), (42, 2.4)]}
WIND = {"gold": 126, "red": 110, "haze": 132, "dusk": 118}
# Water once ran from the red highlands through the canyon to the clay pan.
RIVER = np.array([(-1750, -1500), (-1350, -1180), (-1120, -800), (-760, -560), (-420, -300), (-90, -70), (260, 210), (620, 420), (980, 760), (1120, 1000)], float)
PAN = (1180, 1060, 520)
ARCH = (-640, -210)


def weights(x, z):
    wx = x + 820 * fbm(x / 780, z / 780, 0, 3, 401) + 60 * fbm(x / 120, z / 120, 0, 3, 402)
    wz = z + 820 * fbm(x / 780 + 9, z / 780, 0, 3, 403) + 60 * fbm(x / 120, z / 120 + 5, 0, 3, 404)
    a = math.radians(9)
    u, v = wx * math.cos(a) - wz * math.sin(a), wx * math.sin(a) + wz * math.cos(a)
    e, s = smooth(-210, 210, u), smooth(-210, 210, v)
    return np.stack([(1 - e) * s, (1 - e) * (1 - s), e * s, e * (1 - s)], -1)


def blotch(x, z, size, seed):
    """Soft irregular patches 0…1 without the noise grid showing."""
    u, v = 0.8 * x + 0.6 * z, 0.8 * z - 0.6 * x
    u, v = u + size * 0.9 * fbm(x / size * 0.7, z / size * 0.7, 0, 2, seed + 1), v + size * 0.9 * fbm(x / size * 0.7, z / size * 0.7, 0, 2, seed + 2)
    return np.clip(fbm(u / size, v / size, 0, 4, seed) * 0.95 + 0.5, 0, 1)


def river(x, z):
    """Distance to the river line and position along it 0…1."""
    px = x + 70 * fbm(x / 240, z / 240, 0, 2, 411)
    pz = z + 70 * fbm(x / 240, z / 240 + 7, 0, 2, 412)
    best, along = np.full(np.shape(px), 1e9), np.zeros(np.shape(px))
    n = len(RIVER) - 1
    for i in range(n):
        a, b = RIVER[i], RIVER[i + 1]
        d = b - a
        t = np.clip(((px - a[0]) * d[0] + (pz - a[1]) * d[1]) / (d @ d), 0, 1)
        q = np.hypot(px - a[0] - t * d[0], pz - a[1] - t * d[1])
        m = q < best
        best, along = np.where(m, q, best), np.where(m, (i + t) / n, along)
    return best, along


def dune_field(x, z, lam, H, wind, seed):
    a = math.radians(wind)
    u, v = x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)
    w = u / lam + 1.15 * fbm(u / lam * 0.36, v / lam * 0.30, 0, 3, seed) + 0.10 * value(v / lam * 1.1, u / lam * 0.6, 0, seed + 3)
    t = w - np.floor(w)
    amp = 0.12 + 1.05 * (value(np.floor(w) * 7.7, v / lam * 0.42, 0, seed + 13) * 0.5 + 0.5)
    amp = amp * (0.35 + 0.95 * smooth(0.30, 0.68, blotch(x, z, lam * 3.4, seed + 21)))
    stoss = np.sin(np.clip(t / 0.7, 0, 1) * np.pi / 2) ** 1.7
    lee = np.clip((1 - t) / 0.3, 0, 1)
    return H * amp * np.where(t < 0.7, stoss, lee * lee * (2.05 - 1.05 * lee))


def bare(x, z):
    """Height and hardness (0 sand … 1 clay) before the landmarks are seated."""
    x, z = np.asarray(x, float), np.asarray(z, float)
    w = weights(x, z)
    d, s = river(x, z)
    pan = smooth(PAN[2], PAN[2] * 0.62, np.hypot(x - PAN[0], z - PAN[1]) + 90 * fbm(x / 180, z / 180, 0, 3, 421))
    patches = blotch(x, z, 150, 70)
    clay = w[..., 1] * smooth(0.25, 0.55, patches + 0.12) + w[..., 2] * smooth(0.40, 0.62, patches) + w[..., 0] * 0
    bed = smooth(26, 13, d)
    clay = np.clip(np.maximum(np.maximum(clay, pan), bed * 0.8), 0, 1)
    h = 9 * fbm(x / 420, z / 420, 0, 3, 90)
    plateau = 46 * smooth(0.35, 1.0, w[..., 1]) * smooth(-150, -900, 0.55 * x + 0.85 * z + 160 * fbm(x / 300, z / 300, 0, 3, 431))
    h = h + plateau - 10 * w[..., 2] + 6 * w[..., 3]
    q = fbm(x / 210, z / 210, 0, 4, 435) * 3.4 + 0.004 * (x - z)
    ledge = np.floor(q) + smooth(0.86, 1.0, q - np.floor(q))          # low rock steps to climb and jump off
    h = h + 5.5 * (ledge - 0.004 * (x - z)) * w[..., 1] ** 2 * smooth(60, 140, d)
    calm = (1 - 0.88 * clay) * smooth(18, 90, d)
    for i, b in enumerate(BIOMES):
        for k, (lam, H) in enumerate(DUNES[b]):
            h = h + dune_field(x, z, lam, H, WIND[b] + 20 * k, 500 + 31 * i + 7 * k) * w[..., i] * calm
    # Canyon where the land is high, a shallow wash elsewhere; walls step like the rock layers.
    deep = plateau * 0.92
    d = d / (1.05 + 0.75 * fbm(s * 9, 0.5, 0, 2, 445))
    wall = d + 9 * fbm(x / 38, z / 38, 0, 3, 441) + 4 * fbm(x / 11, z / 11, 0, 2, 442)
    t = smooth(24, 92, wall) * 0.55 + 0.45 * (smooth(26, 34, wall) * 0.4 + smooth(50, 58, wall) * 0.35 + smooth(76, 86, wall) * 0.25)
    h = h - deep * (1 - t) - 3.2 * smooth(34, 14, d) * (1 - pan) * smooth(0, 0.05, s)
    h = h * (1 - pan) + (-13.0 + 0.5 * fbm(x / 60, z / 60, 0, 2, 451)) * pan
    return h, clay


_pads = None


def terrain(x, z):
    """Height and hardness; every big rock stands on a level pad so its foot never hangs in the air."""
    global _pads
    x, z = np.asarray(x, float), np.asarray(z, float)
    h, clay = bare(x, z)
    if _pads is None:
        _pads = []
        for name, px, pz, s, _ in rocks():
            if name != "arch":
                q, R = np.linspace(0, 2 * np.pi, 16), RADIUS[name] * s
                _pads.append((px, pz, R, float(np.mean(bare(px + np.cos(q) * R, pz + np.sin(q) * R)[0]))))
    for px, pz, R, level in _pads:
        r = np.hypot(x - px, z - pz)
        flat, edge = (R * 2.45, R * 3.1) if R > 70 else (R * 1.75, R * 2.6 + 20)
        if np.min(r) < edge:
            k = smooth(edge, flat, r) * smooth(95, 150, river(x, z)[0])       # pads never fill the canyon
            h = h * (1 - k) + level * k
    return h, clay


def rocks():
    """[name, x, z, scale, yaw] of landmarks: many buttes in the red land, pillars in the haze, few in the dunes."""
    rng = np.random.default_rng(77)
    out = [["arch", ARCH[0], ARCH[1], 1.25, 24.0]]
    kinds = {
        "red": (26, ["butte_a", "butte_b", "butte_c", "ledge", "ledge", "spire"], (0.8, 1.7), 150),
        "haze": (24, ["spire", "butte_c", "spire", "butte_c", "ledge", "butte_a"], (0.7, 1.7), 130),
        "dusk": (6, ["butte_c", "ledge", "butte_a", "spire"], (0.9, 1.6), 420),
        "gold": (3, ["butte_a", "ledge", "spire"], (0.8, 1.2), 600),
    }
    for b, (count, names, sc, gap) in kinds.items():
        done = tries = 0
        while done < count and tries < 4000:
            tries += 1
            x, z = rng.uniform(-HALF + 120, HALF - 120, 2)
            if weights(np.array([x]), np.array([z]))[0, BIOMES.index(b)] < 0.8:
                continue
            name = names[done % len(names)]
            s = rng.uniform(*sc)
            clear = {"butte_a": 75, "butte_b": 150, "butte_c": 45, "spire": 16, "ledge": 26}[name] * s
            if river(np.array([x]), np.array([z]))[0][0] < clear + 60 or math.hypot(x - PAN[0], z - PAN[1]) < 330 or math.hypot(x, z) < 220 + clear:
                continue
            if any(math.hypot(x - o[1], z - o[2]) < gap + clear for o in out):
                continue
            out.append([name, float(x), float(z), float(s), float(rng.uniform(0, 360))])
            done += 1
    return out


PALETTE = {"gold": ((210, 166, 119), (181, 148, 111)), "red": ((189, 118, 82), (168, 104, 74)), "haze": ((184, 146, 98), (158, 128, 90)), "dusk": ((203, 150, 138), (160, 130, 124))}
ROCK_COLOR = {"gold": (150, 100, 66), "red": (150, 74, 50), "haze": (120, 84, 56), "dusk": (134, 86, 84)}
RADIUS = {"butte_a": 36, "butte_b": 74, "butte_c": 17, "spire": 7, "ledge": 14, "arch": 16}
TALL = {"butte_a": 62, "butte_b": 48, "butte_c": 58, "spire": 26, "ledge": 6.5, "arch": 26}


def preview(path, n=1100):
    import bpy

    g = (np.arange(n) + 0.5) / n * 2 * HALF - HALF
    X, Z = np.meshgrid(g, g)
    H, clay = terrain(X, Z)
    W = weights(X, Z)
    px = 2 * HALF / n
    lin = lambda c: (np.array(c) / 255.0) ** 2.2
    col = sum(W[..., i, None] * (lin(PALETTE[b][0]) * (1 - clay[..., None]) + lin(PALETTE[b][1]) * clay[..., None]) for i, b in enumerate(BIOMES))
    rockcol = sum(W[..., i, None] * lin(ROCK_COLOR[b]) for i, b in enumerate(BIOMES))
    top = np.zeros_like(H)
    for name, x, z, s, _ in rocks():
        r = np.hypot(X - x, Z - z) * (1 + 0.25 * fbm(X / 40, Z / 40, 0, 2, 461))
        R = RADIUS[name] * s
        top = np.maximum(top, TALL[name] * s * (smooth(R * 1.12, R, r) * 0.68 + 0.32 * np.clip(1 - (r - R) / (R * 1.1), 0, 1) ** 1.4))
    T = H + top
    gx, gz = np.gradient(T, px, axis=1), np.gradient(T, px, axis=0)
    L = np.sqrt(gx**2 + gz**2 + 1)
    steep = smooth(0.80, 0.62, 1 / L)
    solid = np.maximum(steep, smooth(4, 9, top))
    col = col * (1 - solid[..., None]) + rockcol * solid[..., None]
    az, el = math.radians(SUN[0]), math.radians(30)
    sun = np.array([math.sin(az) * math.cos(el), math.sin(el), -math.cos(az) * math.cos(el)])
    lit = np.clip((-gx * sun[0] + sun[1] - gz * sun[2]) / L, 0, 1) / sun[1]
    shade = np.ones_like(T)
    for k in range(1, 40):
        dx, dz = int(round(sun[0] * k * 6 / px)), int(round(sun[2] * k * 6 / px))
        i = np.clip(np.arange(n) + dz, 0, n - 1)
        shifted = T[i][:, np.clip(np.arange(n) + dx, 0, n - 1)]
        shade = np.minimum(shade, np.clip((T + math.tan(el) * math.hypot(dx, dz) * px - shifted) / 3 + 1, 0, 1))
    img = col * (0.30 * np.array([0.8, 0.9, 1.15]) + 0.78 * np.clip(lit, 0, 1.7)[..., None] * shade[..., None])
    out = np.ones((n, n, 4), np.float32)
    out[..., :3] = np.clip(img, 0, 1) ** (1 / 2.2)
    im = bpy.data.images.new("map", n, n, float_buffer=False)
    im.pixels.foreach_set(out[::-1].ravel())
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()


if __name__ == "__main__":
    preview(sys.argv[1])
