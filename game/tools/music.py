"""The music of Nova Shift, made from the notes below. Written for this game, no recordings.

One tune for the whole game, in layers that all run together. A change of dimension only
changes how much of each you hear: one note on the Line, the melody in the Flat, chords
and bass in the Deep, and in the Open the tune and a copy of itself, a little apart.
Every layer is a loop of 16 bars whose tail wraps round to its start.

    python3 tools/music.py        writes audio/music/*.ogg (needs numpy and ffmpeg)
"""

import pathlib
import subprocess
import wave

import numpy as np

RATE = 44100
BPM = 69
BEAT = 60 / BPM
BARS = 16
LONG = round(BARS * 4 * BEAT * RATE)
OUT = pathlib.Path(__file__).parent.parent / "audio" / "music"
rng = np.random.default_rng(69)

SCALE = [0, 2, 4, 5, 7, 9, 11]


def midi(degree):
    """Step 0 is D4, seven steps to an octave."""
    octave, step = divmod(degree, 7)
    return 62 + octave * 12 + SCALE[step]


def hertz(note):
    return 440 * 2 ** ((note - 69) / 12)


# The melody, bar by bar: (step of the scale, beats).
TUNE = [
    [(0, 2), (4, 2)], [(5, 1), (4, 1), (2, 2)], [(1, 2), (2, 1), (4, 1)], [(0, 4)],
    [(0, 2), (4, 2)], [(5, 1), (7, 1), (6, 2)], [(4, 2), (2, 1), (1, 1)], [(1, 4)],
    [(2, 2), (5, 2)], [(4, 1), (3, 1), (2, 2)], [(3, 2), (5, 1), (7, 1)], [(6, 4)],
    [(7, 2), (5, 2)], [(4, 1), (2, 1), (1, 2)], [(3, 1), (2, 1), (1, 1), (-1, 1)], [(0, 4)],
]
# One chord a bar, from the bass up.
CHORDS = [
    [0, 4, 8, 9], [-2, 2, 5, 7], [-3, 1, 4, 7], [0, 4, 7, 9],
    [0, 4, 8, 9], [-4, 2, 5, 7], [-5, 2, 4, 7], [-3, 1, 5, 8],
    [-2, 2, 5, 8], [-5, 2, 4, 7], [-4, 2, 5, 7], [-3, 1, 4, 8],
    [-2, 2, 5, 7], [-5, 0, 4, 9], [-6, 1, 3, 5], [0, 4, 7, 9],
]


def envelope(n, attack, decay, sustain, held, release):
    t = np.arange(n) / RATE
    up = np.clip(t / attack, 0, 1)
    body = up * (sustain + (1 - sustain) * np.exp(-np.clip(t - attack, 0, None) / (decay / 3)))
    return body * np.exp(-np.clip(t - held, 0, None) / (release / 4))


def fm(f, held, ratio, index, attack, decay, sustain, release, fade, detune=0.0, sway=0.0):
    """A sine bent by another: a bell when the bend dies fast, a voice when it stays."""
    n = int((held + release * 1.6) * RATE)
    t = np.arange(n) / RATE
    f = f * 2 ** (detune / 1200)
    phase = 2 * np.pi * f * t
    if sway:
        phase = phase + sway * np.sin(2 * np.pi * 4.6 * t) * np.clip((t - 0.25) / 0.5, 0, 1)
    bend = index * (0.12 + 0.88 * np.exp(-t / fade))
    tone = np.sin(phase + bend * np.sin(phase * ratio))
    # A little air: the second overtone, soft and short.
    tone += 0.12 * np.sin(phase * 2) * np.exp(-t / 0.5)
    return tone * envelope(n, attack, decay, sustain, held, release)


def saws(f, held, attack, release, top):
    """Three soft saws a hair apart, built from sums so nothing folds back."""
    n = int((held + release * 1.4) * RATE)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    for cents, side in ((-9, 0.8), (0, 1.0), (8, 0.8)):
        base = f * 2 ** (cents / 1200)
        start = rng.random() * 6.28
        k = 1
        while base * k < 6000 and k < 40:
            # The filter: everything above `top` falls away.
            cut = 1 / (1 + (base * k / top) ** 4) ** 0.5
            out += side * np.sin(2 * np.pi * base * k * t + start * k) / k * cut
            k += 1
    return out / 3 * envelope(n, attack, 1.0, 0.75, held, release)


