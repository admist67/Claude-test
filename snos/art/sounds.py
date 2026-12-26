"""All sounds of the test ground, synthesised from noise and ringing modes: python sounds.py OUT_DIR [name ...]"""
import sys, zlib
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, fftconvolve

R = 44100


def rng_of(name): return np.random.default_rng(zlib.crc32(name.encode()))
def t(sec): return np.arange(round(R * sec)) / R
def band(x, lo, hi, order=2): return sosfilt(butter(order, [max(lo, 20) / (R / 2), min(hi, 20000) / (R / 2)], "band", output="sos"), x)
def low(x, f, order=2): return sosfilt(butter(order, f / (R / 2), "low", output="sos"), x)
def env(sec, attack, decay): x = t(sec); return np.minimum(x / max(attack, 1e-4), 1) * np.exp(-np.maximum(x - attack, 0) / decay)
def noise(r, sec): return r.standard_normal(round(R * sec))


def modes(r, sec, freqs, decays, amps=None, detune=0.01):
    x = t(sec); out = np.zeros_like(x)
    for i, (f, d) in enumerate(zip(freqs, decays)):
        f *= 1 + r.normal(0, detune)
        out += (amps[i] if amps else 1 / (i + 1)) * np.sin(2 * np.pi * f * x + r.uniform(0, 6.28)) * np.exp(-x / d)
    return out


def put(out, x, at, gain=1.0):
    i = int(at * R); n = min(len(x), len(out) - i)
    if n > 0: out[i:i + n] += x[:n] * gain


def yard(r, x, amount=0.18, size=0.5):
    ir = noise(r, size) * np.exp(-t(size) / (size / 5)); ir = low(ir, 3500); ir[: round(0.012 * R)] = 0
    wet = fftconvolve(x, ir / np.sqrt((ir ** 2).sum()))
    out = np.zeros(len(wet)); out[: len(x)] = x
    return out + wet * amount


def grains(r, sec, count, make, spread):
    out = np.zeros(round(R * sec))
    for _ in range(count): put(out, make(), min(abs(r.exponential(spread)), sec * 0.9), r.uniform(0.15, 1) ** 1.5)
    return out


def thud(r, f, sec=0.35, d=0.07): x = t(sec); return np.sin(2 * np.pi * (f * x + f * 0.6 * 0.03 * (1 - np.exp(-x / 0.03)))) * np.exp(-x / d)


def brick_hit(r):
    o = env(0.5, 0.001, 0.02) * band(noise(r, 0.5), 700, 5200) * 1.2 + np.pad(thud(r, r.uniform(85, 110)), (0, round(0.15 * R)))[: round(0.5 * R)] * 1.3
    return o + modes(r, 0.5, [1240, 2130, 3010], [0.012, 0.01, 0.008]) * 0.4 + grains(r, 0.5, 14, lambda: env(0.05, 0.0005, 0.006) * band(noise(r, 0.05), 1500, 7000), 0.1) * 0.5


def brick_fall(r):
    return grains(r, 1.1, 46, lambda: env(0.09, 0.0006, r.uniform(0.006, 0.02)) * band(noise(r, 0.09), r.uniform(350, 1100), r.uniform(2600, 6500)) + modes(r, 0.09, [r.uniform(700, 1900)], [0.01]) * 0.35, 0.24) + env(1.1, 0.01, 0.22) * low(noise(r, 1.1), 420) * 0.7


def wood_hit(r):
    f = r.uniform(150, 220)
    return modes(r, 0.45, [f, f * 2.4, f * 4.1, f * 6.3], [0.07, 0.04, 0.025, 0.015], [1, 0.7, 0.4, 0.25], 0.03) * 1.2 + env(0.45, 0.0008, 0.012) * band(noise(r, 0.45), 500, 4200)


def wood_crack(r):
    o = np.zeros(round(0.9 * R)); at = 0
    for i in range(r.integers(5, 10)):
        g = env(0.1, 0.0003, r.uniform(0.004, 0.018)) * band(noise(r, 0.1), r.uniform(900, 1800), 9000) + modes(r, 0.1, [r.uniform(350, 900), r.uniform(1200, 2400)], [0.018, 0.01]) * 0.5
        put(o, g, at, r.uniform(0.35, 1)); at += r.exponential(0.045)
    return o + np.pad(wood_hit(r), (0, len(o) - round(0.45 * R))) * 0.6


