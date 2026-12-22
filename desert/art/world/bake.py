"""Bakes the 4×4 km desert into what the phone loads. python3 (numpy, Pillow): art/world/bake.py
height.png   2048², 2 m: r·256+g = height in 5 mm steps above -60 m
relief.png   2048²: rg slope of the normal, b sun shadow, a occlusion
surface.png  1024²: r clay, g ripple strength
biomes.png   512²: weights gold, red, haze, dusk
places.json  landmarks and viewpoints"""
import json
import math
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import world  # noqa: E402
from noise import fbm, smooth  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "locations", "desert", "data")
N, HALF, STEP = 2048, 2048.0, 2.0
AX = np.arange(N) * STEP - HALF
az, el = np.radians(world.SUN[0]), np.radians(world.SUN[1])
SUN = np.array([np.sin(az) * np.cos(el), np.sin(el), -np.cos(az) * np.cos(el)])


def tile(j):
    X, Z = np.meshgrid(AX, AX[j : j + 64])
    h, clay = world.terrain(X, Z)
    return h.astype(np.float32), clay.astype(np.float32)


H = None


def sample(x, z):
    u, v = np.clip((x + HALF) / STEP, 0, N - 1.001), np.clip((z + HALF) / STEP, 0, N - 1.001)
    i, j = u.astype(np.int32), v.astype(np.int32)
    fu, fv = u - i, v - j
    return (H[j, i] * (1 - fu) + H[j, i + 1] * fu) * (1 - fv) + (H[j + 1, i] * (1 - fu) + H[j + 1, i + 1] * fu) * fv


def light(j):
    X, Z = np.meshgrid(AX, AX[j : j + 64])
    h = H[j : j + 64]
    sh, occ = np.ones_like(h), np.zeros_like(h)
    for d in np.geomspace(2.5, 520, 40):
        sh = np.minimum(sh, (h + SUN[1] * d + 0.15 - sample(X + SUN[0] * d, Z + SUN[2] * d)) / (d * 0.045 + 0.08))
    for d in (4, 10, 24, 55):
        for a in np.arange(8) * np.pi / 4:
            occ += np.clip((sample(X + np.cos(a) * d, Z + np.sin(a) * d) - h) / d, 0, 1)
    return smooth(0, 1, sh).astype(np.float32), np.clip(1 - occ / 32 * 1.5, 0.35, 1).astype(np.float32)


def byte(a):
    return np.clip(np.round(a * 255), 0, 255).astype(np.uint8)


# name, search centre, radius, wanted heading
VIEWS = [("Золотые дюны", -820, 420, 260, 5), ("Красные скалы", -900, -640, 220, 20), ("Пыльное марево", 560, 620, 260, 40),
         ("Розовый закат", 700, -900, 260, 330), ("Глиняная равнина", 900, 1150, 160, 60)]


CANYON = dict(title="Каньон", at=[-1190, -870], heading=124, lift=52, pitch=-0.3)     # from the air
FOOT = {"butte_a": 82, "butte_b": 184, "butte_c": 45, "spire": 12, "ledge": 25, "arch": 28}


def clear_of(rocks, x, z):
    """Metres to the nearest rock foot, and whether a rock stands between the point and the sun."""
    gap, shaded = 1e9, 0.0
    for r in rocks:
        dx, dz, s = r["at"][0] - x, r["at"][2] - z, r["scale"]
        gap = min(gap, math.hypot(dx, dz) - FOOT[r["name"]] * s)
        along = (dx * SUN[0] + dz * SUN[2]) / math.hypot(SUN[0], SUN[2])
        side = abs(dx * SUN[2] - dz * SUN[0]) / math.hypot(SUN[0], SUN[2])
        if 0 < along < world.TALL[r["name"]] * s / 0.25 and side < world.RADIUS[r["name"]] * s * 1.5 + 10:
            shaded = 1.0
    return gap, shaded