class Layer:
    def __init__(self):
        self.data = np.zeros((LONG, 2))

    def add(self, sound, at, volume=1.0, pan=0.0):
        """Lays a sound down. What runs over the end comes round to the start."""
        start = int(at * RATE) % LONG
        left = np.cos((pan + 1) * np.pi / 4) * volume * 1.414
        right = np.sin((pan + 1) * np.pi / 4) * volume * 1.414
        i = 0
        while i < len(sound):
            part = min(len(sound) - i, LONG - start)
            self.data[start : start + part, 0] += sound[i : i + part] * left
            self.data[start : start + part, 1] += sound[i : i + part] * right
            i += part
            start = 0


def hall(data, amount, seconds=4.6, bright=3800):
    """A big quiet room. The loop is a circle, so its echoes go round with it."""
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    out = np.zeros_like(data)
    freq = np.fft.rfftfreq(LONG, 1 / RATE)
    for side in (0, 1):
        noise = rng.standard_normal(n) * np.exp(-t * 6.9 / seconds)
        noise *= np.clip(t / 0.03, 0, 1)
        noise = np.concatenate([np.zeros(int(0.028 * RATE)), noise])
        room = np.zeros(LONG)
        room[: len(noise)] = noise
        shape = np.fft.rfft(room) / np.sqrt(np.sum(room**2))
        # Highs die first, and the very lowest never get in.
        shape *= 1 / (1 + (freq / bright) ** 2) * (freq**2 / (freq**2 + 140**2))
        mixed = data[:, side] * 0.8 + data[:, 1 - side] * 0.2
        out[:, side] = np.fft.irfft(np.fft.rfft(mixed) * shape, LONG)
    return data + out * amount


def pingpong(data, delay, feedback, wet, times=6):
    out = data.copy()
    gain = wet
    for i in range(1, times + 1):
        shift = round(delay * i * RATE)
        moved = np.roll(data.mean(axis=1), shift) * gain
        out[:, i % 2] += moved * 1.2
        out[:, 1 - i % 2] += moved * 0.35
        gain *= feedback
    return out


def bars():
    for bar in range(BARS):
        yield bar, bar * 4 * BEAT


def touch(low=0.5, spread=0.16):
    return low + rng.random() * spread


def note():
    layer = Layer()
    root = hertz(midi(0))
    for bar, at in bars():
        when = 0
        for _, beats in TUNE[bar]:
            bell = fm(root, beats * BEAT, 2, 0.9, 0.012, 1.7, 0.05, 2.4, 0.45)
            layer.add(bell, at + when * BEAT, touch() * (0.75 if when else 1))
            when += beats
        if bar % 2:
            low = fm(root / 2, 2 * BEAT, 2, 0.8, 0.02, 2.0, 0.05, 2.6, 0.5)
            layer.add(low, at + 2 * BEAT, 0.3)
    return hall(layer.data, 0.5)


def lead(turn=False):
    layer = Layer()
    for bar, at in bars():
        when = 0
        for degree, beats in TUNE[bar]:
            step = 7 - degree if turn else degree
            tone = fm(
                hertz(midi(step)), beats * BEAT * 0.92, 1, 1.7, 0.045, 0.9, 0.34, 1.7, 0.6, sway=0.05
            )
            layer.add(tone, at + when * BEAT + rng.random() * 0.012, touch())
            when += beats
    return hall(layer.data, 0.42)


def echo(close=False):
    layer = Layer()
    for bar, at in bars():
        when = 0
        for degree, beats in TUNE[bar]:
            step = degree + 2 if close else degree
            late = 0 if close else 1.5 * BEAT
            for pan, detune in ((-0.7, 9), (0.7, -7)):
                tone = fm(
                    hertz(midi(step)), beats * BEAT, 1.5, 0.8, 0.2, 1.0, 0.32, 2.6, 0.7, detune, 0.12
                )
                layer.add(tone, at + when * BEAT + late, touch() * 0.42, pan)
            when += beats
    return hall(layer.data, 0.7)


