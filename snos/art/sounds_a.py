"""Sounds of the modified hammer, saw and breaker: python sounds_a.py OUT_DIR [name ...]"""
import sys
import numpy as np
from scipy.io import wavfile
from sounds import R, band, brick_fall, env, grains, low, metal_hit, modes, noise, put, ring_noise, ring_pulses, rng_of, t, thud, wood_crack, wood_hit, yard


def strain_grip(r):
    """Leather gloves tighten round the wood, the handle gives a little, breath is held."""
    s = 0.85; x = t(s); rate = 34 + 30 * (x / s) + low(noise(r, s), 5) * 700
    phase = np.cumsum(np.maximum(rate, 8)) / R; ticks = np.diff(np.floor(phase), prepend=0) > 0
    pulse = np.zeros_like(x); pulse[ticks] = r.uniform(0.3, 1, ticks.sum())
    leather = modes(r, 0.05, [420, 870, 1650], [0.010, 0.007, 0.004], [1, 0.7, 0.4], 0.04)
    o = np.convolve(pulse, leather)[: len(x)] * np.sin(np.pi * x / s) ** 0.6
    return o + band(noise(r, s), 500, 2600) * np.sin(np.pi * x / s) ** 2 * 0.10


def heavy_hit(r):
    """Ten kilograms arrive: a deep boom that rolls on, the crack on top of it, rubble after it."""
    s = 1.9; f = r.uniform(44, 50); x = t(s)
    o = np.sin(2 * np.pi * (f * x + f * 0.9 * 0.05 * (1 - np.exp(-x / 0.05)))) * np.exp(-x / 0.26) * 2.4
    o += env(s, 0.001, 0.05) * band(noise(r, s), 160, 2600) * 1.4 + env(s, 0.004, 0.34) * low(noise(r, s), 210) * 1.6
    put(o, brick_fall(r), 0.07, 0.55); put(o, metal_hit(r)[: round(0.5 * R)] * np.linspace(1, 0, round(0.5 * R)) ** 2, 0, 0.18)
    return np.tanh(o * 0.9)


def chop(r):
    """An axe in a living trunk: short, dull, wet."""
    s = 0.5; f = r.uniform(112, 138)
    o = modes(r, s, [f, f * 2.2, f * 3.9], [0.06, 0.03, 0.016], [1.3, 0.7, 0.35], 0.03) + env(s, 0.0006, 0.010) * band(noise(r, s), 700, 5200) * 1.3
    return o + grains(r, s, 8, lambda: env(0.04, 0.0004, 0.004) * band(noise(r, 0.04), 1500, 7000), 0.06) * 0.35


def split(r):
    """The wedge goes in, then the whole length of the wood tears open."""
    s = 1.0; x = t(s); o = np.zeros(round(s * R)); put(o, wood_hit(r), 0, 1.1)
    run = r.uniform(0.16, 0.26); tear = np.minimum(x / 0.01, 1) * (x < run) * (1 - 0.5 * x / run)
    rate = 240 + 420 * np.minimum(x / run, 1); saw = (np.sin(2 * np.pi * np.cumsum(rate) / R) > 0.4)
    o += band(noise(r, s), 900, 7000) * tear * (0.35 + 0.65 * saw) * 0.9; put(o, wood_crack(r)[: round(0.7 * R)], run * 0.6, 0.95)
    f = r.uniform(300, 380); put(o, modes(r, 0.4, [f, f * 1.9], [0.05, 0.03]), run + 0.02, 0.6); return o


def burst(r):
    """Steel feathers win over stone: one hard crack, a deep push of air, then it all comes down."""
    s = 1.8; o = env(s, 0.0003, 0.008) * band(noise(r, s), 1200, 11000) * 2.0 + env(s, 0.001, 0.05) * band(noise(r, s), 250, 3200) * 1.5
    put(o, thud(r, 52, 0.9, 0.17), 0.0, 2.3); put(o, wood_crack(r), 0.015, 0.6); put(o, brick_fall(r), 0.10, 0.9)
    return np.tanh(o * 0.9)


