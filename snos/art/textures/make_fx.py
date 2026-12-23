"""Sprites for smoke, fire and soot: python make_fx.py OUT_DIR"""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

out, r = sys.argv[1], np.random.default_rng(4)


def fbm(n, seed, base=4, octaves=5):
    g = np.random.default_rng(seed); o = np.zeros((n, n)); a = 1.0
    for i in range(octaves):
        k = base * 2 ** i; s = g.standard_normal((k + 3, k + 3)); y, x = np.mgrid[0:n, 0:n] / n * k + 1
        o += a * map_coordinates(s, [y, x], order=3); a *= 0.55
    return (o - o.min()) / (o.max() - o.min())


def puff(n, seed):
    """Density as a heap of soft balls; red is light from above, alpha is density."""
    g = np.random.default_rng(seed); y, x = np.mgrid[-1:1:n * 1j, -1:1:n * 1j]; h = np.zeros((n, n))
    for _ in range(26):
        a, d, s = g.uniform(0, 6.28), g.uniform(0, 0.5) ** 0.8, g.uniform(0.16, 0.36)
        h = np.maximum(h, np.sqrt(np.maximum(s * s - (x - d * np.cos(a)) ** 2 - (y - d * np.sin(a)) ** 2, 0)) + 0.12 * (1 - d))
    h = gaussian_filter(h, n / 60) + (fbm(n, seed) - 0.5) * 0.16
    gy, gx = np.gradient(gaussian_filter(h, n / 90)); light = np.clip(0.62 + (gy * 0.8 + gx * 0.35) * n * 0.16, 0.2, 1)
    edge = np.clip(1.02 - np.hypot(x, y), 0, 1)
    alpha = np.clip(h * 3.0 - 0.18, 0, 1) * np.clip(edge * 3.2, 0, 1)
    return light, gaussian_filter(alpha, n / 128)


n = 256; sheet = np.zeros((n * 2, n * 2, 4))
for i in range(4):
    l, a = puff(n, 30 + i); y, x = divmod(i, 2); sheet[y * n:(y + 1) * n, x * n:(x + 1) * n] = np.dstack([l, fbm(n, 60 + i), l, a])
Image.fromarray((sheet * 255).clip(0, 255).astype(np.uint8)).save(f"{out}/puffs.webp", quality=90, exact=True)
n = 512; y, x = np.mgrid[-1:1:n * 1j, -1:1:n * 1j]; d = np.hypot(x, y); ang = np.arctan2(y, x)
rays = map_coordinates(r.random(64), [(ang / (2 * np.pi) * 64) % 63], order=1, mode="wrap")
a = np.clip(1.15 - d * (1.15 + 0.55 * rays) + (fbm(n, 9) - 0.5) * 0.9, 0, 1) * np.clip((1 - d) * 4, 0, 1)
Image.fromarray((np.dstack([np.zeros((n, n, 3)), a * 0.93]) * 255).astype(np.uint8)).save(f"{out}/scorch.webp", quality=88, exact=True)
