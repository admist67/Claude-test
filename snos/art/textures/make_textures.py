"""Tileable PBR textures from numpy only: <name>_a colour, <name>_n normal, <name>_r (webp)
occlusion/roughness/metal. Run: python make_textures.py OUT_DIR [name ...]"""
import sys, zlib
from multiprocessing import Pool
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates, distance_transform_edt
from scipy.spatial import cKDTree

N = 1024
Y, X = np.mgrid[0:N, 0:N] / N


def noise(rng, scale=4.0, slope=2.0, stretch=(1, 1)):
    """Periodic fractal noise 0..1; scale is the size of the largest blobs, blobs per tile.
    stretch[0] < 1 draws the blobs out along Y."""
    f = np.fft.fft2(rng.standard_normal((N, N)))
    ky = np.fft.fftfreq(N) * N * stretch[1]
    kx = np.fft.fftfreq(N) * N * stretch[0]
    k = np.hypot(ky[:, None], kx[None, :])
    amp = np.where(k < scale * 0.5, 0, 1 / np.maximum(k, 1) ** slope)
    out = np.real(np.fft.ifft2(f * amp))
    lo, hi = np.percentile(out, [0.5, 99.5])
    return np.clip((out - lo) / (hi - lo), 0, 1)


def cells(rng, count):
    pts = rng.random((count, 2))
    d, i = cKDTree(pts, boxsize=1).query(np.stack([Y, X], -1).reshape(-1, 2) % 1, k=2)
    return d[:, 0].reshape(N, N), d[:, 1].reshape(N, N), i[:, 0].reshape(N, N)


def smooth(lo, hi, x):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = t[..., None] if np.ndim(t) in (1, 2) else t
    return a * (1 - t) + b * t


def rgb(*c):
    return np.array(c, float) / 255


def blur(x, s):
    return gaussian_filter(x, s, mode="wrap")


