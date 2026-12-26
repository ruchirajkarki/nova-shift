"""Makes every sound effect of Nova Shift from nothing but sums: no recordings.

    python3 tools/sounds.py      (from apps/nova-shift; needs numpy and ffmpeg)

Everything is tuned to D, like the music, so effects land inside the tune.
Written to audio/*.mp3.
"""

import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parents[1] / "audio"
rng = np.random.default_rng(7)


def hz(note):
    """MIDI note number to pitch."""
    return 440.0 * 2 ** ((note - 69) / 12)


def t(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def env(x, attack, decay):
    """A soft start and a long natural fall."""
    return np.minimum(1, x / max(attack, 1e-4)) * np.exp(-x / decay)


def tone(freq, x, phase=0.0):
    """A sine whose pitch may change over time."""
    return np.sin(2 * np.pi * np.cumsum(np.broadcast_to(freq, x.shape)) / RATE + phase)


def glass(note, seconds, decay, bright=1.0):
    """A struck glass bar: partials that aren't whole multiples, the high ones gone first."""
    x = t(seconds)
    out = np.zeros_like(x)
    for ratio, gain, fall in ((1, 1, 1), (2.76, 0.32, 0.5), (5.4, 0.14, 0.26), (8.93, 0.06, 0.14)):
        level = gain * (bright if ratio > 1 else 1)
        out += level * tone(hz(note) * ratio, x, rng.uniform(0, 6)) * env(x, 0.003, decay * fall)
    return out


def low_pass(x, cutoff):
    """One gentle pole. The cutoff may change over time."""
    a = 1 - np.exp(-2 * np.pi * np.broadcast_to(cutoff, x.shape) / RATE)
    out = np.empty_like(x)
    y = 0.0
    for i in range(len(x)):
        y += a[i] * (x[i] - y)
        out[i] = y
    return out


def breath(seconds, low, high, shape):
    """Air: noise between two pitches, under a shape."""
    x = t(seconds)
    n = rng.normal(0, 1, len(x))
    n = low_pass(low_pass(n, high), high)
    n -= low_pass(n, low)
    return n * shape(x / seconds)


def room(x, seconds=1.4, wet=0.25, dull=3200):
    """A quiet, dark hall."""
    r = t(seconds)
    tail = rng.normal(0, 1, len(r)) * np.exp(-r / (seconds / 4.5))
    tail = low_pass(tail, dull)
    tail[: int(0.012 * RATE)] = 0
    size = len(x) + len(tail)
    full = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(tail, size), size)
    dry = np.pad(x, (0, len(tail)))
    return dry + wet * full / (np.abs(full).max() + 1e-9) * np.abs(x).max()


def at(parts, seconds):
    """Lays sounds at their times on one strip."""
    out = np.zeros(int(seconds * RATE))
    for start, sound in parts:
        i = int(start * RATE)
        n = min(len(sound), len(out) - i)
        out[i : i + n] += sound[:n]
    return out


def save(name, x, peak=0.8):
    fade = int(0.03 * RATE)
    x = x.copy()
    x[-fade:] *= np.linspace(1, 0, fade)
    x = np.clip(x / (np.abs(x).max() + 1e-9) * peak, -1, 1)
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        with wave.open(f.name, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", f.name, "-ac", "1", "-b:a", "80k",
             str(OUT / f"{name}.mp3")],
            check=True,
        )


