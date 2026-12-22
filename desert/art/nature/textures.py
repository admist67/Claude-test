"""Tileable textures for the desert, made from filtered noise. Run: /opt/blender-py/bin/python art/nature/textures.py OUT"""
import os
import sys

import bpy
import numpy as np

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
rng = np.random.default_rng(7)


def spec_noise(n, filt, seed):
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.normal(size=(n, n)))
    ky, kx = np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n, indexing="ij")
    a = np.real(np.fft.ifft2(f * filt(kx, ky)))
    return (a - a.mean()) / a.std()


def fbm(n, k0, k1, slope, seed):
    def f(kx, ky):
        k = np.hypot(kx, ky)
        return np.where((k >= k0) & (k <= k1), 1 / np.maximum(k, 1) ** slope, 0)
    return spec_noise(n, f, seed)


def norm01(a, s=2.5):
    return np.clip(a / (2 * s) + 0.5, 0, 1)


def normal(h, size_m, n):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * size_m / n)
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * size_m / n)
    l = np.sqrt(dx**2 + dy**2 + 1)
    return -dx / l * 0.5 + 0.5, -dy / l * 0.5 + 0.5


def save(name, *ch):
    n = ch[0].shape[0]
    px = np.ones((n, n, 4), np.float32)
    for i, c in enumerate(ch):
        px[..., i] = c
    im = bpy.data.images.new(name, n, n, alpha=len(ch) > 3)
    im.colorspace_settings.name = "Non-Color"
    im.alpha_mode = "CHANNEL_PACKED"
    im.pixels.foreach_set(px[::-1].ravel())     # row 0 at the top
    im.filepath_raw = f"{out}/{name}.png"
    im.file_format = "PNG"
    im.save()


# Wind ripples: a narrow band around one wavelength, stretched along the crests -> natural forks.
N, S = 1024, 4.0
k = S / 0.135


def ripple_band(kx, ky):
    d = ((np.abs(ky) - k) / (k * 0.16)) ** 2 + (kx / (k * 0.20)) ** 2
    return np.exp(-d)


rip = spec_noise(N, ripple_band, 3)
amp = 0.55 + 0.45 * norm01(fbm(N, 1, 6, 1.0, 11))
rip = np.tanh(rip * 0.9) * amp
rip = np.where(rip > 0, rip**1.0, rip * 0.75)          # sharper crests, flatter troughs
skew = np.roll(rip, 4, 0) * 0.35 + rip * 0.65          # gentle windward, steeper lee side
grain = fbm(N, 90, 500, 0.3, 5)
h = skew * 0.0085 + grain * 0.00022
nx, ny = normal(h, S, N)
save("sand_ripple", nx, ny, norm01(skew, 1.0))

# Coarse grains and pebbly dust, close range
g = fbm(512, 20, 256, 0.45, 21)
peb = np.maximum(fbm(512, 12, 60, 0.4, 22) - 1.5, 0)
nx, ny = normal(g * 0.0007 + peb * 0.004, 1.0, 512)
save("sand_grain", nx, ny, norm01(g + peb * 2))

# Macro variation: four independent octaves sets
save("noise", norm01(fbm(512, 1, 40, 1.4, 31)), norm01(fbm(512, 3, 90, 1.2, 32)), norm01(fbm(512, 8, 200, 0.9, 33)), norm01(fbm(512, 1, 8, 1.0, 34)))

# Rock: ridged noise, cracks and pits
a = fbm(N, 2, 200, 1.35, 41)
rd = 1 - np.abs(fbm(N, 3, 120, 1.3, 42))
cr = np.minimum(np.abs(fbm(N, 2, 40, 1.5, 43)) * 6, 1)
cr2 = np.minimum(np.abs(fbm(N, 6, 120, 1.4, 44)) * 5, 1)
h = a * 0.045 + rd * 0.05 + cr * 0.045 + cr2 * 0.018 + fbm(N, 60, 500, 0.6, 45) * 0.0035
nx, ny = normal(h, 4.0, N)
save("rock", nx, ny, norm01((h - h.mean()) / h.std()), np.clip(cr * 0.6 + cr2 * 0.4, 0, 1))


# Cracked dry clay: distance to Voronoi borders on a torus
def voronoi(n, cells, seed):
    r = np.random.default_rng(seed)
    pts = (np.stack(np.meshgrid(np.arange(cells), np.arange(cells)), -1).reshape(-1, 2) + r.uniform(0.1, 0.9, (cells * cells, 2))) / cells
    yy, xx = np.meshgrid(np.arange(n) / n, np.arange(n) / n, indexing="ij")
    wob = 0.012
    xx = xx + fbm(n, 3, 40, 1.2, seed + 1) * wob * 0.5
    yy = yy + fbm(n, 3, 40, 1.2, seed + 2) * wob * 0.5
    d1 = np.full((n, n), 9.0)
    d2 = np.full((n, n), 9.0)
    idx = np.zeros((n, n), int)
    for i, (px, py) in enumerate(pts):
        dx = np.abs(xx - px) % 1
        dy = np.abs(yy - py) % 1
        d = np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy))
        m = d < d1
        d2 = np.where(m, d1, np.minimum(d2, d))
        idx = np.where(m, i, idx)
        d1 = np.where(m, d, d1)
    return (d2 - d1) * cells, r.uniform(size=cells * cells)[idx]


e, tone = voronoi(N, 11, 51)
crack = np.clip((e - 0.02) / 0.10, 0, 1)
curl = np.clip(1 - e / 0.45, 0, 1) * 0.35
h = crack**0.6 * 0.011 + curl * 0.004 * crack + fbm(N, 20, 400, 0.8, 53) * 0.0006
nx, ny = normal(h, 3.0, N)
save("clay", nx, ny, crack, tone)

# Soft dust puff
n = 256
yy, xx = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, n), indexing="ij")
r = np.hypot(xx, yy)
d = np.clip(1 - r + fbm(n, 2, 22, 1.9, 61) * 0.15, 0, 1) * np.clip((1 - r) * 3, 0, 1)
hgt = d + fbm(n, 2, 14, 2.0, 62) * 0.06
gx = np.gradient(hgt, axis=1) * n / 6
gy = np.gradient(hgt, axis=0) * n / 6
save("puff", np.clip(0.5 - gx * 0.5, 0, 1), np.clip(0.5 + gy * 0.5, 0, 1), np.ones((n, n)), np.clip(d**1.4 * 1.15, 0, 1))
print("textures ok")
