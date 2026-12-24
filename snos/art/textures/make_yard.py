"""Ground of the brickworks, from numpy only like make_textures.py:
asphalt_a colour with height in alpha, asphalt_n; gravel_a colour with height in alpha, gravel_n;
yard_marks: what repeats only every 17 m, four maps in one picture (see tex_yard_marks).
Run: python make_yard.py OUT_DIR [name ...]"""
import sys, zlib
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
import make_textures as base
from make_textures import N, X, Y, blur, cells, mix, noise, rgb, smooth

MARKS, METRES = 512, 17.0


def picture(a):
    return Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))


def save(name, out, col, h, metres, bump=1.0):
    """h is in millimetres; its spread goes to alpha, so that sand and water stay in the hollows."""
    px = metres * 1000 / N
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * px) * bump
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * px) * bump
    n = np.stack([-gx, gy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    lo, hi = np.percentile(h, [1, 99])
    picture(np.dstack([col, (h - lo) / (hi - lo)])).save(f"{out}/{name}_a.webp", quality=80, method=4, exact=True)
    picture(n * 0.5 + 0.5).save(f"{out}/{name}_n.webp", quality=80, method=4, exact=True)


def even(x, reach=60):
    """Takes out what is wide, or the repeating would show from afar."""
    return x - blur(x, reach) + x.mean()


def tex_asphalt(rng, out):
    """Worn asphalt: the tar has gone from the top, the stones look out. 2.5 m."""
    fine, mid = noise(rng, 120, 0.6), even(noise(rng, 24, 1.1))
    h, col = np.zeros((N, N)), mix(rgb(70, 69, 68), rgb(96, 94, 91), fine)
    for count, size in ((26000, 0.0026), (9000, 0.0042)):  # tiles of 2.5 m: stones of 6 and 10 mm
        d, _, i = cells(rng, count)
        big = rng.uniform(0.55, 1.15, count)[i] * size
        up = np.sqrt(np.clip(1 - (d / big) ** 2, 0, 1)) * (rng.random(count) < 0.62)[i]
        tone = rng.random(count)[i]
        stone = mix(rgb(98, 95, 92), rgb(164, 158, 150), tone)
        stone = mix(stone, rgb(140, 108, 92), (rng.random(count) < 0.07)[i] * 0.7)
        col = mix(col, stone * (0.8 + 0.25 * fine[..., None]), smooth(0.15, 0.6, up))
        h = np.maximum(h, up * size * 900)
    lost = smooth(0.70, 0.80, mid)  # where stones have broken out
    col = mix(col, col * 0.62, lost)
    h = h - lost * 2.4 + fine * 0.8 + mid * 2.0
    save("asphalt", out, col, h, 2.5)


def tex_gravel(rng, out):
    """Railway ballast: broken stones of 3-6 cm lying on each other. 2.08 m."""
    fine, h = noise(rng, 90, 0.8), np.full((N, N), -40.0)
    col = mix(rgb(52, 46, 40), rgb(78, 70, 60), fine)
    for layer, count in enumerate((7000, 4200, 2600)):
        d1, d2, i = cells(rng, count)
        edge = (d2 - d1) * 2080 * 0.5  # millimetres to the neighbour
        face = np.zeros((N, N))
        pts = rng.random((count, 2))
        for _ in range(3):  # broken faces lean this way and that
            a = rng.uniform(0, 2 * np.pi, count)[i]
            face = np.minimum(face, (np.cos(a) * np.sin(X * 2 * np.pi * 9 + pts[i, 0] * 6) + np.sin(a) * np.sin(Y * 2 * np.pi * 9 + pts[i, 1] * 6)) * 5)
        here = (rng.random(count) < 0.72)[i]
        up = np.where(here & (edge > 1.0), np.minimum(edge * 2.4, 13) + face + layer * 7 + rng.uniform(-3, 5, count)[i], -40)
        tone, hue = rng.random(count)[i], rng.random(count)[i]
        stone = mix(rgb(92, 88, 84), rgb(158, 152, 144), tone)
        stone = mix(stone, rgb(134, 112, 96), (hue < 0.25) * 0.7)
        stone = stone * (0.82 + 0.3 * fine[..., None])
        top = up > h
        col = np.where(top[..., None], stone, col)
        h = np.where(top, up, h)
    shade = np.clip(1 - np.maximum(blur(h, 9) - h, 0) * 0.05, 0.25, 1)
    save("gravel", out, col * shade[..., None], blur(h, 0.8), 2.08, 0.75)


def tex_yard_marks(rng, out):
    """Red: blots of every size. Green: how deep it is, water stands from some level on.
    Blue: 1 on a crack, 0 ten centimetres from it. Alpha: over 0.5 inside a patch of new asphalt."""
    blots = noise(rng, 5, 1.25)
    deep = noise(rng, 5, 2.4) * 0.9 + noise(rng, 40, 1.4) * 0.1
    warp = (noise(rng, 9, 1.7) - 0.5) * 0.05, (noise(rng, 9, 1.7) - 0.5) * 0.05
    rough = (noise(rng, 40, 1.6) - 0.5) * 0.006
    near = np.full((N, N), 9.0)
    for count, keep, lo in ((9, 0.80, 0.0), (900, 0.92, 0.66)):  # long cracks, and crazed places
        pts = rng.random((count, 2))
        at = np.stack([(Y + warp[0] + rough) % 1, (X + warp[1] + rough) % 1], -1).reshape(-1, 2)
        d, i = cKDTree(pts, boxsize=1).query(at, k=2)
        a, b = pts[i[:, 0]], pts[i[:, 1]]
        apart = np.linalg.norm((a - b + 0.5) % 1 - 0.5, axis=1)
        to_edge = ((d[:, 1] ** 2 - d[:, 0] ** 2) / (2 * apart)).reshape(N, N) * METRES
        pair = (np.minimum(i[:, 0], i[:, 1]) * 7919 + np.maximum(i[:, 0], i[:, 1])) % 997 / 997.0
        to_edge = np.where(pair.reshape(N, N) < keep, to_edge, 9.0)
        if lo:
            to_edge = to_edge + (1 - smooth(lo, lo + 0.06, noise(rng, 5, 1.8))) * 0.3
        near = np.minimum(near, to_edge)
    near += smooth(0.62, 0.85, noise(rng, 14, 1.4)) * 0.07  # here and there a crack has closed
    patch = np.full((N, N), -9.0)
    for cx, cy, w, l in ((0.18, 0.30, 0.45, 3.9), (0.62, 0.72, 1.15, 0.8), (0.80, 0.22, 0.9, 1.5), (0.42, 0.93, 2.6, 0.42)):
        dx = np.abs((X - cx + 0.5) % 1 - 0.5) * METRES - w
        dy = np.abs((Y - cy + 0.5) % 1 - 0.5) * METRES - l
        patch = np.maximum(patch, -np.maximum(dx, dy) + rough * 3)
    maps = np.dstack([blots, deep, 1 - near / 0.10, 0.5 + patch / 0.24])
    maps = np.clip(maps, 0, 1).reshape(MARKS, N // MARKS, MARKS, N // MARKS, 4).mean((1, 3))
    picture(maps).save(f"{out}/yard_marks.webp", lossless=True, exact=True)


ALL = {k[4:]: v for k, v in globals().items() if k.startswith("tex_")}

if __name__ == "__main__":
    for name in sys.argv[2:] or ALL:
        ALL[name](np.random.default_rng(zlib.crc32(name.encode())), sys.argv[1])
        print(name, end=" ", flush=True)