def fold(up):
    """The signature: breath, glass and one low note. Up it opens, down it closes."""
    seconds = 0.62
    x = t(seconds)
    p = x / seconds
    way = p if up else 1 - p
    swell = lambda q: np.sin(np.pi * np.clip(q, 0, 1)) ** 1.5
    air = breath(seconds, 300, 900 + 3600 * way, swell) * 0.9
    low = tone(hz(38) * (1 + 0.5 * way if up else 1.5 - 0.5 * p), x) * env(x, 0.03, 0.3) * 0.7
    notes = (62, 69, 74, 81) if up else (81, 74, 69, 62)
    bars = at([(0.06 + i * 0.07, glass(n, 0.9, 0.35, 0.7) * 0.4) for i, n in enumerate(notes)], 1.3)
    return room(at([(0, air / np.abs(air).max() * 0.5), (0, low), (0, bars)], 1.35), 1.6, 0.35)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    # Steps: a soft tick for each direction, all from the same scale.
    for i, note in enumerate((74, 72, 76, 69)):
        x = t(0.16)
        tick = glass(note, 0.16, 0.05, 0.4) * 0.8 + breath(0.16, 800, 3000, lambda q: np.exp(-q * 40)) * 0.5
        save(f"step{i + 1}", room(tick * env(x, 0.002, 0.08), 0.35, 0.12), 0.4)
    save("wait", room(glass(62, 0.25, 0.09, 0.2), 0.4, 0.15), 0.3)
    x = t(0.24)
    save("land", tone(hz(38) * (1 + 0.6 * np.exp(-x * 40)), x) * env(x, 0.003, 0.07)
         + breath(0.24, 150, 900, lambda q: np.exp(-q * 16)) * 0.6, 0.6)
    x = t(0.2)
    save("refuse", tone(hz(45), x) * env(x, 0.004, 0.045) + breath(0.2, 100, 600, lambda q: np.exp(-q * 22)), 0.45)
    save("up", fold(True), 0.75)
    save("down", fold(False), 0.75)
    # Time stops: a long note bends down and hangs. Then it lets go.
    x = t(1.1)
    bend = 1 - 0.5 * np.minimum(1, x / 0.35) ** 0.7
    save("pause", room(tone(hz(74) * bend, x) * env(x, 0.01, 0.5)
                       + breath(1.1, 200, 2600 - 2200 * np.minimum(1, x / 0.4), lambda q: np.exp(-q * 5)) * 0.7, 1.5, 0.4), 0.65)
    x = t(0.5)
    save("resume", room(tone(hz(62) * (1 + np.minimum(1, x / 0.2)), x) * env(x, 0.05, 0.14), 0.8, 0.3), 0.45)
    x = t(0.7)
    save("flip", room(tone(hz(50) * 2 ** (np.sin(np.pi * x / 0.7) * 0.8), x) * env(x, 0.04, 0.24)
                      + breath(0.7, 300, 1800, lambda q: np.sin(np.pi * q)) * 0.8, 1, 0.3), 0.6)
    x = t(0.9)
    grind = breath(0.9, 60, 420, lambda q: np.sin(np.pi * q) ** 0.8)
    save("turn", room(grind / np.abs(grind).max() * 0.8
                      + tone(hz(33), x) * np.sin(np.pi * x / 0.9) * 0.6
                      + at([(0.72, glass(57, 0.18, 0.12))], 0.9) * 0.7, 1.2, 0.3), 0.7)
    x = t(0.9)
    beat = tone(hz(69), x) + tone(hz(69) * 1.012, x) + 0.5 * tone(hz(76) * 0.991, x)
    save("phase", room(beat * np.sin(np.pi * np.minimum(1, x / 0.8)) ** 2, 1.4, 0.45), 0.5)
    save("slide", room(tone(hz(57) * (1 + 0.02 * np.sin(t(0.22) * 60)), t(0.22)) * env(t(0.22), 0.02, 0.06), 0.6, 0.3), 0.3)
    save("tick", room(glass(86, 0.12, 0.03, 0.8), 0.25, 0.1), 0.25)
    save("gate", room(breath(0.3, 200, 1500, lambda q: np.sin(np.pi * np.sqrt(q))) + tone(hz(43), t(0.3)) * env(t(0.3), 0.01, 0.08) * 0.8, 0.6, 0.2), 0.4)
    save("key", room(at([(0, glass(81, 0.8, 0.3)), (0.09, glass(86, 0.9, 0.35)), (0.18, glass(90, 1, 0.4))], 1.3), 1.4, 0.35), 0.6)
    save("door", room(at([(0, breath(0.5, 100, 900, lambda q: np.sin(np.pi * q))), (0.1, glass(50, 0.8, 0.4, 0.4)), (0.3, glass(57, 0.9, 0.4, 0.4))], 1.2), 1.2, 0.3), 0.6)
    x = t(0.8)
    save("hit", room(tone(hz(62) * 2 ** (-2.2 * np.minimum(1, x / 0.5)), x) * env(x, 0.004, 0.22)
                     + breath(0.8, 200, 3500 - 3000 * np.minimum(1, x / 0.4), lambda q: np.exp(-q * 7)), 1.2, 0.35), 0.7)
    x = t(1.8)
    save("crack", room(at([(i * 0.045 + rng.uniform(0, 0.02), glass(rng.integers(74, 98), 0.4, 0.09, 1.6) * rng.uniform(0.2, 0.6)) for i in range(14)], 1.8)
                       + tone(hz(26) * (1 + np.exp(-x * 9)), x) * env(x, 0.004, 0.5) * 1.1, 2, 0.4), 0.85)
    chord = [(0, 50), (0.03, 62), (0.12, 66), (0.2, 69), (0.3, 74), (0.42, 78), (0.56, 81)]
    save("solve", room(at([(s, glass(n, 2.6, 1.1, 0.6) * 0.6) for s, n in chord], 3.2), 2.6, 0.45), 0.7)
    save("star", room(glass(86, 0.7, 0.3, 0.8), 1, 0.3), 0.4)
    save("tap", glass(69, 0.12, 0.03, 0.3), 0.25)
    save("page", room(breath(0.45, 500, 3800, lambda q: np.sin(np.pi * q) ** 2), 0.6, 0.2), 0.35)
    save("lit", room(glass(74, 0.5, 0.2, 0.3) + glass(78, 0.5, 0.2, 0.3) * 0.6, 0.9, 0.3), 0.35)


if __name__ == "__main__":
    main()
