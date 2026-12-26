"""Sounds of what modifications make the cannon, the disc launcher and the winch do: python sounds_c.py OUT_DIR [name ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from scipy.io import wavfile
from sounds import R, band, creak, env, grains, low, metal_hit, modes, noise, put, rng_of, t, thud, yard


def grape_shot(r):
    """A crack like a whip instead of a boom, then the sheaf of balls hums away."""
    s = 1.7; x = t(s); n = noise(r, s); f = 62 + 210 * np.exp(-x / 0.022)
    o = env(s, 0.0003, 0.016) * n * 2.6 + band(n, 900, 9000) * env(s, 0.0006, 0.06) * 1.5 + np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-x / 0.13) * 1.7
    o += low(noise(r, s), 1100) * env(s, 0.002, 0.11) * 2.0
    for _ in range(12):
        at = r.uniform(0.02, 0.09); p = r.uniform(900, 2600); d = r.uniform(0.08, 0.2); y = t(0.5)
        put(o, np.sin(2 * np.pi * np.cumsum(p * (0.55 + 0.45 * np.exp(-y / 0.18))) / R) * np.exp(-y / d) * np.minimum(y / 0.01, 1), at, 0.10)
    return np.tanh(o * 1.3)


def links(r, sec, count, spread): return grains(r, sec, count, lambda: modes(r, 0.16, [r.uniform(2100, 3900), r.uniform(4200, 7800)], [r.uniform(0.015, 0.05), 0.012]) + env(0.16, 0.0003, 0.002) * noise(r, 0.16) * 0.5, spread)


def chain_shot(r):
    """A duller shot, the chain rattles out and the two balls whoop round each other."""
    s = 1.8; x = t(s); n = noise(r, s); f = 46 + 105 * np.exp(-x / 0.035)
    o = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-x / 0.19) * 2.2 + env(s, 0.0006, 0.028) * n * 1.4 + low(noise(r, s), 850) * env(s, 0.002, 0.13) * 2.1
    whoop = (0.5 + 0.5 * np.sin(2 * np.pi * 6.7 * x)) ** 3 * np.minimum(x / 0.1, 1) * np.exp(-x / 0.4)
    return np.tanh((o + band(n, 260, 1500) * whoop * 1.3) * 1.15) + np.tanh(links(r, s, 34, 0.16)) * 0.42


def chain_drop(r):
    """It falls in a heap, a ball knocks after it."""
    s = 1.0; o = np.tanh(links(r, s, 30, 0.17) * 1.3) * 0.8; knock = metal_hit(r)[: round(0.5 * R)] * np.linspace(1, 0, round(0.5 * R))
    put(o, knock, 0.0, 0.5); put(o, knock, r.uniform(0.09, 0.16), 0.35); put(o, thud(r, 84, 0.4, 0.06), 0, 0.9); return o


def rope_tight(r):
    """A steel rope snaps straight: a low string, its strands creak."""
    s = 1.3; x = t(s); f = 74 * (1 + 0.5 * np.exp(-x / 0.05)); p = 2 * np.pi * np.cumsum(f) / R
    twang = sum(a * np.sin(k * p + r.uniform(0, 6)) * np.exp(-x / d) for k, a, d in ((1, 1.0, 0.34), (2.01, 0.7, 0.26), (3.03, 0.5, 0.18), (5.08, 0.35, 0.11), (8.2, 0.25, 0.07)))
    c = creak(r, 210, s, 7); o = twang * 0.9 + c / np.abs(c).max() * 0.35 * np.exp(-x / 0.3)
    put(o, env(0.2, 0.0004, 0.01) * band(noise(r, 0.2), 900, 7000), 0, 0.9); return o


COUNT = dict(grape_shot=2, chain_shot=2, chain_drop=2, rope_tight=2)
if __name__ == "__main__":
    for name, n in COUNT.items():
        if sys.argv[2:] and name not in sys.argv[2:]: continue
        for i in range(n):
            r = rng_of(f"{name}{i}"); x = globals()[name](r); loud = name.endswith("shot"); x = yard(r, x, 0.32 if loud else 0.16, 1.2 if loud else 0.45)
            x = x[: np.nonzero(np.abs(x) > np.abs(x).max() * 0.002)[0][-1] + 1]; k = min(300, len(x)); x[-k:] *= np.linspace(1, 0, k)
            wavfile.write(f"{sys.argv[1]}/{name}_{i}.wav", R, (x / np.abs(x).max() * 0.92 * 32767).astype(np.int16))