def concrete_hit(r):
    return env(0.6, 0.001, 0.03) * band(noise(r, 0.6), 300, 3600) * 1.1 + np.pad(thud(r, r.uniform(58, 74), 0.45, 0.10), (0, round(0.15 * R)))[: round(0.6 * R)] * 1.6 + grains(r, 0.6, 10, lambda: env(0.06, 0.0006, 0.008) * band(noise(r, 0.06), 900, 5000), 0.14) * 0.4


def concrete_fall(r):
    return grains(r, 1.4, 34, lambda: env(0.14, 0.001, r.uniform(0.012, 0.035)) * band(noise(r, 0.14), r.uniform(180, 600), r.uniform(1500, 4000)), 0.3) + env(1.4, 0.015, 0.3) * low(noise(r, 1.4), 240) * 1.5


def glass_break(r):
    return grains(r, 1.2, 42, lambda: modes(r, 0.22, [r.uniform(2300, 8200), r.uniform(4000, 12000)], [r.uniform(0.01, 0.06), 0.02]), 0.2) + env(1.2, 0.0005, 0.02) * band(noise(r, 1.2), 2500, 14000) * 1.4


def metal_hit(r):
    f = r.uniform(190, 330)
    return modes(r, 1.3, [f, f * 1.51, f * 2.37, f * 3.43, f * 4.9, f * 7.2], [0.35, 0.28, 0.2, 0.14, 0.09, 0.05], [0.8, 0.9, 0.8, 0.6, 0.5, 0.35], 0.04) + env(1.3, 0.0005, 0.008) * band(noise(r, 1.3), 1500, 9000)


def metal_creak(r): return creak(r, 260, 1.3, 5) * 1.0
def wood_creak(r): return creak(r, 130, 1.2, 9)


def creak(r, f, sec, rough):
    x = t(sec); rate = 26 + 22 * np.sin(np.pi * x / sec) + low(noise(r, sec), 6) * 900
    phase = np.cumsum(np.maximum(rate, 6)) / R; ticks = np.diff(np.floor(phase), prepend=0) > 0
    pulse = np.zeros_like(x); pulse[ticks] = r.uniform(0.4, 1, ticks.sum())
    body = modes(r, 0.12, [f, f * 2.7, f * 5.2, f * rough], [0.03, 0.02, 0.012, 0.008], None, 0.05)
    return fftconvolve(pulse, body)[: len(x)] * np.sin(np.pi * x / sec) ** 0.7


def stone_creak(r):
    return grains(r, 1.0, 26, lambda: env(0.05, 0.0004, r.uniform(0.002, 0.01)) * band(noise(r, 0.05), 900, 6000), 0.35) * 0.9 + env(1.0, 0.2, 0.3) * low(noise(r, 1.0), 130) * 1.1


def slate_hit(r):
    return modes(r, 0.5, [900, 1730, 2910], [0.03, 0.02, 0.014], [1, 0.8, 0.5], 0.08) * 0.8 + env(0.5, 0.0005, 0.015) * band(noise(r, 0.5), 1200, 9000) + grains(r, 0.5, 12, lambda: modes(r, 0.05, [r.uniform(1500, 4200)], [0.008]), 0.12) * 0.6


def rumble(r):
    x = noise(r, 3.2); e = np.minimum(t(3.2) / 0.25, 1) * np.exp(-np.maximum(t(3.2) - 0.7, 0) / 0.8)
    return (low(x, 110, 3) * 3.2 + low(x, 420) * 0.5) * e + grains(r, 3.2, 90, lambda: env(0.12, 0.002, 0.03) * band(noise(r, 0.12), 150, 1800), 0.8) * 0.35


def explosion(r):
    s = 3.0; x = t(s); f = 34 + 95 * np.exp(-x / 0.07)
    o = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-x / 0.42) * 2.4 + env(s, 0.001, 0.05) * noise(r, s) * 1.5
    return np.tanh((o + low(noise(r, s), 700) * env(s, 0.004, 0.34) * 2.6 + low(noise(r, s), 160, 3) * env(s, 0.03, 0.9) * 3.4) * 1.1)