def main():
    global H
    with Pool(4) as pool:
        parts = pool.map(tile, range(0, N, 64), 1)
    H = np.concatenate([p[0] for p in parts])
    clay = np.concatenate([p[1] for p in parts])
    for _ in range(2):                                       # sharp crests would show the 2 m grid as teeth
        q = np.pad(H, 1, "edge")
        q = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
        H = ((q[:, :-2] + 2 * q[:, 1:-1] + q[:, 2:]) / 4).astype(np.float32)
    with Pool(4) as pool:
        parts = pool.map(light, range(0, N, 64), 1)
    sh, ao = (np.concatenate([p[k] for p in parts]) for k in (0, 1))
    print("height", H.min(), H.max())
    q = np.round((H + 60) / 0.005).astype(np.int64)
    assert q.min() >= 0 and q.max() < 65536
    os.makedirs(OUT, exist_ok=True)
    save = lambda a, n: Image.fromarray(a).save(os.path.join(OUT, n), optimize=True)
    save(np.stack([q >> 8, q & 255, q * 0], -1).astype(np.uint8), "height.png")
    gz, gx = np.gradient(H, STEP)
    L = np.sqrt(gx**2 + gz**2 + 1)
    save(np.stack([byte(-gx / L * 0.5 + 0.5), byte(-gz / L * 0.5 + 0.5), byte(sh), byte(ao)], -1), "relief.png")
    X, Z = np.meshgrid(AX, AX)
    slope = np.degrees(np.arccos(1 / L))
    X2, Z2 = X[::2, ::2] + 1, Z[::2, ::2] + 1
    half = lambda a: (a[::2, ::2] + a[1::2, ::2] + a[::2, 1::2] + a[1::2, 1::2]) / 4
    ripple = smooth(27, 17, half(slope)) * (0.45 + 0.55 * smooth(-0.4, 0.5, fbm(X2 / 23, Z2 / 23, 0, 2, 5)))
    save(np.stack([byte(half(clay)), byte(ripple), byte(ripple * 0)], -1), "surface.png")
    g = (np.arange(512) + 0.5) * 8 - HALF
    save(byte(world.weights(*np.meshgrid(g, g))), "biomes.png")
    rocks = []
    for name, x, z, s, yaw in world.rocks():
        a = np.linspace(0, 2 * np.pi, 12)
        base = min(sample(x + np.cos(a) * r * s, z + np.sin(a) * r * s).min() for r in (0, 8, 14))
        rocks.append(dict(name=name, at=[round(x, 2), round(float(base) - 0.6 * s, 2), round(z, 2)], scale=round(s, 3), yaw=round(yaw, 1)))
    views = []
    rng = np.random.default_rng(3)
    for title, cx, cz, rad, head in VIEWS:
        best = (-1e9, 0, 0)
        a = math.radians(head)
        for _ in range(900):
            x, z = cx + rng.uniform(-rad, rad), cz + rng.uniform(-rad, rad)
            i, j = int((x + HALF) / STEP), int((z + HALF) / STEP)
            gap, shaded = clear_of(rocks, x, z)
            ahead = max(float(sample(np.array(x + math.sin(a) * d), np.array(z - math.cos(a) * d))) - H[j, i] - d * 0.05 for d in (8, 20, 45, 90))
            score = sh[j - 4 : j + 5, i - 4 : i + 5].min() * 6 - slope[j - 2 : j + 3, i - 2 : i + 3].max() * 0.4 + min(gap - 25, 0) - shaded * 8 - max(ahead, 0) * 1.5 + min(H[j, i], 40) * 0.05
            best = max(best, (score, x, z))
        views.append(dict(title=title, at=[round(best[1], 1), round(best[2], 1)], heading=head))
        print(title, [round(v, 1) for v in best])
    views.insert(4, CANYON)
    json.dump(dict(sun=[round(float(v), 5) for v in SUN], rocks=rocks, views=views), open(os.path.join(OUT, "places.json"), "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