def valve(r):
    """The pump lets its pressure go."""
    s = 0.7; x = t(s); n = noise(r, s)
    o = (band(n, 2200, 9500) + band(n, 500, 1500) * 0.4) * np.minimum(x / 0.01, 1) * np.exp(-x / 0.16); put(o, modes(r, 0.1, [900, 2300], [0.01, 0.006]), 0, 1.0); return o


def saw_stone(r):
    """Diamonds in brick: no teeth to be heard, a hard hiss with a ringing edge and water in it."""
    s = 2.0; x = np.arange(round(R * s)) / R
    ring = sum(a * np.sin(2 * np.pi * f * x + 1.5 * np.sin(2 * np.pi * w * x)) for f, a, w in ((1870, 0.20, 6), (2745, 0.16, 9), (3920, 0.10, 13.5)))
    grit = ring_pulses(r, s, 210, env(0.012, 0.0003, 0.0018) * band(noise(r, 0.012), 1800, 9000), 0.7, 0.4)
    slop = ring_noise(r, s, 420, 1500) * (0.5 + 0.18 * ring_noise(r, s, 4, 14)) * 0.35
    return np.tanh((ring_noise(r, s, 1500, 8200) * 0.55 + ring * 0.9 + grit / grit.std() * 0.35 + slop) * 0.8)


def pump_run(r):
    """A small hydraulic pump: four strokes a second that push hard, a motor under them."""
    s = 2.0; x = np.arange(round(R * s)) / R
    stroke = np.concatenate([band(noise(r, 0.17), 260, 1700) * np.sin(np.pi * t(0.17) / 0.17) ** 0.8, np.zeros(round(0.02 * R)), modes(r, 0.05, [330, 760, 1540], [0.012, 0.008, 0.004])])
    a = ring_pulses(r, s, 4, stroke, 0.05, 0.004); push = 0.72 + 0.28 * np.sin(2 * np.pi * 4 * x)
    hum = sum(g * np.sin(2 * np.pi * f * x) for f, g in ((92, 0.9), (184, 0.7), (276, 0.35), (552, 0.18), (1104, 0.07))) * push
    return np.tanh(a / np.abs(a).max() * 1.3 + hum * 0.55 + ring_noise(r, s, 1200, 4200) * 0.05)


def vibro_run(r):
    """An eccentric weight goes round thirty times a second in a steel plate that slaps the wall."""
    s = 2.0; slap = thud(r, 74, 0.033, 0.012) * 1.5 + env(0.033, 0.0005, 0.004) * band(noise(r, 0.033), 500, 4200) * 0.8
    a = ring_pulses(r, s, 30, slap, 0.18, 0.02); rattle = ring_pulses(r, s, 60, modes(r, 0.02, [2100, 3350, 4700], [0.004, 0.003, 0.002]), 0.8, 0.3)
    return np.tanh((a / a.std() * 0.62 + rattle / rattle.std() * 0.16 + ring_noise(r, s, 40, 130) * 0.45) * 0.95)


COUNT = dict(strain_grip=2, heavy_hit=2, chop=3, split=3, burst=2, valve=1, saw_stone=1, pump_run=1, vibro_run=1)
LOOPS = {"saw_stone", "pump_run", "vibro_run"}
DRY = LOOPS | {"strain_grip", "valve"}
if __name__ == "__main__":
    for name, n in COUNT.items():
        if sys.argv[2:] and name not in sys.argv[2:]: continue
        for i in range(n):
            r = rng_of(f"{name}{i}"); x = globals()[name](r)
            if name not in DRY: x = yard(r, x, 0.24 if name in ("heavy_hit", "burst") else 0.16, 0.9 if name in ("heavy_hit", "burst") else 0.45)
            if name not in LOOPS: x = x[: np.nonzero(np.abs(x) > np.abs(x).max() * 0.002)[0][-1] + 1]; k = min(300, len(x)); x[-k:] *= np.linspace(1, 0, k)
            wavfile.write(f"{sys.argv[1]}/{name}_{i}.wav", R, (x / np.abs(x).max() * 0.92 * 32767).astype(np.int16))