def cannon_shot(r):
    s = 1.8; x = t(s); f = 48 + 120 * np.exp(-x / 0.035)
    o = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-x / 0.2) * 2.2 + env(s, 0.0006, 0.03) * noise(r, s) * 1.6
    return np.tanh((o + low(noise(r, s), 900) * env(s, 0.002, 0.14) * 2.4) * 1.2)


def rocket_shot(r):
    s = 1.7; x = t(s); n = noise(r, s)
    jet = band(n, 300, 5200) * np.minimum(x / 0.03, 1) * np.exp(-x / 0.45) * 1.3 + low(n, 260) * np.exp(-x / 0.3) * 2.2
    return np.tanh((jet * (1 + 0.25 * low(noise(r, s), 40) * 8) + np.pad(thud(r, 70, 0.4, 0.09), (0, len(x) - round(0.4 * R))) * 1.5 + env(s, 0.0005, 0.012) * n) * 1.1)


def reload(r):
    o = np.zeros(round(0.5 * R)); put(o, metal_hit(r)[: round(0.25 * R)] * np.linspace(1, 0, round(0.25 * R)) * 0.35, 0.0); put(o, place(r), 0.02); put(o, place(r), 0.24, 0.8); return o


def swing(r):
    s = 0.42; x = t(s); e = np.exp(-((x - 0.2) / 0.075) ** 2); n = noise(r, s)
    return (band(n, 260, 900) * 0.8 + band(n, 700, 2400) * e * 0.5) * e


def step(r): return env(0.2, 0.004, 0.03) * band(noise(r, 0.2), 180, 2200) * 0.9 + grains(r, 0.2, 9, lambda: env(0.03, 0.0006, 0.004) * band(noise(r, 0.03), 1200, 6000), 0.05) * 0.4
def beep(r): return modes(r, 0.12, [2100, 4200], [0.2, 0.1], [1, 0.25], 0) * np.minimum(1, (0.12 - t(0.12)) / 0.01)
def place(r): return env(0.2, 0.001, 0.012) * band(noise(r, 0.2), 500, 5000) + modes(r, 0.2, [310, 820], [0.03, 0.015])


def wind(r):
    s = 12.0; n = noise(r, s + 1); g = low(noise(r, s + 1), 0.5, 1); g = 0.6 + 0.4 * g / np.abs(g).max()
    x = band(n, 120, 620) * g + band(n, 1500, 5200) * 0.05 * g
    k = R; f = np.linspace(0, 1, k); x[:k] = x[:k] * np.sqrt(f) + x[-k:] * np.sqrt(1 - f)
    return x[: round(s * R)]


# Loops: everything in them goes round, so the end runs into the start without a seam.
def ring_noise(r, sec, lo, hi):
    n = round(R * sec); f = np.fft.rfftfreq(n, 1 / R); shape = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    x = np.fft.irfft(shape * r.uniform(0.6, 1.4, len(f)) * np.exp(2j * np.pi * r.random(len(f))), n); return x / x.std()


def ring_pulses(r, sec, rate, body, uneven=0.2, late=0.0):
    """`body` struck `rate` times a second all round the loop."""
    n = round(R * sec); hits = np.zeros(n); count = round(rate * sec)
    for i in range(count): hits[int((i + r.normal(0, late)) * n / count) % n] += 1 + r.normal(0, uneven)
    full = np.zeros(n); full[: min(n, len(body))] = body[:n]
    return np.fft.irfft(np.fft.rfft(hits) * np.fft.rfft(full), n)


def saw_run(r):
    s = 2.0; kick = modes(r, 0.05, [205, 430, 980, 2150, 3900], [0.008, 0.006, 0.004, 0.0025, 0.0015], [1, 0.9, 0.7, 0.45, 0.25], 0) + env(0.05, 0.0004, 0.0025) * noise(r, 0.05) * 0.5
    x = ring_pulses(r, s, 122, kick, 0.16, 0.02); x = x / x.std() + ring_noise(r, s, 1400, 5200) * 0.16 + ring_noise(r, s, 60, 260) * 0.2
    return np.tanh(x * 0.75)


