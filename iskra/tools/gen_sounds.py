"""Synthesizes the app's short sound effects into app/src/main/res/raw/*.wav.

Run from the iskra/ folder:  python3 tools/gen_sounds.py
Everything is generated from sine waves and noise, so there are no third-party samples.
"""
import os
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "app", "src", "main", "res", "raw")
rng = np.random.default_rng(7)


def t_of(dur):
    return np.arange(int(SR * dur)) / SR


def env(n, attack=0.005, decay=None, release=0.03):
    """Fast attack, exponential decay (if given), short release to avoid clicks."""
    t = np.arange(n) / SR
    e = np.ones(n)
    a = max(1, int(attack * SR))
    e[:a] = np.linspace(0, 1, a)
    if decay:
        e *= np.exp(-t / decay)
    r = min(n, max(1, int(release * SR)))
    e[-r:] *= np.linspace(1, 0, r)
    return e


def tone(freq, dur, decay=0.15, harmonics=((1, 1.0),), attack=0.004, sweep_to=None):
    t = t_of(dur)
    if sweep_to:
        f = np.linspace(freq, sweep_to, len(t))
        phase = 2 * np.pi * np.cumsum(f) / SR
    else:
        phase = 2 * np.pi * freq * t
    x = sum(a * np.sin(phase * k) for k, a in harmonics)
    return x * env(len(t), attack, decay)


BELL = ((1, 1.0), (2, 0.35), (3, 0.12))
SOFT = ((1, 1.0), (2, 0.15))


def seq(*parts, gap=0.0):
    """Concatenate (offset_seconds, signal) pairs into one buffer."""
    end = max(off + len(sig) / SR for off, sig in parts)
    out = np.zeros(int(end * SR) + 1)
    for off, sig in parts:
        i = int(off * SR)
        out[i:i + len(sig)] += sig
    return out


def noise(dur, decay=0.05, lowpass=0.2):
    n = int(SR * dur)
    x = rng.standard_normal(n)
    y = np.zeros(n)
    acc = 0.0
    for i in range(n):  # one-pole low-pass
        acc += lowpass * (x[i] - acc)
        y[i] = acc
    return y * env(n, 0.001, decay)


def save(name, x, peak=0.55):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    data = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def note(n):
    """MIDI note number to Hz."""
    return 440.0 * 2 ** ((n - 69) / 12)


os.makedirs(OUT, exist_ok=True)

save("sfx_done", seq((0, tone(note(88), 0.18, 0.08, BELL)), (0.07, tone(note(95), 0.32, 0.14, BELL))))
save("sfx_undo", seq((0, tone(note(79), 0.14, 0.07, SOFT)), (0.07, tone(note(74), 0.2, 0.09, SOFT))), peak=0.4)
save("sfx_tap", tone(700, 0.07, 0.025, SOFT, sweep_to=380), peak=0.45)
save("sfx_pop", tone(420, 0.11, 0.05, SOFT, sweep_to=980), peak=0.45)
save("sfx_coin", seq((0, tone(note(83), 0.07, 0.05, ((1, 1), (3, 0.2)))), (0.06, tone(note(88), 0.3, 0.12, ((1, 1), (3, 0.2))))))
save("sfx_start", tone(520, 0.14, 0.06, SOFT, sweep_to=880), peak=0.4)

arp = [72, 76, 79, 84]
save("sfx_levelup", seq(*[(i * 0.085, tone(note(n), 0.25 if i < 3 else 0.6, 0.12 if i < 3 else 0.3, BELL)) for i, n in enumerate(arp)],
                        (0.34, tone(note(91), 0.5, 0.25, BELL) * 0.4)))

chord = sum(tone(note(n), 0.9, 0.45, SOFT, attack=0.04) for n in (72, 76, 79))
sparkle = seq(*[(0.25 + i * 0.06, tone(note(n), 0.2, 0.08, BELL) * 0.5) for i, n in enumerate([88, 91, 96, 100])])
save("sfx_streak", seq((0, chord), (0, sparkle)))

fan = [(0, 67, 0.12), (0.13, 72, 0.12), (0.26, 76, 0.12), (0.39, 79, 0.5)]
fanfare = seq(*[(o, tone(note(n), d + 0.1, d, ((1, 1), (2, 0.5), (3, 0.25), (4, 0.12)))) for o, n, d in fan])
final = sum(tone(note(n), 1.1, 0.5, ((1, 1), (2, 0.4), (3, 0.2)), attack=0.02) for n in (72, 76, 79, 84))
save("sfx_milestone", seq((0, fanfare), (0.62, final * 0.8), (0.62, sparkle * 0.8)))

casc = [96, 93, 91, 88, 86, 84]
save("sfx_achieve", seq(*[(i * 0.055, tone(note(n), 0.3, 0.1, BELL)) for i, n in enumerate(casc)]), peak=0.45)

rise = tone(300, 0.55, 0.4, SOFT, attack=0.05, sweep_to=1400) * 0.6
tw = seq(*[(0.35 + i * 0.05, tone(note(n), 0.18, 0.07, BELL) * 0.6) for i, n in enumerate([91, 95, 98, 103])])
save("sfx_chest", seq((0, rise), (0, tw)))

thump = tone(130, 0.18, 0.06, ((1, 1), (2, 0.3)), sweep_to=55)
save("sfx_hit", seq((0, thump), (0, noise(0.12, 0.03, 0.35) * 0.5)), peak=0.6)
save("sfx_crit", seq((0, thump), (0, noise(0.12, 0.03, 0.35) * 0.5), (0.05, tone(note(96), 0.35, 0.12, BELL) * 0.6)), peak=0.6)
save("sfx_boss_win", seq((0, thump), (0.12, tone(note(72), 0.2, 0.1, BELL)), (0.22, tone(note(76), 0.2, 0.1, BELL)),
                         (0.32, tone(note(79), 0.2, 0.1, BELL)), (0.42, final * 0.8)))

tg = t_of(0.9)
growl = (np.sin(2 * np.pi * 68 * tg) + 0.7 * np.sin(2 * np.pi * 71.5 * tg) + 0.3 * np.sin(2 * np.pi * 136 * tg))
growl *= (0.6 + 0.4 * np.sin(2 * np.pi * 7 * tg)) * env(len(tg), 0.15, None, 0.3)
save("sfx_boss_appear", growl, peak=0.6)

ice = seq(*[(rng.uniform(0, 0.45), tone(rng.uniform(2200, 4200), 0.2, 0.08, ((1, 1),)) * 0.6) for _ in range(14)])
save("sfx_freeze", ice, peak=0.4)

save("sfx_sad", seq((0, tone(note(76), 0.35, 0.25, SOFT, attack=0.03)), (0.25, tone(note(72), 0.35, 0.25, SOFT, attack=0.03)),
                    (0.5, tone(note(69), 0.6, 0.35, SOFT, attack=0.03))), peak=0.4)

bell = ((1, 1.0), (2.0, 0.5), (2.76, 0.35), (5.4, 0.15))
save("sfx_timer_end", seq((0, tone(880, 1.2, 0.5, bell)), (0.45, tone(880, 1.4, 0.6, bell))), peak=0.5)

print("sounds written to", os.path.abspath(OUT))