def finish(name, out, col, h, rough, metal=0.0, metres=2.0, bump=1.0, size=N):
    """h is a height in millimetres, size the side of the saved pictures."""
    px = metres * 1000 / N
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * px) * bump
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * px) * bump
    n = np.stack([-gx, gy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    ao = np.clip(1 - np.maximum(blur(h, 6) - h, 0) * 0.09, 0.35, 1)
    save = lambda a, s: Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).resize((size, size), Image.BOX).save(f"{out}/{name}_{s}.webp", quality=91, method=4)
    save(col, "a")
    save(n * 0.5 + 0.5, "n")
    save(np.stack([ao, np.broadcast_to(rough, h.shape), np.broadcast_to(metal, h.shape)], -1), "r")


def brick_layout(rng, rows=28, cols=8, joint=0.13):
    warp = (noise(rng, 24, 1.6) - 0.5) * 0.10
    v = Y * rows + warp
    row = np.floor(v).astype(int)
    u = X * cols + (row % 2) * 0.5 + warp * 0.35
    col = np.floor(u).astype(int)
    fu, fv = u - col, v - row
    edge = np.minimum(np.minimum(fv, 1 - fv) * 75, np.minimum(fu, 1 - fu) * 260)
    ident = (row % rows) * cols + col % cols
    return edge, ident, fu, fv


def tex_brick(rng, out, name="brick"):
    edge, ident, fu, fv = brick_layout(rng)
    chip, grain, dirt = noise(rng, 30, 1.3), noise(rng, 90, 0.8), noise(rng, 3, 1.8)
    r = rng.random(300)[ident]
    r2 = rng.random(300)[ident]
    face = smooth(4.0, 7.5, edge - (chip - 0.45) * 9)
    spalled = smooth(0.62, 0.74, chip + (r2 > 0.9) * 0.28) * face
    base = mix(rgb(128, 58, 42), rgb(172, 90, 62), r)
    base = mix(base, rgb(98, 46, 40), (r2 < 0.14).astype(float) * 0.8)
    base = mix(base, rgb(188, 116, 84), spalled * 0.7)
    base = base * (0.80 + 0.36 * grain[..., None])
    mortar = mix(rgb(142, 132, 118), rgb(176, 166, 148), noise(rng, 60, 1.0))
    col = mix(mortar, base, face)
    col = mix(col, col * rgb(150, 140, 125), smooth(0.5, 0.95, dirt) * 0.6)
    col = mix(col, rgb(196, 186, 172), smooth(0.80, 0.97, noise(rng, 8, 1.7)) * 0.35)
    tilt = (rng.random(300)[ident] - 0.5) * (fu - 0.5) * 3 + (rng.random(300)[ident]) * 2.0
    h = face * (8 + tilt) - spalled * 4.5 + grain * 1.3 + chip * 1.4
    finish(name, out, col, h, 0.93 - 0.08 * face, metres=2.08)


def tex_block(rng, out):
    """Pale blocks of aerated concrete, 52 by 30 cm, glued with thin joints that were smeared here and there."""
    rows, cols = 7, 4
    warp = (noise(rng, 16, 1.6) - 0.5) * 0.02
    v = Y * rows + warp; row = np.floor(v).astype(int)
    u = X * cols + (row % 2) * 0.5 + warp; col = np.floor(u).astype(int)
    fu, fv = u - col, v - row
    edge = np.minimum(np.minimum(fv, 1 - fv) * 300, np.minimum(fu, 1 - fu) * 520)
    ident = (row % rows) * cols + col % cols
    grain, pores, dirt, chip = noise(rng, 90, 0.7), noise(rng, 180, 0.3), noise(rng, 3, 1.8, (1, 0.35)), noise(rng, 26, 1.3)
    face = smooth(2.0, 5.0, edge - np.maximum(chip - 0.62, 0) * 60)
    glue = smooth(0.62, 0.72, noise(rng, 9, 1.4)) * (1 - smooth(6, 16, edge))
    r = rng.random(64)[ident]
    c = mix(rgb(186, 184, 176), rgb(208, 206, 198), r) * (0.88 + 0.16 * grain[..., None])
    c = mix(c, c * 0.72, smooth(0.72, 0.86, pores))
    c = mix(rgb(120, 116, 108), c, face)
    c = mix(c, rgb(168, 164, 154), glue * 0.8)
    c = mix(c, c * rgb(168, 156, 134), smooth(0.45, 0.95, dirt) * 0.7)
    finish("block", out, c, face * 4 + glue * 2 + grain * 0.8 - smooth(0.72, 0.86, pores) * 1.0, 0.95, metres=2.08)


def tex_brick_silicate(rng, out):
    """White sand-lime bricks in grey mortar: even, a few yellowish ones, chipped edges, faint streaks of rain."""
    edge, ident, fu, fv = brick_layout(rng)
    chip, grain, rain = noise(rng, 30, 1.3), noise(rng, 110, 0.7), noise(rng, 3, 1.5, (0.12, 1))
    r, r2 = rng.random(300)[ident], rng.random(300)[ident]
    face = smooth(3.0, 5.5, edge - (chip - 0.45) * 5)
    base = mix(rgb(186, 182, 174), rgb(206, 203, 196), r)
    base = mix(base, rgb(200, 188, 162), (r2 < 0.16).astype(float) * 0.7)
    base = base * (0.90 + 0.18 * grain[..., None])
    mortar = mix(rgb(150, 146, 139), rgb(172, 168, 160), noise(rng, 60, 1.0))
    col = mix(mortar, base, face)
    col = mix(col, col * rgb(196, 188, 174), smooth(0.45, 0.95, rain) * 0.6)
    h = face * (7 + (rng.random(300)[ident] - 0.5) * (fu - 0.5) * 2 + r2 * 1.5) + grain * 0.9 + chip * 1.0
    finish("brick_silicate", out, col, h, 0.94 - 0.05 * face, metres=2.08, bump=0.5)


def tex_net(rng, out):
    """One panel of the cloth on a scaffold: woven strips, hanging folds, hems with eyelets, dust and faded folds. Pale,
    the surface library gives the colour."""
    fold = noise(rng, 1.2, 2.7, (0.13, 1)) * 0.85 + noise(rng, 3, 2.0, (0.16, 1)) * 0.15
    strips = 0.5 + 0.5 * np.sin(2 * np.pi * X * 128) * np.sign(np.sin(2 * np.pi * Y * 64))
    grain, dust = noise(rng, 120, 0.6), noise(rng, 3, 1.7, (0.5, 1))
    side = np.minimum(np.minimum(X, 1 - X) * 2.5, np.minimum(Y, 1 - Y) * 2.0)  # metres from the edge of the panel
    hem = 1 - smooth(0.045, 0.052, side)
    sewn = np.exp(-((side - 0.047) / 0.003) ** 2) * (np.sin(2 * np.pi * (X + Y) * 90) > -0.2)
    near = lambda a, step: np.abs((a / step + 0.5) % 1 - 0.5) * step
    ring = np.minimum(np.hypot(near(X * 2.5 + 0.25, 0.5), np.minimum(Y, 1 - Y) * 2.0 - 0.024), np.hypot(near(Y * 2.0 + 0.25, 0.5), np.minimum(X, 1 - X) * 2.5 - 0.024))
    tone = 0.54 + 0.46 * fold + (strips - 0.5) * 0.16 + (grain - 0.5) * 0.16 + hem * 0.10 - sewn * 0.18
    col = np.repeat(tone[..., None], 3, 2) * rgb(214, 214, 208)
    col = mix(col, rgb(196, 188, 166), smooth(0.55, 1.0, dust) * 0.40 + smooth(0.80, 1.0, Y) * 0.22)
    col = mix(col, rgb(150, 150, 146), (ring < 0.016).astype(float)); col = mix(col, rgb(20, 20, 20), (ring < 0.008).astype(float))
    finish("net", out, col, fold * 95 + strips * 1.2 + hem * 1.5 - sewn * 1.5, 0.92, metres=2.5)


def tex_brick_core(rng, out):
    """The broken inside of a wall: rough clay, mortar smears."""
    edge, ident, _, _ = brick_layout(rng)
    lump, grain = noise(rng, 14, 1.5), noise(rng, 80, 0.8)
    r = rng.random(300)[ident]
    face = smooth(1.0, 6.0, edge)
    col = mix(rgb(176, 88, 58), rgb(206, 118, 80), r) * (0.72 + 0.5 * grain[..., None])
    col = mix(rgb(178, 168, 150), col, face * smooth(0.25, 0.45, lump))
    finish("brick_core", out, col, lump * 26 + grain * 3 + face * 3, 0.96, metres=2.08)


def tex_brick_set(rng, out):
    """Bricks set on edge without mortar, as on a kiln car: rows of ends with gaps, then rows of long sides. Pale, the
    surface library gives the colour of raw or of burnt clay."""
    warp = (noise(rng, 20, 1.6) - 0.5) * 0.05
    v = Y * 16 + warp
    row = np.floor(v).astype(int) % 16
    ends = row % 2 == 0
    count = np.where(ends, 20, 8)
    u = X * count + rng.random(16)[row] + warp * 0.4
    col = np.floor(u).astype(int)
    fu, fv = u - col, v - np.floor(v)
    ident = (row * 32 + col % count) % 512
    gap = np.where(ends, 17.0, 4.0) + (rng.random(512)[ident] - 0.5) * np.where(ends, 14.0, 4.0)  # millimetres on each side
    edge = np.minimum(np.minimum(fv, 1 - fv) * 130 - 1.5, np.minimum(fu, 1 - fu) * 2080 / count - gap)
    grain, chip = noise(rng, 90, 0.8), noise(rng, 26, 1.3)
    face = smooth(0.0, 3.0, edge - (chip - 0.5) * 7)
    tone = 0.74 + 0.3 * rng.random(512)[ident] + (grain - 0.5) * 0.2
    clay = mix(rgb(196, 178, 160), rgb(172, 150, 130), noise(rng, 5, 1.7)) * tone[..., None]
    h = face * (30 + rng.random(512)[ident] * 9) + grain * 1.2 + chip * 1.5
    finish("brick_set", out, mix(rgb(26, 21, 18), clay, face), h, 0.95, metres=2.08, bump=0.5, size=512)


def tex_tiles(rng, out):
    """Glazed tiles, fourteen in a row, some gone. Pale, the surface library gives the colour; many times smaller it is a
    mosaic."""
    warp = (noise(rng, 12, 1.8) - 0.5) * 0.03
    u, v = X * 14 + warp, Y * 14 + np.roll(warp, 300, 0)
    col, row = np.floor(u).astype(int) % 14, np.floor(v).astype(int) % 14
    ident = row * 14 + col
    fu, fv = u - np.floor(u), v - np.floor(v)
    grain, chip = noise(rng, 90, 0.8), noise(rng, 22, 1.4)
    edge = np.minimum(np.minimum(fu, 1 - fu), np.minimum(fv, 1 - fv)) * 148 - 1.6 - smooth(0.66, 0.9, chip) * 16
    face = smooth(0.0, 1.6, edge) * (rng.random(196)[ident] > 0.035)
    tone = 0.86 + 0.16 * rng.random(196)[ident] + (grain - 0.5) * 0.06
    glaze = mix(rgb(226, 224, 214), rgb(176, 166, 146), smooth(0.45, 0.95, noise(rng, 5, 1.7)) * 0.7) * tone[..., None]
    bed = mix(rgb(104, 98, 88), rgb(140, 132, 118), grain)
    tilt = (rng.random(196)[ident] - 0.5) * (fu - 0.5) * 2
    finish("tiles", out, mix(bed, glaze, face), face * (5 + tilt) + (1 - face) * grain * 1.5, 0.92 - 0.45 * face, metres=2.08, size=512)


def tex_plaster(rng, out):
    big, fine = noise(rng, 5, 1.7), noise(rng, 60, 0.9)
    peel = smooth(0.70, 0.725, big + (fine - 0.5) * 0.10)
    d1, d2, i = cells(rng, 26)
    w = (noise(rng, 14, 1.6) - 0.5) * 0.012
    crack = (1 - smooth(0.0, 0.0035, d2 - d1 + np.abs(w))) * smooth(0.45, 0.65, noise(rng, 4, 2))
    edge, ident, fu, fv = brick_layout(np.random.default_rng(5))
    r = rng.random(300)[ident]
    face = smooth(3, 7, edge)
    brick = mix(rgb(150, 138, 120), mix(rgb(132, 62, 44), rgb(170, 92, 64), r), face) * (0.8 + 0.35 * fine[..., None])
    wall = mix(rgb(206, 192, 164), rgb(224, 213, 190), noise(rng, 6, 1.6)) * (0.92 + 0.13 * fine[..., None])
    streak = noise(rng, 5, 1.6, (0.12, 1))
    wall = mix(wall, rgb(142, 126, 102), smooth(0.55, 0.95, streak) * 0.45)
    wall = mix(wall, rgb(110, 96, 80), crack * 0.8)
    rim = smooth(0.0, 1.0, peel) * (1 - peel) * 4
    col = mix(mix(wall, rgb(238, 230, 214), np.clip(rim, 0, 1) * 0.6), brick, peel)
    h = (1 - peel) * 14 + peel * face * 6 + fine * 1.6 + noise(rng, 10, 1.8) * 5 * (1 - peel) - crack * 5
    finish("plaster", out, col, h, 0.9 + 0.05 * peel, metres=2.08)


def grain_field(rng, along=0, knots=5, lines=26):
    """Wood grain running along Y; returns fine fibres, rings pattern and knot mask."""
    warp = (noise(rng, 3, 2.4, (0.3, 1)) - 0.5) * 0.035
    knot = np.zeros((N, N))
    for _ in range(knots):
        cy, cx = rng.random(2)
        dy = (Y - cy + 0.5) % 1 - 0.5
        dx = (X - cx + 0.5) % 1 - 0.5
        g = np.exp(-((dx / 0.018) ** 2 + (dy / 0.03) ** 2))
        warp += np.exp(-((dx / 0.05) ** 2 + (dy / 0.10) ** 2)) * 0.03 * np.sign(dx + 1e-6)
        knot = np.maximum(knot, g)
    rings = 0.5 + 0.5 * np.sin((X + warp) * 2 * np.pi * lines + noise(rng, 3, 2, (0.2, 1)) * 4)
    fibre = noise(rng, 26, 0.9, (0.035, 1))
    return fibre, rings, knot


def wood(rng, dark, light, silver=0.0, knots=5):
    fibre, rings, knot = grain_field(rng, knots=knots)
    col = mix(dark, light, 0.55 * fibre + 0.45 * rings)
    col = mix(col, rgb(150, 143, 132), silver * smooth(0.3, 0.8, noise(rng, 5, 1.6, (0.25, 1))))
    split = smooth(0.80, 0.92, noise(rng, 16, 1.2, (0.03, 1)))
    col = mix(col, dark * 0.35, split * 0.85)
    col = mix(col, dark * 0.45, smooth(0.3, 0.9, knot))
    h = fibre * 2.2 + rings * 1.0 - split * 5 - knot * 1.5
    return col, h


def tex_wood_old(rng, out):
    col, h = wood(rng, rgb(74, 54, 40), rgb(142, 112, 84), 0.6)
    col = mix(col, rgb(70, 62, 48), smooth(0.6, 0.95, noise(rng, 4, 1.8)) * 0.5)
    finish("wood_old", out, col, h, 0.88)


def tex_wood_raw(rng, out):
    col, h = wood(rng, rgb(176, 122, 70), rgb(230, 186, 126), 0.0, 3)
    finish("wood_raw", out, col, h * 1.8, 0.82)


def tex_wood_end(rng, out):
    warp = (noise(rng, 4, 2) - 0.5) * 0.05
    d = np.hypot(X - 0.5, Y - 0.5) + warp
    rings = 0.5 + 0.5 * np.sin(d * 2 * np.pi * 26)
    a = np.arctan2(Y - 0.5, X - 0.5)
    ray = np.zeros((N, N))
    for t in rng.uniform(-np.pi, np.pi, 7):
        ray = np.maximum(ray, (1 - smooth(0.0, 0.05, np.abs(np.angle(np.exp(1j * (a - t)))))) * smooth(0.02, 0.2, d))
    col = mix(rgb(120, 86, 54), rgb(186, 144, 94), rings * 0.6 + noise(rng, 50, 1) * 0.4)
    col = mix(col, rgb(116, 106, 94), 0.35 + 0.3 * noise(rng, 5, 1.7))
    col = mix(col, rgb(38, 28, 20), ray * 0.8)
    finish("wood_end", out, col, rings * 2 - ray * 8, 0.9, metres=0.4)


def tex_paint(rng, out):
    wcol, wh = wood(rng, rgb(84, 64, 48), rgb(150, 122, 94), 0.5)
    flake = smooth(0.60, 0.65, noise(rng, 14, 1.4, (0.22, 1)) * 0.62 + noise(rng, 3, 2) * 0.38)
    paint = rgb(236, 236, 232) * (0.86 + 0.16 * noise(rng, 8, 1.4)[..., None])
    finish("paint", out, mix(paint, wcol * 1.1, flake), (1 - flake) * 4 + wh * (0.3 + 0.7 * flake), 0.62 + 0.25 * flake)


def tex_slate(rng, out):
    fine, blot = noise(rng, 70, 0.8), noise(rng, 5, 1.6)
    col = mix(rgb(112, 110, 106), rgb(158, 154, 146), blot) * (0.82 + 0.3 * fine[..., None])
    streak = noise(rng, 14, 1.4, (0.08, 1))
    col = mix(col, rgb(70, 66, 62), smooth(0.55, 0.9, streak) * 0.55)
    moss = smooth(0.66, 0.82, noise(rng, 9, 1.3) * 0.7 + blot * 0.3)
    col = mix(col, mix(rgb(74, 80, 38), rgb(122, 118, 62), fine), moss * 0.8)
    finish("slate", out, col, fine * 1.5 + moss * (4 + 4 * fine), 0.92)


def tex_concrete(rng, out):
    fine, mid, blot = noise(rng, 90, 0.7), noise(rng, 20, 1.3), noise(rng, 4, 1.8)
    pits = smooth(0.84, 0.92, noise(rng, 60, 1.0))
    col = mix(rgb(122, 118, 110), rgb(168, 162, 150), blot * 0.6 + mid * 0.4) * (0.86 + 0.22 * fine[..., None])
    d1, _, i = cells(rng, 900)
    stone = (1 - smooth(0.006, 0.010, d1)) * smooth(0.55, 0.7, mid)
    col = mix(col, mix(rgb(96, 88, 80), rgb(150, 138, 122), rng.random(900)[i]), stone * 0.6)
    finish("concrete", out, mix(col, col * 0.5, pits), fine * 1.4 + mid * 3 - pits * 5 + stone * 3, 0.93)


def tex_rust(rng, out):
    blot, mid, fine = noise(rng, 4, 1.7), noise(rng, 20, 1.2), noise(rng, 70, 0.8)
    streak = noise(rng, 9, 1.5, (0.1, 1))
    bare = smooth(0.42, 0.5, blot * 0.55 + streak * 0.35 + (mid - 0.5) * 0.35)
    rust = mix(rgb(92, 44, 24), rgb(168, 88, 42), mid) * (0.7 + 0.5 * fine[..., None])
    paint = mix(rgb(116, 134, 128), rgb(150, 160, 148), streak) * (0.9 + 0.12 * fine[..., None])
    paint = mix(paint, rgb(140, 84, 50), smooth(0.45, 0.85, streak) * 0.5)
    finish("rust", out, mix(paint, rust, bare), (1 - bare) * 1.5 + fine * bare * 2.5 + mid * bare * 2, 0.55 + 0.35 * bare, 0.15)


def tex_dirt(rng, out):
    big, mid, fine = noise(rng, 5, 1.7), noise(rng, 24, 1.3), noise(rng, 90, 0.7)
    d1, d2, i = cells(rng, 1300)
    size = rng.random(1300)[i]
    peb = (1 - smooth(0.004, 0.009, d1 / (0.35 + size))) * (size > 0.45)
    col = mix(rgb(94, 72, 50), rgb(144, 114, 80), big * 0.5 + mid * 0.5) * (0.78 + 0.4 * fine[..., None])
    col = mix(col, mix(rgb(120, 108, 92), rgb(176, 162, 140), rng.random(1300)[i]), peb * 0.75)
    finish("dirt", out, col, big * 14 + mid * 8 + fine * 2 + peb * 7, 0.97)


def tex_turf(rng, out):
    big, fine = noise(rng, 5, 1.6), noise(rng, 90, 0.7)
    h = np.zeros((N, N)); tone = np.zeros((N, N))
    img = np.zeros((N, N)); val = np.zeros((N, N))
    for k in range(9000):
        x, y, a, l = rng.random(), rng.random(), rng.random() * 2 * np.pi, rng.uniform(12, 46)
        t = np.arange(0, l)
        bend = rng.uniform(-0.012, 0.012)
        px = (x * N + np.cos(a + bend * t) * t).astype(int) % N
        py = (y * N + np.sin(a + bend * t) * t).astype(int) % N
        z = k / 9000 + t / l * 0.4
        for o in (0, 1):
            img[py, (px + o) % N] = z
            val[py, (px + o) % N] = rng.random()
    blade = smooth(0.1, 0.4, img)
    col = mix(rgb(70, 56, 36), rgb(98, 80, 50), fine)
    grass = mix(rgb(84, 92, 40), rgb(176, 154, 88), np.clip(val * 0.75 + big * 0.35, 0, 1)) * (0.5 + 0.55 * np.clip(img, 0, 1.2)[..., None])
    finish("turf", out, mix(col, grass, blade), img * 13 + big * 10, 0.95)


def tex_bark(rng, out):
    f = noise(rng, 12, 1.2, (0.18, 1)); g = noise(rng, 60, 0.9)
    ridge = smooth(0.35, 0.65, f)
    col = mix(rgb(44, 34, 27), rgb(118, 98, 78), ridge) * (0.75 + 0.45 * g[..., None])
    finish("bark", out, col, ridge * 16 + g * 3, 0.95, metres=1.0)


def tex_leaves(rng, out):
    """A twig card with alpha, leaves overlap from the stem outwards."""
    n = 512
    yy, xx = np.mgrid[0:n, 0:n] / n
    col, a, z = np.zeros((n, n, 3)), np.zeros((n, n)), np.full((n, n), 0.5)
    nrm = np.zeros((n, n, 2))
    leaves = []
    for s in range(5):
        ang = np.pi / 2 + (s - 2) * 0.42 + rng.normal(0, 0.05)
        ln = rng.uniform(0.62, 0.86) * (1 - 0.10 * abs(s - 2))
        for t in np.linspace(0.12, 1, 11):
            for side in (-1, 1):
                leaves.append((0.5 + np.cos(ang) * ln * t, 0.98 - np.sin(ang) * ln * t, ang + side * rng.uniform(0.5, 1.15), t))
        t = np.linspace(0, 1, 500)
        px = np.clip(((0.5 + np.cos(ang) * ln * t) * n).astype(int), 0, n - 1)
        py = np.clip(((0.98 - np.sin(ang) * ln * t) * n).astype(int), 0, n - 1)
        for o in range(-1, 2):
            a[py, np.clip(px + o, 0, n - 1)] = 1; col[py, np.clip(px + o, 0, n - 1)] = rgb(84, 66, 46)
    rng.shuffle(leaves)
    for cx, cy, an, t in leaves:
        L, W = rng.uniform(0.085, 0.125), rng.uniform(0.028, 0.040)
        dx, dy = np.cos(an), -np.sin(an)
        u = ((xx - cx) * dx + (yy - cy) * dy) / L
        v = (-(xx - cx) * dy + (yy - cy) * dx) / W
        m = (u > 0) & (u < 1) & (np.abs(v) < np.sin(np.pi * np.clip(u, 0, 1) ** 0.75))
        tone = rng.random()
        c = mix(rgb(96, 118, 46), rgb(164, 170, 74), np.full(m.sum(), tone)) * (0.84 + 0.18 * np.minimum(np.abs(v[m]) * 3, 1))[:, None]
        col[m] = c; a[m] = 1
    pad = distance_transform_edt(a == 0, return_distances=False, return_indices=True)
    col = col[pad[0], pad[1]]
    Image.fromarray((np.clip(np.dstack([col, a]), 0, 1) * 255).astype(np.uint8)).save(f"{out}/leaves_a.webp", quality=92)


def tex_wallpaper(rng, out):
    """Faded stripes with small flowers, stained and peeling off in places."""
    n = 10
    stripe = smooth(0.42, 0.46, np.abs((X * n) % 1 - 0.5))
    u, v = (X * n) % 1 - 0.5, (Y * n + np.floor(X * n) * 0.5) % 1 - 0.5
    d, a = np.hypot(u, v), np.arctan2(v, u)
    flower = 1 - smooth(0.13, 0.16, d / (0.72 + 0.28 * np.cos(5 * a)))
    heart = 1 - smooth(0.035, 0.05, d)
    leaf = (1 - smooth(0.018, 0.03, np.abs(u - 0.04 * np.sin(v * 9)))) * smooth(0.12, 0.16, np.abs(v)) * (1 - smooth(0.30, 0.36, np.abs(v)))
    col = mix(rgb(226, 219, 200), rgb(205, 194, 168), stripe)
    col = mix(col, rgb(142, 150, 110), leaf * 0.7); col = mix(col, rgb(196, 140, 122), flower * 0.8); col = mix(col, rgb(216, 184, 110), heart)
    big, fine = noise(rng, 4, 1.8), noise(rng, 60, 0.9)
    col = mix(col, rgb(150, 124, 84), smooth(0.55, 0.95, noise(rng, 4, 1.8, (0.2, 1))) * 0.5) * (0.92 + 0.1 * fine[..., None])
    peel = smooth(0.80, 0.81, big + (fine - 0.5) * 0.04)
    col = mix(col, mix(rgb(190, 180, 160), rgb(160, 148, 126), fine), peel)
    finish("wallpaper", out, col, (1 - peel) * 3 + fine * 0.5, 0.86, metres=2.08)


def tex_bark_birch(rng, out):
    g = noise(rng, 60, 0.9); dash = noise(rng, 22, 1.1, (1, 0.12)); low = noise(rng, 5, 1.8)
    mark = smooth(0.72, 0.78, dash)
    col = mix(mix(rgb(222, 218, 208), rgb(196, 186, 170), low), rgb(44, 38, 34), mark) * (0.9 + 0.14 * g[..., None])
    finish("bark_birch", out, col, -mark * 5 + g, 0.8, metres=1.0)


def tex_hay(rng, out):
    a, b = noise(rng, 34, 0.7, (0.05, 1)), noise(rng, 34, 0.7, (1, 0.06))
    pick = smooth(0.45, 0.55, noise(rng, 14, 1.2)); f = a * (1 - pick) + b * pick
    col = mix(rgb(104, 80, 40), rgb(226, 194, 112), smooth(0.15, 0.85, f)) * (0.85 + 0.25 * noise(rng, 6, 1.6)[..., None])
    finish("hay", out, col, f * 14, 0.95, metres=1.0)


def tex_sign_village(rng, out):
    from PIL import ImageDraw, ImageFont
    w, h = 768, 256
    im = Image.new("RGB", (w, h), (232, 230, 222)); d = ImageDraw.Draw(im)
    d.rectangle((10, 10, w - 11, h - 11), outline=(30, 30, 32), width=8)
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 118)
    d.text((w / 2, h / 2 - 4), "ЛИПОВКА", font=font, fill=(30, 30, 32), anchor="mm")
    col = np.asarray(im).astype(float) / 255
    rust = np.array(Image.fromarray((noise(rng, 7, 1.5) * 255).astype(np.uint8)).resize((w, h))) / 255
    rust = smooth(0.68, 0.8, rust)[..., None]
    col = col * (1 - rust) + rgb(120, 66, 36) * rust
    Image.fromarray((col * 255).astype(np.uint8)).save(f"{out}/sign_village_a.webp", quality=92)