def saw_bite(r):
    s = 2.0; tooth = env(0.03, 0.0008, 0.005) * band(noise(r, 0.03), 900, 5200) + modes(r, 0.03, [640, 1450], [0.006, 0.004]) * 0.5
    x = ring_pulses(r, s, 92, tooth, 0.45, 0.12); return np.tanh((x / x.std() + ring_noise(r, s, 700, 4200) * 0.55) * 0.7)


def breaker_run(r):
    s = 2.0; blow = thud(r, 96, 0.075, 0.022) * 1.6 + modes(r, 0.075, [1180, 2470, 4100], [0.014, 0.009, 0.006], [0.7, 0.5, 0.35], 0) + env(0.075, 0.0006, 0.008) * band(noise(r, 0.075), 700, 6500)
    x = ring_pulses(r, s, 13, blow, 0.12, 0.015); hum = ring_pulses(r, s, 210, modes(r, 0.02, [420, 1260], [0.004, 0.002]), 0.05)
    return np.tanh((x / np.abs(x).max() * 2.0 + hum / hum.std() * 0.09 + ring_noise(r, s, 900, 3800) * 0.05) * 1.1)


def winch_run(r):
    s = 2.0; x = np.arange(round(R * s)) / R
    whine = sum(a * np.sin(2 * np.pi * f * x + 0.35 * np.sin(2 * np.pi * 4 * x)) for f, a in ((172, 0.8), (344, 0.7), (516, 0.5), (860, 0.35), (1376, 0.22), (2064, 0.12)))
    tick = modes(r, 0.03, [1500, 3100, 5200], [0.005, 0.003, 0.002]) + env(0.03, 0.0003, 0.002) * noise(r, 0.03)
    t1 = ring_pulses(r, s, 26, tick, 0.2, 0.03); return np.tanh(whine * 0.45 + t1 / np.abs(t1).max() * 0.8 + ring_noise(r, s, 300, 2600) * 0.10)


def hook_shot(r):
    s = 0.9; x = t(s); air = band(noise(r, s), 500, 6500) * (env(s, 0.001, 0.05) * 1.5 + np.exp(-x / 0.25) * 0.25)
    whirr = band(noise(r, s), 1500, 5000) * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(95 - 50 * x / s) / R)) * np.minimum(x / 0.05, 1) * np.exp(-x / 0.35) * 0.5
    return np.tanh((air + whirr + np.pad(thud(r, 105, 0.3, 0.05), (0, len(x) - round(0.3 * R))) * 1.8) * 1.1)


def hook_bite(r):
    o = metal_hit(r)[: round(0.8 * R)] * np.linspace(1, 0, round(0.8 * R)) ** 1.5; put(o, wood_crack(r)[: round(0.4 * R)], 0.0, 0.5)
    for i in range(6): put(o, modes(r, 0.08, [r.uniform(1700, 4200)], [0.012]), 0.05 + i * r.uniform(0.02, 0.05), 0.3)
    return o


def pin(r):
    o = np.zeros(round(0.5 * R)); put(o, place(r), 0, 0.7); put(o, modes(r, 0.4, [3350, 5230, 7480], [0.09, 0.06, 0.03], [0.6, 0.4, 0.25]), 0.05, 0.6); put(o, place(r), 0.16, 0.9); return o


def hiss(r):
    s = 5.0; x = t(s); n = noise(r, s)
    return (band(n, 1800, 9500) * 0.6 + band(n, 350, 1400) * 0.3 * (1 + low(noise(r, s), 12) * 12)) * np.minimum(x / 0.12, 1) * np.minimum((s - x) / 1.2, 1) * (0.7 + 0.6 * np.exp(-x / 0.3))


def whistle(r):
    s = 1.32; x = t(s); f = 2050 * (0.42 ** (x / s)) + 14 * np.sin(2 * np.pi * 9 * x); p = 2 * np.pi * np.cumsum(f) / R
    e = np.minimum(x / 0.08, 1) * (0.18 + 0.82 * (x / s) ** 1.6) * np.minimum((s - x) / 0.02, 1)
    return (np.sin(p) + 0.35 * np.sin(2 * p) + 0.15 * np.sin(3 * p) + band(noise(r, s), 500, 3500) * 0.35) * e


