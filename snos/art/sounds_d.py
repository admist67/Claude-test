"""Sounds of the finds: got, lifted by the crane, gone to pieces. python sounds_d.py OUT_DIR [name ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from scipy.io import wavfile
from sounds import R, band, creak, env, grains, low, metal_hit, modes, noise, put, rng_of, t, thud, wood_crack, yard


def found(r):
    """A little music box under a cloth: four notes up, the last one stays."""
    s = 2.3; o = np.zeros(round(s * R)); x = t(1.9)
    for at, f, k, d in ((0.0, 392.0, 0.7, 0.35), (0.12, 493.9, 0.75, 0.35), (0.24, 587.3, 0.8, 0.40), (0.40, 784.0, 1.0, 0.75)):
        soft = np.minimum(x / 0.006, 1); note = sum(a * np.sin(2 * np.pi * f * m * x) * np.exp(-x / (d / q)) for m, a, q in ((1, 1.0, 1), (2, 0.30, 1.6), (3.01, 0.12, 2.6), (5.4, 0.05, 6)))
        put(o, note * soft, at, k); put(o, env(0.04, 0.001, 0.005) * band(noise(r, 0.04), 1200, 4000), at, 0.10)
    for f, k in ((196.0, 0.5), (293.7, 0.32), (392.0, 0.25)): put(o, np.sin(2 * np.pi * f * x) * np.minimum(x / 0.09, 1) * np.exp(-x / 0.55), 0.38, k)
    return np.tanh(low(o, 5200) * 0.7)


def crane_run(r):
    """An electric hoist: it lets the hook down, stops with a clunk, then pulls."""
    s = 5.0; x = t(s); down = np.clip(x / 0.12, 0, 1) * np.clip((1.05 - x) / 0.12, 0, 1); up = np.clip((x - 1.5) / 0.35, 0, 1) * np.clip((s - x) / 1.9, 0, 1)
    f = 118 * down + (62 + 40 * np.clip((x - 1.5) / 2.5, 0, 1)) * (x > 1.3) + 1; p = 2 * np.pi * np.cumsum(f) / R; o = np.zeros_like(x)
    for k, a in ((1, 0.8), (2, 0.9), (3.02, 0.45), (4, 0.4), (7.1, 0.22), (12.3, 0.12)): o += a * np.sin(k * p + 0.3 * np.sin(p * 0.5))
    o = low(o, 2600) * (down * 0.55 + up * (0.9 + 0.12 * np.sin(2 * np.pi * 7 * x))) + band(noise(r, s), 500, 3000) * (down * 0.10 + up * 0.14)
    for at, k in ((1.04, 0.9), (1.46, 1.0)): put(o, metal_hit(r)[: round(0.4 * R)] * np.linspace(1, 0, round(0.4 * R)), at, k * 0.8); put(o, thud(r, 66, 0.4, 0.08), at, k * 1.2)
    c = creak(r, 230, 1.3, 6); put(o, c / np.abs(c).max(), 1.55, 0.35); return np.tanh(o * 0.9)


def smash_clay(r):
    """A hollow pot bursts and its crocks tinkle away."""
    s = 1.3; o = env(s, 0.0004, 0.012) * band(noise(r, s), 900, 8000) * 1.6; put(o, modes(r, 0.4, [310, 720, 1190, 1890], [0.05, 0.04, 0.03, 0.02], [1, 0.8, 0.6, 0.4], 0.06), 0, 1.5)
    crock = lambda: modes(r, 0.16, [r.uniform(1500, 3400), r.uniform(3800, 6400)], [r.uniform(0.012, 0.035), 0.01]) + env(0.16, 0.0004, 0.003) * noise(r, 0.16) * 0.4
    return np.tanh((o + grains(r, s, 26, crock, 0.22) * 0.9) * 1.1)


def smash_metal(r):
    """Sheet and castings fall over each other."""
    s = 1.9; o = np.zeros(round(s * R)); put(o, thud(r, 74, 0.5, 0.09), 0, 1.4)
    for at, k in ((0.0, 1.0), (0.07, 0.7), (0.19, 0.6), (0.34, 0.4), (0.52, 0.28)): put(o, metal_hit(r), at + r.uniform(0, 0.02), k)
    nut = lambda: modes(r, 0.2, [r.uniform(1700, 3600), r.uniform(4200, 7400)], [r.uniform(0.03, 0.07), 0.02])
    return np.tanh((o + grains(r, s, 18, nut, 0.4) * 0.45) * 0.9)


def smash_strings(r):
    """Thin wood cracks and all the strings of the guitar go at once."""
    s = 2.1; o = np.zeros(round(s * R)); w = wood_crack(r); put(o, w / np.abs(w).max(), 0, 1.0); put(o, thud(r, 118, 0.4, 0.09), 0, 0.9); x = t(1.9)
    for f in (82.4, 110, 146.8, 196, 246.9, 329.6):
        f *= r.uniform(0.94, 1.05); drop = 1 - 0.05 * np.minimum(x / 0.5, 1); p = 2 * np.pi * np.cumsum(f * drop) / R
        put(o, sum(np.sin(k * p + r.uniform(0, 6)) / k * np.exp(-x * k / 0.75) for k in range(1, 8)) * np.minimum(x / 0.002, 1), r.uniform(0.01, 0.07), 0.24)
    return np.tanh(o)


COUNT = dict(found=1, crane_run=1, smash_clay=2, smash_metal=2, smash_strings=1)
if __name__ == "__main__":
    for name, n in COUNT.items():
        if sys.argv[2:] and name not in sys.argv[2:]: continue
        for i in range(n):
            r = rng_of(f"{name}{i}"); x = globals()[name](r); x = yard(r, x, 0.12 if name == "found" else 0.2, 0.7)
            x = x[: np.nonzero(np.abs(x) > np.abs(x).max() * 0.002)[0][-1] + 1]; k = min(900, len(x)); x[-k:] *= np.linspace(1, 0, k)
            wavfile.write(f"{sys.argv[1]}/{name}_{i}.wav", R, (x / np.abs(x).max() * (0.72 if name in ("found", "crane_run") else 0.92) * 32767).astype(np.int16))
