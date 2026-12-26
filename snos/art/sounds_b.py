"""Sounds of the modified explosives: python sounds_b.py OUT_DIR [name ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from scipy.io import wavfile
from sounds import R, band, env, grains, low, modes, noise, put, ring_noise, rng_of, t, thud, yard


def splat(r):
    """A wet palm on a wall: the smack, the glue that gives, two small bubbles."""
    s = 0.42; x = t(s); o = env(s, 0.0008, 0.016) * band(noise(r, s), 250, 3200) * 1.5
    put(o, thud(r, 128, 0.25, 0.035), 0, 1.4)
    f = 340 + 520 * np.exp(-x / 0.03) + 260 * np.minimum(x / 0.16, 1); o += np.sin(2 * np.pi * np.cumsum(f) / R) * env(s, 0.012, 0.045) * 0.55
    for at, g in ((0.10, 720), (0.155, 980)): y = t(0.05); put(o, np.sin(2 * np.pi * (g * y + 2600 * y ** 2)) * np.sin(np.pi * y / 0.05) ** 2, at, 0.28)
    return o


def jet(r):
    """A shaped charge: a crack much sharper than a blast, then torn air and hot metal."""
    s = 1.7; x = t(s); n = noise(r, s); f = 70 + 210 * np.exp(-x / 0.02)
    o = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-x / 0.13) * 2.0 + env(s, 0.0003, 0.022) * n * 2.4 + band(n, 1600, 9000) * env(s, 0.002, 0.11) * 1.5
    g = 3100 * np.exp(-x / 0.5) + 500; o += np.sin(2 * np.pi * np.cumsum(g) / R) * env(s, 0.004, 0.13) * 0.4
    o += low(n, 520) * env(s, 0.004, 0.24) * 2.2; put(o, modes(r, 0.8, [1130, 2470, 3890, 6120], [0.16, 0.11, 0.07, 0.04], [0.6, 0.5, 0.35, 0.2]), 0.02, 0.5)
    return np.tanh(o * 1.2)


def rocket_small(r):
    s = 0.95; x = t(s); n = noise(r, s); k = r.uniform(0.9, 1.15)
    whiz = band(n, 700 * k, 7500) * np.minimum(x / 0.015, 1) * np.exp(-x / 0.17) * 1.5 + low(n, 380) * np.exp(-x / 0.12) * 1.6
    f = 900 * k * np.exp(-x / 0.4) + 160; tone = np.sin(2 * np.pi * np.cumsum(f) / R) * np.minimum(x / 0.02, 1) * np.exp(-x / 0.16) * 0.35
    o = whiz * (1 + 0.3 * np.sin(2 * np.pi * 43 * x)) + tone + env(s, 0.0004, 0.01) * n; put(o, thud(r, 112, 0.3, 0.05), 0, 1.3); return np.tanh(o * 1.1)


def iron_fall(r):
    """Five tons on their way down: the air under them howls louder and louder."""
    s = 2.7; x = t(s); up = x / s; hum = 52 + 64 * up ** 1.4
    o = sum(a * np.sin(2 * np.pi * np.cumsum(hum * k + 3 * np.sin(2 * np.pi * 5.3 * x)) / R) for k, a in ((1, 1.0), (2.01, 0.6), (3.02, 0.35), (4.98, 0.16)))
    howl = 230 + 250 * up ** 1.2 + 9 * np.sin(2 * np.pi * 7 * x); o += (np.sin(2 * np.pi * np.cumsum(howl) / R) + 0.4 * np.sin(2 * np.pi * np.cumsum(howl * 1.51) / R)) * 0.75 * up
    air = low(noise(r, s), 900) * 2.4 * up ** 1.5 + band(noise(r, s), 500, 2600) * 0.5 * up ** 2
    return (o * 0.6 + air) * (0.05 + 0.95 * up ** 2.2) * np.minimum(x / 0.2, 1) * np.minimum((s - x) / 0.02, 1)


def iron_land(r):
    s = 3.0; x = t(s); f = 27 + 74 * np.exp(-x / 0.06); n = noise(r, s)
    o = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-x / 0.45) * 2.6 + env(s, 0.001, 0.035) * band(n, 80, 2600) * 1.7
    o += low(n, 210, 3) * env(s, 0.02, 0.55) * 3.0; put(o, modes(r, 1.2, [118, 187, 291, 402, 655], [0.42, 0.33, 0.22, 0.14, 0.07], [0.9, 0.8, 0.5, 0.35, 0.2], 0.02), 0.002, 0.9)
    put(o, grains(r, 1.8, 46, lambda: env(0.10, 0.001, 0.02) * band(noise(r, 0.10), 250, 2600), 0.45), 0.10, 0.55); return np.tanh(o * 1.1)


def plane(r):
    """An old bomber overhead: comes, passes, leaves lower."""
    s = 4.6; x = t(s); past = np.tanh((x - 2.2) / 0.55); f = 84 * (1 - 0.13 * past)
    phase = 2 * np.pi * np.cumsum(f) / R; twin = 2 * np.pi * np.cumsum(f * 1.018) / R
    o = sum(a * (np.sin(k * phase) + np.sin(k * twin + 0.7)) for k, a in ((1, 1.0), (2, 0.75), (3, 0.5), (4, 0.3), (6, 0.18), (9, 0.08)))
    o = np.tanh(o * 0.6) + low(noise(r, s), 420) * 0.9
    return low(o, 1500) * np.exp(-((x - 2.2) / 1.05) ** 2) * np.minimum(x / 0.3, 1) * np.minimum((s - x) / 0.5, 1)


def barrel_roll(r):
    """Half a second of a full drum on its hoops; they are laid one over the other."""
    s = 0.62; x = t(s); f = r.uniform(66, 80); rough = ring_noise(r, s, 55, 330); turn = 0.7 + 0.3 * np.sin(2 * np.pi * r.uniform(5, 7) * x + r.uniform(0, 6))
    o = rough * 0.7 * turn + modes(r, s, [f, f * 2.1, f * 3.4], [0.3, 0.2, 0.12], [0.7, 0.45, 0.25], 0.02) + ring_noise(r, s, 500, 2200) * 0.10
    put(o, grains(r, 0.5, 12, lambda: modes(r, 0.08, [r.uniform(380, 900)], [0.012]) + env(0.08, 0.0006, 0.005) * band(noise(r, 0.08), 600, 4200) * 0.6, 0.2), 0.0, 0.5)
    return o * np.sin(np.pi * x / s) ** 0.6


def gravel(r):
    """Stones that leave a blast: a whirr past the ear, then they patter on everything around."""
    s = 1.7; x = t(s); o = band(noise(r, s), 900, 6500) * np.minimum(x / 0.02, 1) * np.exp(-x / 0.10) * 0.5
    for i in range(9):
        y = t(0.28); f = r.uniform(900, 2300) * (1.25 - 0.9 * y / 0.28); put(o, np.sin(2 * np.pi * np.cumsum(f) / R) * np.sin(np.pi * y / 0.28) ** 2 * (0.6 + 0.4 * np.sin(2 * np.pi * r.uniform(30, 60) * y)), r.uniform(0, 0.25), 0.16)
    tap = lambda: env(0.07, 0.0004, r.uniform(0.003, 0.012)) * band(noise(r, 0.07), r.uniform(500, 1500), r.uniform(3500, 8500)) + modes(r, 0.07, [r.uniform(500, 2600)], [0.012]) * 0.5
    put(o, grains(r, 1.5, 120, tap, 0.33), 0.10, 1.0); return o


COUNT = dict(splat=2, jet=1, rocket_small=2, iron_fall=1, iron_land=1, plane=1, barrel_roll=3, gravel=2)
DRY = {"splat", "iron_fall", "plane", "barrel_roll"}
if __name__ == "__main__":
    for name, n in COUNT.items():
        if sys.argv[2:] and name not in sys.argv[2:]: continue
        for i in range(n):
            r = rng_of(f"{name}{i}"); x = globals()[name](r)
            if name not in DRY: x = yard(r, x, 0.3 if name in ("jet", "iron_land") else 0.16, 1.2 if name in ("jet", "iron_land") else 0.45)
            x = x[: np.nonzero(np.abs(x) > np.abs(x).max() * 0.002)[0][-1] + 1]; k = min(300, len(x)); x[-k:] *= np.linspace(1, 0, k)
            wavfile.write(f"{sys.argv[1]}/{name}_{i}.wav", R, (x / np.abs(x).max() * 0.92 * 32767).astype(np.int16))
