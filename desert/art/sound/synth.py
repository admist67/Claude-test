"""All game sounds, synthesised. Run: python3 art/sound/synth.py [--check]. Loops are seamless: built in the
frequency domain or by circular convolution."""
import os
import sys
import wave

import numpy as np

RATE = 22050
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../sound")
rng = np.random.default_rng(7)


def save(name, x, peak=0.89):
    x = x - x.mean() if "loop" in name else x
    x = x / np.abs(x).max() * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())
    return x


def shaped(n, curve):
    """Seamless noise whose spectrum follows curve(freq)."""
    f = np.fft.rfftfreq(n, 1 / RATE)
    s = curve(np.maximum(f, 1.0)) * np.exp(1j * rng.uniform(0, 2 * np.pi, f.size))
    s[0] = 0
    x = np.fft.irfft(s, n)
    return x / x.std()


def band(lo, hi, tilt=0.0, soft=2):
    return lambda f: f**tilt / np.sqrt((1 + (lo / f) ** (2 * soft)) * (1 + (f / hi) ** (2 * soft)))


def ring(freqs, seconds):
    """Decaying resonances: [(hz, decay seconds, level)]."""
    t = np.arange(int(seconds * RATE)) / RATE
    return sum(level * np.exp(-t / decay) * np.sin(2 * np.pi * hz * t) for hz, decay, level in freqs)


def circular(x, h):
    h = np.pad(h, (0, max(0, x.size - h.size)))[: x.size]
    return np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(h), x.size)


def engine(name, rpm, load, seconds=1.6):
    """Flat four through a short twin exhaust. One cycle is two turns with four uneven beats."""
    cycle = 120.0 / rpm
    cycles = round(seconds / cycle)
    n = round(cycles * cycle * RATE)
    beats = np.zeros(n)
    level = [1.0, 0.80, 0.93, 0.74]
    shift = [0.0, 0.012, -0.006, 0.016]
    for c in range(cycles):
        for k in range(4):
            at = (c + k / 4 + shift[k] + rng.normal(0, 0.0025)) * n / cycles
            i = int(at) % n
            hit = level[k] * (1 + rng.normal(0, 0.07 if load > 0.5 else 0.16))
            width = int(RATE * (0.0011 if load > 0.5 else 0.0019))
            pulse = np.hanning(width * 2)[width // 2:]
            for j, p in enumerate(pulse):
                beats[(i + j) % n] += hit * p
    pipe = ring([(96, 0.018, 0.45), (215, 0.012, 0.8), (430, 0.008, 1.0), (820, 0.005, 0.75 * load + 0.15), (1500, 0.003, 0.55 * load + 0.05), (2700, 0.0016, 0.3 * load)], 0.12)  # phone speakers start at 200 Hz
    x = circular(beats, pipe)
    x /= x.std()
    breath = shaped(n, band(350, 2600, -0.4)) * (0.35 + 0.65 * np.clip(circular(beats, np.exp(-np.arange(500) / 90.0)), 0, None) / 12)
    turn = np.arange(n) / n * cycles
    whine = sum(a * np.sin(2 * np.pi * turn * h) for h, a in ((23, 0.05), (34, 0.035), (46, 0.02)))
    x = x + breath * (0.10 + 0.16 * load) + whine * (0.6 + 0.4 * load)
    return save(name, np.tanh(x * (0.55 + 0.35 * load)), 0.8)


def hits(n, count, h, low=0.2):
    x = np.zeros(n)
    x[rng.integers(0, n, count)] += rng.uniform(low, 1.0, count) ** 2.2 * rng.choice([-1, 1], count)
    return circular(x, h)


def main():
    os.makedirs(OUT, exist_ok=True)
    for rpm in (1000, 2400, 4200, 6400):
        engine(f"engine_{rpm}_loop", rpm, 1.0 if rpm > 1000 else 0.45)
    engine("engine_off_loop", 3000, 0.15)

    n = int(3.0 * RATE)
    t = np.arange(n) / n
    # Sand under tyres: a dense hiss of grains with a soft low push.
    grains = hits(n, 26000, ring([(3100, 0.0012, 1), (1700, 0.002, 0.7)], 0.02))
    sand = shaped(n, band(260, 2600, -0.55)) + 0.9 * grains / grains.std() + 0.8 * shaped(n, band(45, 170, -0.4))
    save("roll_sand_loop", sand * (1 + 0.14 * np.sin(2 * np.pi * 5 * t) + 0.1 * np.sin(2 * np.pi * 11 * t + 1)))
    # Hard clay: rumble and flying gravel.
    gravel = hits(n, 900, ring([(1450, 0.004, 1), (2700, 0.002, 0.8), (620, 0.006, 0.6)], 0.04))
    save("roll_hard_loop", shaped(n, band(55, 420, -0.5)) + 0.55 * gravel / gravel.std() + 0.25 * shaped(n, band(700, 2400, -0.6)))
    # Tyres sliding: sand thrown aside.
    save("slide_loop", shaped(n, band(700, 4200, -0.35)) * (1 + 0.3 * shaped(n, band(3, 14))) + 0.5 * shaped(n, band(120, 420, -0.3)))
    n = int(8.0 * RATE)
    gust = 1 + 0.42 * shaped(n, band(0.12, 0.7))
    whistle = shaped(n, band(420, 620, 0, 4)) * np.clip(shaped(n, band(0.12, 0.5)), 0, None) * 0.22
    save("wind_loop", shaped(n, band(90, 480, -0.7)) * np.clip(gust, 0.15, 2.2) + whistle)

    t = np.arange(int(0.5 * RATE)) / RATE
    puff = shaped(t.size, band(200, 1800, -0.5))
    save("thump_soft", ring([(62, 0.05, 0.8), (118, 0.03, 0.6), (260, 0.022, 0.5)], 0.5) + puff * np.exp(-t / 0.045) * 0.16)
    metal = ring([(74, 0.06, 1), (235, 0.035, 0.8), (610, 0.03, 0.35), (1330, 0.025, 0.12), (2140, 0.018, 0.06)], 0.5)
    save("thump_hard", metal + puff * np.exp(-t / 0.06) * 0.22)
    scrape = shaped(t.size, band(500, 3000, -0.3))
    body = ring([(96, 0.05, 1), (340, 0.05, 0.5), (870, 0.06, 0.25), (1610, 0.05, 0.16)], 0.5)
    save("crash", body + scrape * np.exp(-t / 0.11) * 0.3)


def check():
    for f in sorted(os.listdir(OUT)):
        if not f.endswith(".wav"):
            continue
        with wave.open(os.path.join(OUT, f)) as w:
            x = np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32768
        s = np.abs(np.fft.rfft(x)) ** 2
        q = np.fft.rfftfreq(x.size, 1 / RATE)
        share = [s[(q >= a) & (q < b)].sum() / s.sum() for a, b in ((0, 60), (60, 250), (250, 1000), (1000, 4000), (4000, 11025))]
        seam = abs(x[0] - x[-1]) / (np.abs(np.diff(x)).mean() * 4 + 1e-9)
        top = q[np.argsort(s)[-3:]]
        print(f"{f:24s} {x.size / RATE:5.2f}s rms {x.std():.2f} bands " + " ".join(f"{v:.2f}" for v in share) + f" seam {seam:.2f} peaks {np.round(top)}")


if __name__ == "__main__":
    main()
    if "--check" in sys.argv:
        check()