def disc_run(r):
    """The wheel of the disc launcher: an electric hum with a thin steel ring on top."""
    s = 2.0; x = np.arange(round(R * s)) / R
    hum = sum(a * np.sin(2 * np.pi * f * x + 0.5 * np.sin(2 * np.pi * 3 * x)) for f, a in ((118, 0.7), (236, 0.6), (472, 0.35), (826, 0.2)))
    ring = sum(a * np.sin(2 * np.pi * f * x) * (0.6 + 0.4 * np.sin(2 * np.pi * w * x)) for f, a, w in ((2360, 0.16, 11), (3187, 0.10, 14), (4410, 0.05, 9)))
    return np.tanh(hum * 0.55 + ring + ring_noise(r, s, 700, 3600) * 0.09)


def disc_shot(r):
    """A knock of air, the wheel lets go with a clang, the blade sings away."""
    s = 1.1; x = t(s); n = noise(r, s); f = 1650 * np.exp(-x / 0.9) + 60 * np.sin(2 * np.pi * 31 * x)
    sing = (np.sin(2 * np.pi * np.cumsum(f) / R) + 0.5 * np.sin(2 * np.pi * np.cumsum(f * 1.52) / R)) * np.minimum(x / 0.02, 1) * np.exp(-x / 0.24) * (0.7 + 0.3 * np.sin(2 * np.pi * 47 * x))
    o = band(n, 350, 5200) * env(s, 0.001, 0.055) * 1.5 + sing * 0.55 + band(n, 2400, 9000) * np.exp(-x / 0.16) * 0.28
    put(o, thud(r, 92, 0.4, 0.06), 0, 1.7); put(o, modes(r, 0.4, [1480, 2630, 4120, 6050], [0.08, 0.06, 0.04, 0.02], [0.6, 0.5, 0.35, 0.2]), 0.004, 0.55); return np.tanh(o * 1.1)


def disc_cut(r):
    """Teeth run through wood in a tenth of a second."""
    s = 0.5; x = t(s); rate = 520 - 240 * np.minimum(x / 0.16, 1); saw = np.sign(np.sin(2 * np.pi * np.cumsum(rate) / R))
    e = np.minimum(x / 0.006, 1) * np.exp(-np.maximum(x - 0.07, 0) / 0.045)
    o = band(noise(r, s), 700, 6200) * (0.55 + 0.45 * saw) * e * 1.6 + band(saw, 300, 2600) * e * 0.5; put(o, wood_hit(r)[: round(0.3 * R)], 0.0, 0.7)
    put(o, env(0.2, 0.0005, 0.02) * band(noise(r, 0.2), 1200, 7000), 0.09, 0.5); return o


def disc_bounce(r):
    s = 1.0; x = t(s); f = r.uniform(2300, 2900) * (0.62 + 0.38 * np.exp(-x / 0.16)) + 45 * np.sin(2 * np.pi * r.uniform(24, 33) * x)
    whine = np.sin(2 * np.pi * np.cumsum(f) / R) * np.minimum(x / 0.01, 1) * np.exp(-x / 0.2) * 0.5
    return modes(r, s, [1710, 2890, 4370, 6240, 8800], [0.22, 0.16, 0.10, 0.06, 0.03], [0.9, 0.8, 0.55, 0.4, 0.25], 0.02) + env(s, 0.0004, 0.006) * band(noise(r, s), 2000, 12000) * 1.6 + whine


def disc_stick(r):
    """It bites into stone and the free half of it trembles."""
    s = 1.1; x = t(s); w = 27 * (1 + 0.25 * x); wob = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(w) / R)
    boing = (np.sin(2 * np.pi * 212 * x) + 0.6 * np.sin(2 * np.pi * 431 * x) + 0.45 * np.sin(2 * np.pi * 1190 * x)) * wob * np.exp(-x / 0.26) * 0.75
    o = boing + env(s, 0.0006, 0.018) * band(noise(r, s), 500, 6500) * 1.7; put(o, thud(r, 118, 0.3, 0.05), 0, 1.3)
    put(o, modes(r, 0.5, [2140, 3560, 5230], [0.07, 0.05, 0.03], [0.6, 0.45, 0.3]), 0, 0.6); return o