def pads():
    layer = Layer()
    for bar, at in bars():
        for i, degree in enumerate(CHORDS[bar][1:]):
            tone = saws(hertz(midi(degree)), 4.1 * BEAT, 1.2, 2.6, 900)
            layer.add(tone, at, 0.3, (i - 1) * 0.45)
    return hall(layer.data, 0.5)


def lows():
    layer = Layer()
    for bar, at in bars():
        f = hertz(midi(CHORDS[bar][0]) - 12)
        n = int(5.4 * BEAT * RATE)
        t = np.arange(n) / RATE
        tone = np.sin(2 * np.pi * f * t) + 0.16 * np.sin(6 * np.pi * f * t) * np.exp(-t * 2)
        # A phone's speaker can't play this low, so a quiet octave above carries it.
        tone += 0.3 * np.sin(4 * np.pi * f * t)
        layer.add(tone * envelope(n, 0.05, 1.4, 0.5, 3 * BEAT, 1.4), at, 0.62)
    return hall(layer.data, 0.12)


def rain():
    layer = Layer()
    for bar, at in bars():
        busy = (bar // 4) % 2 == 1
        chord = CHORDS[bar]
        for i in range(8):
            if rng.random() < (0.22 if busy else 0.62):
                continue
            degree = chord[1 + (i * 3) % 3 if busy else 1 + i % 3] + 7
            f = hertz(midi(degree))
            n = int(0.7 * RATE)
            t = np.arange(n) / RATE
            drop = np.sin(2 * np.pi * f * t) * np.exp(-t * 7.5) * np.clip(t / 0.004, 0, 1)
            drop += 0.2 * np.sin(2 * np.pi * f * 3.01 * t) * np.exp(-t * 22)
            layer.add(drop, at + i * BEAT / 2, 0.22 + rng.random() * 0.18, rng.random() - 0.5)
    return hall(pingpong(layer.data, 0.75 * BEAT, 0.4, 0.4), 0.45)


def stern():
    """A guardian's pulse: one low note over and over, and a cold fifth that leans on it."""
    layer = Layer()
    for bar, at in bars():
        for i in range(4):
            f = hertz(38 + (1 if i == 3 else 0))
            n = int(0.55 * RATE)
            t = np.arange(n) / RATE
            knock = np.zeros(n)
            for k in range(1, 14):
                knock += np.sin(2 * np.pi * f * k * t) / k * np.exp(-t * (5 + k * 2.4))
            layer.add(knock * np.clip(t / 0.006, 0, 1), at + i * BEAT, 0.9 if i == 0 else 0.55)
        for step, pan in ((26 + 12, -0.5), (33 + 12, 0.5)):
            drone = saws(hertz(step), 4 * BEAT, 0.9, 1.6, 320)
            layer.add(drone, at, 0.22, pan)
    return hall(layer.data, 0.3, 3.2, 2200)


LAYERS = {
    "note": (note, 0.62),
    "lead": (lead, 0.62),
    "lead-over": (lambda: lead(True), 0.62),
    "echo": (echo, 0.5),
    "echo-close": (lambda: echo(True), 0.5),
    "pads": (pads, 0.5),
    "lows": (lows, 0.6),
    "rain": (rain, 0.45),
    "stern": (stern, 0.6),
}


def save(name, data, peak, bits="64k"):
    OUT.mkdir(parents=True, exist_ok=True)
    data = data / np.max(np.abs(data)) * peak
    temp = OUT / f"{name}.wav"
    with wave.open(str(temp), "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((data * 32767).astype("<i2").tobytes())
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", str(temp), "-c:a", "libvorbis",
         "-b:a", bits, "-map_metadata", "-1", str(OUT / f"{name}.ogg")],
        check=True,
    )
    temp.unlink()


if __name__ == "__main__":
    for name, (make, peak) in LAYERS.items():
        sound = make()
        rms = np.sqrt(np.mean(sound**2)) / np.max(np.abs(sound)) * peak
        save(name, sound, peak)
        print(f"{name:11} {20 * np.log10(rms):6.1f} dB")
