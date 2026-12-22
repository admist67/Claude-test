"""Vectorised value noise used by rocks and terrain."""
import numpy as np


def _hash(ix, iy, iz, seed):
    h = (ix * 374761393 + iy * 668265263 + iz * 2147483647 + seed * 1274126177) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFF) / 0xFFFFFF


def value(x, y, z=0.0, seed=0):
    x, y, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float), np.asarray(z, float))
    fx, fy, fz = np.floor(x), np.floor(y), np.floor(z)
    ix, iy, iz = fx.astype(np.int64), fy.astype(np.int64), fz.astype(np.int64)
    u, v, w = x - fx, y - fy, z - fz
    u, v, w = (t * t * t * (t * (t * 6 - 15) + 10) for t in (u, v, w))
    c = {}
    flat = not np.any(z)
    for k in (0,) if flat else (0, 1):
        a = _hash(ix, iy, iz + k, seed) * (1 - u) + _hash(ix + 1, iy, iz + k, seed) * u
        b = _hash(ix, iy + 1, iz + k, seed) * (1 - u) + _hash(ix + 1, iy + 1, iz + k, seed) * u
        c[k] = a * (1 - v) + b * v
    return (c[0] if flat else c[0] * (1 - w) + c[1] * w) * 2 - 1


def fbm(x, y, z=0.0, octaves=4, seed=0, gain=0.5):
    s, a, t = 0.0, 1.0, 0.0
    for i in range(octaves):
        s = s + a * value(np.asarray(x) * 2**i + 17.3 * i, np.asarray(y) * 2**i - 9.1 * i, np.asarray(z) * 2**i if np.any(z) else 0.0, seed + i)
        t += a
        a *= gain
    return s / t


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