def barrel_set(r):
    """A full steel barrel put down: a dull boom, a rim that rings a little, a slosh."""
    s = 0.9; f = r.uniform(88, 104); o = modes(r, s, [f, f * 1.93, f * 3.07, f * 5.4, f * 8.8], [0.11, 0.09, 0.07, 0.04, 0.025], [1.2, 0.8, 0.5, 0.35, 0.22], 0.02)
    o += env(s, 0.0008, 0.012) * band(noise(r, s), 400, 4200) * 0.8; put(o, modes(r, 0.4, [f * 1.9, f * 5.2], [0.05, 0.03]), 0.085, 0.35)
    x = t(0.6); slosh = band(noise(r, 0.6), 260, 1100) * np.sin(np.pi * x / 0.6) ** 2 * (0.6 + 0.4 * np.sin(2 * np.pi * 6 * x)) * 0.35; put(o, slosh, 0.14); return o


def strike(r):
    """A match: the scratch, the flare, the flame that settles."""
    s = 1.0; x = t(s); o = band(noise(r, s), 1800, 8000) * np.minimum(x / 0.02, 1) * (x < 0.16) * 0.7 * (0.6 + 0.4 * np.sin(2 * np.pi * 70 * x))
    y = np.maximum(x - 0.15, 0); return o + (band(noise(r, s), 500, 6500) * np.exp(-y / 0.12) * 1.3 + low(noise(r, s), 420) * np.exp(-y / 0.25) * 1.1) * (x > 0.15)


def fizz(r):
    """A third of a second of burning powder, soft at both ends: they are laid one over the other."""
    s = 0.62; x = t(s); n = noise(r, s); crack = grains(r, s, 60, lambda: env(0.02, 0.0002, 0.0016) * band(noise(r, 0.02), 1500, 11000), 0.25)
    return (band(n, 2200, 10500) * 0.55 * (0.8 + 0.6 * low(noise(r, s), 30) * 9) + band(n, 380, 1300) * 0.25 + crack * 0.9) * np.sin(np.pi * x / s) ** 0.6


def powder_run(r):
    s = 2.0; return ring_noise(r, s, 2600, 8200) * 0.5 * (1 + 0.25 * ring_noise(r, s, 3, 9)) + ring_pulses(r, s, 75, env(0.01, 0.0002, 0.001) * noise(r, 0.01), 0.6, 0.5) * 0.35


def ui_tap(r):  # a thumb on a stiff rocker switch
    o = env(0.16, 0.0006, 0.007) * band(noise(r, 0.16), 900, 4200) * 0.8 + modes(r, 0.16, [410, 960, 1890], [0.018, 0.011, 0.006], [0.9, 0.5, 0.25], 0)
    put(o, env(0.08, 0.0004, 0.004) * band(noise(r, 0.08), 1800, 6500), 0.034, 0.35); return o


def ui_tick(r): return modes(r, 0.07, [1250, 2600], [0.008, 0.004], [1, 0.3], 0) + env(0.07, 0.0004, 0.003) * band(noise(r, 0.07), 2000, 6000) * 0.3


def ui_back(r):
    o = np.zeros(round(0.2 * R)); put(o, ui_tap(r), 0.0, 0.55); return low(o, 1500) * 1.6


def ui_go(r):  # the big lever: a latch, then something heavy falls into place
    s = 0.9; o = np.zeros(round(s * R)); put(o, ui_tap(r), 0.0, 0.7); put(o, metal_hit(r)[: round(0.5 * R)] * np.linspace(1, 0, round(0.5 * R)) ** 2, 0.07, 0.35)
    put(o, thud(r, 62, 0.7, 0.13), 0.07, 1.5); put(o, env(0.5, 0.002, 0.06) * low(noise(r, 0.5), 500), 0.07, 0.9); return np.tanh(o)


def goal(r):  # a signal rail struck twice, the yard answers: the work is done
    s = 1.9; o = np.zeros(round(s * R))
    for at, k in ((0.0, 0.85), (0.19, 1.0)):
        put(o, modes(r, 1.6, [523, 787, 1318, 2110, 3290], [0.62, 0.50, 0.30, 0.16, 0.08], [1, 0.75, 0.5, 0.3, 0.15], 0.002), at, k)
        put(o, env(0.05, 0.0004, 0.005) * band(noise(r, 0.05), 1500, 7000), at, 0.8 * k)
    put(o, thud(r, 72, 0.6, 0.12), 0.19, 0.7); return np.tanh(o * 0.8)


