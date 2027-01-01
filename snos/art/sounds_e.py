"""Sounds of the excavator: diesel, hydraulics, tracks, the starter and blows of the bucket. python sounds_e.py OUT_DIR [name ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from scipy.io import wavfile
from sounds import R, band, env, low, metal_hit, modes, noise, put, ring_noise, ring_pulses, rng_of, t, thud, yard


def _bang(r, k=1.0):
    """One stroke of a big diesel: a dull push and the knock of the fuel."""
    return thud(r, 62, 0.09, 0.024) * 0.55 * k + modes(r, 0.09, [148, 322, 615, 1130, 1960], [0.016, 0.015, 0.011, 0.007, 0.004], [0.7, 1.0, 1.0, 0.7, 0.3], 0.01) * k + env(0.09, 0.0006, 0.006) * band(noise(r, 0.09), 500, 3200) * 0.8


def diesel_run(r):
    """Loop: six strokes of every round differ a little, that is what makes it big."""
    s = 2.0; x = ring_pulses(r, s, 27, _bang(r), 0.10, 0.006); y = ring_pulses(r, s, 9, _bang(r, 1.2), 0.15, 0.004)
    a = np.arange(round(R * s)) / R; turbo = np.sin(2 * np.pi * 1310 * a + 0.8 * np.sin(2 * np.pi * 9 * a)) * 0.035
    return np.tanh((x / x.std() * 0.62 + y / y.std() * 0.34 + ring_noise(r, s, 60, 240) * 0.20 + ring_noise(r, s, 500, 2400) * 0.14 + turbo) * 0.8)


def hydraulic_run(r):
    """Loop: oil under pressure, a pump with nine pistons that sings and hisses."""
    s = 2.0; a = np.arange(round(R * s)) / R; wob = 0.5 * np.sin(2 * np.pi * 3 * a)
    sing = sum(g * np.sin(2 * np.pi * f * a + wob) for f, g in ((248, 0.7), (496, 0.55), (744, 0.25), (1240, 0.16), (1984, 0.07)))
    return np.tanh(sing * 0.5 + ring_noise(r, s, 1500, 6000) * 0.13 + ring_noise(r, s, 300, 900) * 0.10)


def tracks_run(r):
    """Loop: shoes clank on the rollers and grind the ground."""
    s = 2.0; clank = modes(r, 0.12, [410, 930, 1720, 2980], [0.030, 0.018, 0.011, 0.006], [1, 0.75, 0.5, 0.25], 0.02) + thud(r, 84, 0.12, 0.03) * 1.2
    a = ring_pulses(r, s, 8, clank, 0.45, 0.016); b = ring_pulses(r, s, 17, clank[: round(0.05 * R)] * np.linspace(1, 0, round(0.05 * R)), 0.7, 0.02)
    return np.tanh((a / a.std() * 0.55 + b / b.std() * 0.22 + ring_noise(r, s, 250, 2400) * 0.30) * 0.8)


def diesel_start(r):
    """The starter drags, the first strokes come one by one, then it runs."""
    s = 2.3; x = t(s); o = np.zeros_like(x); drag = np.clip(x / 0.04, 0, 1) * np.clip((0.75 - x) / 0.06, 0, 1)
    f = 168 * (0.82 + 0.18 * np.sin(2 * np.pi * 5.2 * x)); p = 2 * np.pi * np.cumsum(f) / R
    o += (np.sin(p) + 0.6 * np.sin(2 * p) + 0.35 * np.sin(5.1 * p)) * drag * 0.45 + band(noise(r, s), 600, 2600) * drag * 0.10
    at, gap, n = 0.55, 0.15, 0
    while at < s - 0.12:
        put(o, _bang(r), at, 1.7 if n < 5 else 1.2 * np.clip((s - at) / 1.0, 0, 1)); gap = max(gap * 0.82, 1 / 27); at += gap * r.uniform(0.94, 1.06); n += 1
    put(o, band(noise(r, 0.9), 90, 900) * np.exp(-t(0.9) / 0.3), 0.7, 0.35)
    return np.tanh(o * 0.9)


def digger_hit(r):
    """Half a ton of steel teeth goes into a wall."""
    s = 1.5; o = env(s, 0.0006, 0.030) * band(noise(r, s), 350, 5200) * 1.7; put(o, thud(r, r.uniform(48, 58), 0.9, 0.14), 0, 1.5)
    put(o, modes(r, 0.9, [214, 376, 640, 1130, 2240], [0.16, 0.14, 0.10, 0.06, 0.03], [0.9, 1.0, 0.9, 0.5, 0.3]), 0.002, 1.7); put(o, metal_hit(r), 0.012, 0.45)
    put(o, band(noise(r, 1.0), 300, 2600) * np.exp(-t(1.0) / 0.22), 0.04, 0.6); return np.tanh(o * 1.0)


LOOPS = ("diesel_run", "hydraulic_run", "tracks_run")
COUNT = dict(diesel_run=1, hydraulic_run=1, tracks_run=1, diesel_start=1, digger_hit=3)
if __name__ == "__main__":
    for name, n in COUNT.items():
        if sys.argv[2:] and name not in sys.argv[2:]: continue
        for i in range(n):
            r = rng_of(f"{name}{i}"); x = globals()[name](r)
            if name not in LOOPS:
                x = yard(r, x, 0.10 if name == "diesel_start" else 0.22, 0.7)
                x = x[: np.nonzero(np.abs(x) > np.abs(x).max() * 0.002)[0][-1] + 1]; k = min(900, len(x)); x[-k:] *= np.linspace(1, 0, k)
            wavfile.write(f"{sys.argv[1]}/{name}_{i}.wav", R, (x / np.abs(x).max() * (0.72 if name in LOOPS else 0.9) * 32767).astype(np.int16))