def tex_sign_site(rng, out):
    """The board at the gate: the house as it was to be, who builds it, and the year in which it was to be done."""
    from PIL import ImageDraw, ImageFont, ImageFilter
    w, h, q = 1280, 720, 2
    im = Image.new("RGB", (w * q, h * q)); d = ImageDraw.Draw(im)
    box = lambda x0, y0, x1, y1, c: d.rectangle((x0 * q, y0 * q, x1 * q, y1 * q), fill=c)
    font = lambda size, bold=True: ImageFont.truetype(f"/usr/share/fonts/truetype/dejavu/DejaVuSans{'-Bold' if bold else ''}.ttf", size * q)
    for y in range(h * q):  # sky of a brochure
        f = min(y / (430 * q), 1.0); d.line((0, y, w * q, y), fill=tuple(int(a + (b - a) * f) for a, b in zip((70, 140, 205), (214, 232, 240))))
    for cx, cy, r in ((150, 110, 34), (200, 96, 46), (255, 112, 36), (700, 70, 26), (738, 60, 36), (780, 72, 26)): d.ellipse([v * q for v in (cx - r * 1.4, cy - r * 0.6, cx + r * 1.4, cy + r * 0.6)], fill=(240, 246, 248))
    box(0, 420, w, 520, (104, 158, 74)); box(0, 470, w, 520, (128, 176, 92))
    for x in range(0, 860, 46):  # trees behind
        r = 26 + int(rng.random() * 14); y = 408 - int(rng.random() * 14); d.ellipse([v * q for v in (x - r, y - r, x + r, y + r)], fill=(74 + int(rng.random() * 24), 128 + int(rng.random() * 20), 66))
    def house(x, y, cols, floors, cw, fh, wall, stripe):
        W, H = cols * cw, floors * fh
        box(x, y - H, x + W, y, wall); box(x - 5, y - H - 9, x + W + 5, y - H, (120, 60, 46))
        for c in range(cols):
            if c % 4 == 1: box(x + c * cw, y - H, x + (c + 1) * cw, y - fh, stripe)
            for f in range(floors):
                a, b = x + c * cw + cw * 0.2, y - (f + 1) * fh + fh * 0.22
                box(a, b, a + cw * 0.6, b + fh * 0.52, (92, 140, 178)); box(a + cw * 0.28, b, a + cw * 0.32, b + fh * 0.52, (236, 240, 240))
                if c % 4 == 1: box(a - 3, b + fh * 0.4, a + cw * 0.6 + 3, b + fh * 0.62, (232, 226, 210))
        d.polygon([v * q for v in (x + W, y - H, x + W + 40, y - H + 16, x + W + 40, y, x + W, y)], fill=tuple(int(v * 0.72) for v in wall))
    house(470, 470, 9, 5, 34, 36, (226, 214, 190), (190, 96, 64))
    house(90, 486, 9, 9, 36, 40, (238, 232, 216), (204, 112, 70))
    for x in (60, 440, 480, 800, 846):  # young limes and a car or two in front
        d.ellipse([v * q for v in (x - 22, 440, x + 22, 492)], fill=(62, 122, 58)); box(x - 2, 484, x + 2, 508, (92, 70, 50))
    for x, c in ((250, (190, 40, 36)), (590, (240, 240, 240)), (690, (40, 70, 130))):
        d.rounded_rectangle([v * q for v in (x, 500, x + 66, 517)], 6 * q, fill=c); d.rounded_rectangle([v * q for v in (x + 14, 489, x + 52, 504)], 6 * q, fill=c); box(x + 18, 492, x + 48, 500, (60, 80, 96))
    box(0, 518, w, h, (24, 62, 112)); box(0, 512, w, 520, (232, 176, 44))
    box(880, 0, w, 512, (244, 244, 238)); box(880, 0, w, 74, (206, 60, 36))
    d.text((1080 * q, 38 * q), "ПАСПОРТ ОБЪЕКТА", font=font(28), fill=(255, 255, 255), anchor="mm")
    lines = (("Объект:", "9-этажный жилой дом"), ("Секций:", "4"), ("Квартир:", "168"), ("Застройщик:", "ООО «Стройпуть»"), ("Подрядчик:", "СУ № 17"), ("Начало работ:", "март 2008 г."))
    for i, (a, b) in enumerate(lines):
        d.text((902 * q, (104 + i * 52) * q), a, font=font(18, False), fill=(90, 90, 90)); d.text((902 * q, (124 + i * 52) * q), b, font=font(23), fill=(26, 30, 40))
    d.text((902 * q, 424 * q), "Окончание работ:", font=font(18, False), fill=(90, 90, 90)); d.text((902 * q, 446 * q), "IV кв. 2009 г.", font=font(34), fill=(206, 40, 28))
    d.text((640 * q, 578 * q), "ЖИЛОЙ КОМПЛЕКС «РАССВЕТ»", font=font(66), fill=(255, 255, 255), anchor="mm")
    d.text((640 * q, 655 * q), "ваш новый дом уже скоро", font=font(40, False), fill=(240, 200, 90), anchor="mm")
    im = im.resize((w, h), Image.LANCZOS)
    col = np.asarray(im).astype(float) / 255
    size = lambda a: np.array(Image.fromarray((a * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255
    col = col * (0.84 + 0.2 * size(noise(rng, 5, 1.6)))[..., None] * 0.86 + 0.12  # ten summers of sun
    streak = np.repeat(rng.random((1, w)), h, 0) * np.linspace(0.25, 1.0, h)[:, None]
    col = col * (1 - 0.16 * streak[..., None] ** 2)
    grey = smooth(0.70, 0.82, size(noise(rng, 6, 1.4)))[..., None] * 0.75  # where the film has come off
    col = col * (1 - grey) + rgb(166, 162, 152) * grey
    edge = np.minimum.reduce([np.arange(w)[None].repeat(h, 0), w - 1 - np.arange(w)[None].repeat(h, 0), np.arange(h)[:, None].repeat(w, 1), h - 1 - np.arange(h)[:, None].repeat(w, 1)])
    rust = (smooth(0.55, 0.75, size(noise(rng, 7, 1.5))) * np.clip(1 - edge / 60, 0, 1))[..., None]
    col = col * (1 - rust) + rgb(120, 66, 36) * rust
    Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(f"{out}/sign_site_a.webp", quality=90)


BASE_BOARDS = ("ДЕРЕВО", "БРЁВНА", "КИРПИЧ", "БЕТОН", "СТЕКЛО", "ЖЕЛЕЗО", "ДОМИК", "СТОЛБЫ", "ЗАБОР", "БУДКА")


def base_sheet(paint, plate, digits):
    """What is written in the yard of the brigade: boards of the range (two in a row, 512 x 150), the first nine numbers
    (112 x 80, the trophies have theirs from sign_plates now), house numbers (seven, 146 x 96), the board of the range. art/base_yard.py knows these places too."""
    from PIL import ImageDraw, ImageFont
    im = Image.new("RGB", (N, N), paint); d = ImageDraw.Draw(im); dark = (38, 36, 34)
    font = lambda size: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", size)
    for i, text in enumerate(BASE_BOARDS):
        x, y = i % 2 * 512, i // 2 * 150
        d.rectangle((x + 10, y + 10, x + 501, y + 139), outline=(166, 52, 34), width=7); d.text((x + 256, y + 74), text, font=font(84), fill=dark, anchor="mm")
    for i in range(9):
        x = i * 112; d.rectangle((x, 750, x + 111, 829), fill=plate); d.rounded_rectangle((x + 5, 755, x + 106, 824), 10, outline=digits, width=4); d.text((x + 56, 789), str(i + 1), font=font(58), fill=digits, anchor="mm")
    for i in range(7):
        x = i * 146; d.rectangle((x, 830, x + 145, 925), fill=(28, 62, 118)); d.rounded_rectangle((x + 6, 836, x + 139, 919), 10, outline=(236, 238, 236), width=4); d.text((x + 73, 877), str(i * 2 + 2), font=font(66), fill=(240, 242, 240), anchor="mm")
    d.rectangle((0, 926, N, N), fill=(60, 74, 58)); d.text((512, 974), "П О Л И Г О Н", font=font(74), fill=(232, 226, 206), anchor="mm")
    return np.asarray(im).astype(float) / 255


def tex_sign_base(rng, out):
    col = base_sheet((214, 206, 184), (206, 208, 204), (40, 42, 46))
    col = col * (0.80 + 0.24 * noise(rng, 6, 1.4))[..., None]
    rust = smooth(0.74, 0.86, noise(rng, 14, 1.4))[..., None] * 0.8
    col = col * (1 - rust) + rgb(120, 70, 40) * rust
    Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(f"{out}/sign_base_a.webp", quality=90)


PLATES = 25


def tex_sign_plates(rng, out):
    """The numbers of the trophies (nine in a row, 112 x 80), three rows on zinc and three on brass for whoever has won all
    premiums, and what is written on some of the trophies and round the tea table. art/base_trophies.py knows the places."""
    from PIL import ImageDraw, ImageFont
    im = Image.new("RGB", (N, N), (206, 208, 204)); d = ImageDraw.Draw(im); dark = (38, 36, 34)
    font = lambda size, kind="Sans-Bold": ImageFont.truetype(f"/usr/share/fonts/truetype/dejavu/DejaVu{kind}.ttf", size)
    for top, plate, digits in ((0, (206, 208, 204), (40, 42, 46)), (240, (232, 172, 66), (84, 46, 14))):
        d.rectangle((0, top, N, top + 239), fill=plate)
        for i in range(PLATES):
            x, y = i % 9 * 112, top + i // 9 * 80
            d.rounded_rectangle((x + 5, y + 5, x + 106, y + 74), 10, outline=digits, width=4); d.text((x + 56, y + 39), str(i + 1), font=font(54), fill=digits, anchor="mm")
    # a rug for the wall behind the tea table
    x0, y0, w, h = 0, 490, 520, 320
    for grow, c in ((0, (70, 24, 26)), (12, (196, 150, 84)), (20, (112, 28, 30)), (52, (30, 38, 60)), (60, (196, 150, 84)), (66, (132, 34, 32))): d.rectangle((x0 + grow, y0 + grow, x0 + w - 1 - grow, y0 + h - 1 - grow), fill=c)
    gem = lambda x, y, a, b, c: d.polygon(((x - a, y), (x, y - b), (x + a, y), (x, y + b)), fill=c)
    for k in range(19):
        for y in (y0 + 36, y0 + h - 37): gem(x0 + 36 + k * 24.9, y, 9, 11, (214, 172, 104) if k % 2 else (58, 78, 96))
    for k in range(1, 10):
        for x in (x0 + 36, x0 + w - 37): gem(x, y0 + 36 + k * 24.8, 11, 9, (58, 78, 96) if k % 2 else (214, 172, 104))
    for x, a in ((x0 + w / 2, 1.0), (x0 + w / 2 - 128, 0.62), (x0 + w / 2 + 128, 0.62)):
        for q, c in ((1.0, (196, 150, 84)), (0.88, (30, 38, 60)), (0.62, (206, 170, 112)), (0.5, (132, 34, 32)), (0.26, (222, 190, 132))): gem(x, y0 + h / 2, 92 * a * q, 84 * a * q, c)
    for x in (x0 + 84, x0 + w - 85):
        for y in (y0 + 84, y0 + h - 85): gem(x, y, 15, 15, (196, 150, 84)); gem(x, y, 7, 7, (30, 38, 60))
    # the time sheet: everybody there, eight hours a day
    x0, y0, w, h = 528, 490, 496, 380
    d.rectangle((x0, y0, x0 + w, y0 + h), fill=(232, 226, 206)); d.text((x0 + w / 2, y0 + 44), "Т А Б Е Л Ь", font=font(58), fill=(150, 34, 26), anchor="mm")
    for r in range(8): d.line((x0 + 14, y0 + 86 + r * 40, x0 + w - 14, y0 + 86 + r * 40), fill=(88, 84, 78), width=3)
    for c in range(8): d.line((x0 + (14 if c == 0 else 72 + (c - 1) * 58), y0 + 86, x0 + (14 if c == 0 else 72 + (c - 1) * 58), y0 + 366), fill=(88, 84, 78), width=3)
    d.line((x0 + w - 14, y0 + 86, x0 + w - 14, y0 + 366), fill=(88, 84, 78), width=3)
    for r in range(7):
        d.text((x0 + 43, y0 + 107 + r * 40), str(r + 1), font=font(28), fill=dark, anchor="mm")
        for c in range(7): d.text((x0 + 101 + c * 58 + rng.integers(-5, 6), y0 + 107 + r * 40 + rng.integers(-3, 4)), "8", font=font(32, "Serif"), fill=(36, 52, 128), anchor="mm")
    # over the table, over the keys, for what is still missing, and on the first brick
    d.rectangle((0, 818, 520, 908), fill=(64, 84, 66)); d.rectangle((6, 824, 513, 901), outline=(226, 214, 180), width=4); d.text((260, 862), "ЗДЕСЬ ПЬЮТ ЧАЙ", font=font(43), fill=(236, 226, 196), anchor="mm")
    d.rectangle((0, 916, 300, 976), fill=(232, 226, 206)); d.text((150, 946), "ДОМ 1. КЛЮЧИ", font=font(29), fill=dark, anchor="mm")
    d.rectangle((308, 912, 438, 1023), fill=(196, 160, 112)); d.rectangle((315, 919, 431, 1016), outline=(120, 88, 54), width=3); d.text((373, 966), "?", font=font(92), fill=(60, 40, 26), anchor="mm")
    d.rectangle((446, 912, 606, 991), fill=(172, 92, 60)); d.rounded_rectangle((462, 922, 568, 981), 8, outline=(98, 44, 28), width=5); d.text((515, 952), "К З", font=font(40), fill=(98, 44, 28), anchor="mm")
    for k in range(4): d.ellipse((574 + k * 3, 926 + k * 4, 602 - k * 3, 962 - k * 4), outline=(118, 56, 36), width=2)
    col = np.asarray(im).astype(float) / 255
    col = col * (0.82 + 0.24 * noise(rng, 6, 1.4))[..., None]
    rust = smooth(0.80, 0.92, noise(rng, 14, 1.4))[..., None] * 0.6; rust[240:480] = 0; rust[490:] *= 0.25
    col = col * (1 - rust) + rgb(120, 70, 40) * rust
    Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(f"{out}/sign_plates_a.webp", quality=90)


ALL = {k[4:]: v for k, v in globals().items() if k.startswith("tex_")}


def job(a):
    ALL[a[0]](np.random.default_rng(zlib.crc32(a[0].encode())), a[1])
    return a[0]


if __name__ == "__main__":
    out = sys.argv[1]
    with Pool(4) as pool:
        for n in pool.imap_unordered(job, [(n, out) for n in (sys.argv[2:] or ALL)]):
            print(n, end=" ", flush=True)