def bonus(r):  # two small notes upwards
    o = np.zeros(round(0.8 * R))
    for at, f in ((0.0, 784), (0.095, 1175)): put(o, modes(r, 0.6, [f, f * 2.76, f * 5.4], [0.20, 0.08, 0.03], [1, 0.35, 0.12], 0), at)
    return o


def miss(r):  # a dull beam falls into the dust, no fanfare
    s = 1.1; o = np.zeros(round(s * R)); put(o, thud(r, 58, 0.8, 0.16), 0.0, 1.3)
    for at, f in ((0.0, 196), (0.17, 147)): put(o, low(modes(r, 0.7, [f, f * 2.02, f * 3.1], [0.22, 0.12, 0.05], [1, 0.4, 0.2], 0.004), 1300), at, 0.8)
    put(o, env(0.7, 0.01, 0.14) * low(noise(r, 0.7), 420), 0.02, 0.5); return np.tanh(o)


def stamp(r):  # the rubber stamp comes down on the paper
    o = np.zeros(round(0.42 * R)); put(o, thud(r, 104, 0.3, 0.045), 0.0, 1.2); put(o, env(0.2, 0.0008, 0.014) * band(noise(r, 0.2), 300, 3000), 0.0, 1.0)
    put(o, ui_tap(r), 0.15, 0.30); return np.tanh(o)


def coin(r, f=2350):  # one on the counter; a row of them is a sum that counts up
    x = modes(r, 0.30, [f, f * 1.52, f * 2.33], [0.060, 0.040, 0.022], [1, 0.7, 0.4], 0.003); put(x, env(0.05, 0.0003, 0.002) * band(noise(r, 0.05), 3000, 9000), 0.0, 0.6); return x


def bought(r):  # a drawer springs open, the coins in it jump
    s = 1.0; o = np.zeros(round(s * R)); put(o, ui_go(r)[: round(0.5 * R)], 0.0, 0.7)
    for at in (0.10, 0.135, 0.19, 0.22, 0.30, 0.36, 0.47): put(o, coin(r, 2300 * r.uniform(0.85, 1.25)), at, r.uniform(0.18, 0.42))
    put(o, modes(r, 0.8, [1568, 3136, 4710], [0.32, 0.16, 0.07], [1, 0.5, 0.25], 0), 0.06, 0.6); return np.tanh(o)


def evening(r):
    """A quiet summer evening for the menu: wind, three crickets, a far cuckoo once in a while."""
    s = 20.0; n = round(R * s); x = np.arange(n) / R; gust = 0.62 + 0.38 * np.sin(2 * np.pi * x / s - 1.2) * np.cos(4 * np.pi * x / s)
    o = ring_noise(r, s, 110, 480) * gust * 0.30 + ring_noise(r, s, 1400, 3800) * gust ** 2 * 0.045
    for f, rate, loud, start in ((4150, 2.6, 0.17, 0.1), (4480, 2.15, 0.10, 0.3), (3890, 3.0, 0.055, 0.2)):
        chirps = round(rate * s)
        for i in range(chirps):
            if np.sin(2 * np.pi * (i / chirps * 3 + start)) < -0.72: continue  # now and then it falls silent
            at = (i / chirps * s + r.normal(0, 0.012)) % s; swell = r.uniform(0.7, 1.0)
            for p in range(4):
                y = t(0.017); pulse = np.sin(2 * np.pi * f * (1 - 0.012 * y / 0.017) * y) * np.sin(np.pi * y / 0.017) ** 1.2 * loud * swell * (0.6, 0.85, 1.0, 0.9)[p]
                k = (round(at * R) + round(p * 0.031 * R)) % n; m = min(len(pulse), n - k); o[k:k + m] += pulse[:m]
    for call in range(4):
        for f, at, sec in ((662, 0.0, 0.17), (541, 0.34, 0.30)):
            y = t(sec); tone = (np.sin(2 * np.pi * f * y) + 0.12 * np.sin(4 * np.pi * f * y)) * np.sin(np.pi * y / sec) ** 0.6 * 0.10
            for echo, share in ((0.0, 1.0), (0.13, 0.35), (0.29, 0.18)): put(o, tone, 11.0 + call * 1.18 + at + echo, share)
    return o


def town(r):
    """What reaches a building site from the town at dusk: its hum, a few cars, two dogs, a loose rope on the crane."""
    s = 24.0; n = round(R * s); x = np.arange(n) / R; slow = 0.8 + 0.2 * np.sin(2 * np.pi * x / s + 0.7)
    o = ring_noise(r, s, 45, 190) * slow * 0.50 + ring_noise(r, s, 190, 620) * 0.10 + ring_noise(r, s, 700, 1500) * slow ** 2 * 0.02
    for at, wide, loud, hi in ((3.4, 1.5, 0.20, 1100), (9.1, 2.1, 0.13, 800), (14.8, 1.3, 0.17, 1250), (20.3, 1.8, 0.11, 700)):
        away = np.abs((x - at + s / 2) % s - s / 2); o += ring_noise(r, s, 230, hi) * np.exp(-(away / wide) ** 2) * loud
    for f, loud, barks in ((410, 0.10, (5.2, 5.62, 6.5)), (560, 0.06, (7.1, 7.36, 7.62, 17.2, 17.5))):
        for at in barks:
            y = t(0.15); bend = f * (1 + 0.5 * np.sin(np.pi * y / 0.15)); tone = np.sin(2 * np.pi * np.cumsum(bend) / R)
            bark = band(np.tanh(tone * 3) + noise(r, 0.15) * 0.4, 300, 1700) * np.sin(np.pi * y / 0.15) ** 0.7 * loud
            for echo, share in ((0.0, 1.0), (0.21, 0.4), (0.47, 0.2)): put(o, bark, at + echo, share)
    for at in (1.3, 1.62, 2.4, 11.2, 11.9, 12.1, 18.7, 19.5): put(o, modes(r, 0.9, [742, 1490, 2310, 3120], [0.30, 0.16, 0.08, 0.05], [1, 0.5, 0.35, 0.2]), at, r.uniform(0.012, 0.03))
    for at, f in ((12.9, 150), (21.6, 128)): put(o, low(creak(r, f, 1.5, 4), 900) * 0.10, at)
    return o


COUNT = dict(cannon_shot=2, rocket_shot=2, reload=2, brick_hit=3, brick_fall=3, wood_hit=3, wood_crack=3, concrete_hit=3, concrete_fall=3, glass_break=3, metal_hit=3, slate_hit=3, wood_creak=3, stone_creak=3, metal_creak=2, rumble=2, explosion=2, swing=2, step=4, beep=1, place=1, wind=1,
             saw_run=1, saw_bite=1, breaker_run=1, winch_run=1, hook_shot=1, hook_bite=2, pin=1, hiss=1, whistle=1,
             disc_run=1, disc_shot=2, disc_cut=3, disc_bounce=3, disc_stick=2, barrel_set=2, strike=1, fizz=3, powder_run=1,
             ui_tap=1, ui_tick=1, ui_back=1, ui_go=1, goal=1, bonus=1, miss=1, stamp=1, coin=1, bought=1, evening=1, town=1)
LOOPS = {"wind", "evening", "town", "saw_run", "saw_bite", "breaker_run", "winch_run", "disc_run", "powder_run"}
DRY = LOOPS | {"strike", "fizz", "beep", "swing", "step", "place", "pin", "hiss", "ui_tap", "ui_tick", "ui_back", "bonus", "stamp", "coin"}
if __name__ == "__main__":
    for name, n in COUNT.items():
        if sys.argv[2:] and name not in sys.argv[2:]: continue
        for i in range(n):
            r = rng_of(f"{name}{i}"); x = globals()[name](r)
            if name not in DRY: x = yard(r, x, 0.32 if name in ("explosion", "cannon_shot") else 0.16, 1.2 if name in ("explosion", "cannon_shot") else 0.45)
            if name not in LOOPS: x = x[: np.nonzero(np.abs(x) > np.abs(x).max() * 0.002)[0][-1] + 1]; k = min(300, len(x)); x[-k:] *= np.linspace(1, 0, k)
            wavfile.write(f"{sys.argv[1]}/{name}_{i}.wav", R, (x / np.abs(x).max() * (0.5 if name in ("wind", "evening", "town") else 0.92) * 32767).astype(np.int16))
