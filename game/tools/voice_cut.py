"""Cuts the voice recordings into one sound for each line.

    python3 tools/voice_cut.py <folder>        (needs numpy and ffmpeg)

The folder holds lines.json from tools/voice.py, and in recordings/ each recording as <name>.mp3 with
its times: <name>.words.json or <name>.lines.json, a list of {"text", "start", "end"} for each word or
each line, or an object with that list under "words". A script recorded in parts has them as <name>a,
<name>b and so on. Every line is found by its words, and then cut in the longest pause next to it.
Lines called x.1 and x.2 become one sound, x. A recording of a single line needs no times.
"""

import difflib
import json
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

FOLDER = Path(sys.argv[1])
OUT = Path(__file__).parent.parent / "audio" / "voice"
RATE = 22050
STEP = RATE // 100
# Seconds kept before the first sound and after the last one, and between two voices in one line.
BEFORE, AFTER, JOIN = 0.05, 0.14, 0.22
# How loud speech is, and how much below that counts as a pause.
LOUD, PAUSE = -19.0, 30.0


def plain(text):
    return re.sub(r"[^a-z0-9 ]", "", re.sub(r"[-—]", " ", text.lower().replace("’", "'"))).split()


def times(path):
    """Every word that was said, bare, with when it starts and ends."""
    said = json.loads(path.read_text())
    said = said["words"] if isinstance(said, dict) else said
    return [(w, s["start"], s["end"]) for s in said for w in plain(s["text"])]


def places(lines, said):
    """When each line starts and ends, or None where too little of it was heard."""
    script = [(w, n) for n, line in enumerate(lines) for w in plain(line["text"])]
    same = difflib.SequenceMatcher(None, [w for w, _ in script], [w for w, _, _ in said], autojunk=False)
    heard = [[] for _ in lines]
    for block in same.get_matching_blocks():
        for i in range(block.size):
            heard[script[block.a + i][1]].append(said[block.b + i])
    return [
        (h[0][1], h[-1][1], h[-1][2]) if len(h) >= 0.7 * len(plain(line["text"])) else None
        for h, line in zip(heard, lines)
    ]


def alone(path, lines):
    """The same for a recording that holds one line and nothing else."""
    if len(lines) != 1:
        sys.exit(f"{path.name} has {len(lines)} lines and no times")
    loud = np.flatnonzero(sound(path)[1] > LOUD - PAUSE) / 100
    return [(loud[0], loud[-1], loud[-1])]


def sound(path):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
        check=True, capture_output=True,
    ).stdout
    a = np.frombuffer(raw, np.float32)
    level = 10 * np.log10((a[: len(a) // STEP * STEP].reshape(-1, STEP) ** 2).mean(1) + 1e-12)
    speech = level[level > level.max() - 35]
    loud = 10 * np.log10((10 ** (speech / 10)).mean())
    return a * 10 ** ((LOUD - loud) / 20), level + LOUD - loud


def pause(level, low, high, near):
    """The pause between two moments that is long and close to `near`: where it starts and ends,
    and how clearly it wins from the next best one."""
    a, b = max(0, int(low * 100)), min(len(level), int(high * 100) + 1)
    runs = []
    for i in range(a, b):
        if level[i] >= LOUD - PAUSE:
            continue
        # A click or a breath of a few hundredths doesn't end a pause.
        if runs and i - runs[-1][1] < 6:
            runs[-1][1] = i + 1
        else:
            runs.append([i, i + 1])
    if not runs:
        return near, near, 0
    found = sorted(
        ((i - since) / 100 - 0.35 * max(since / 100 - near, near - i / 100, 0), since / 100, i / 100)
        for since, i in runs
    )[::-1]
    return found[0][1], found[0][2], found[0][0] - (found[1][0] if len(found) > 1 else 0)


def cut(path, lines, at):
    """The sound of each line that was found, faded where it was cut."""
    a, level = sound(path)
    end = len(level) / 100
    here = [n for n in range(len(lines)) if at[n]]
    # The times can be off by half a second, so every cut goes where it is quiet.
    edges = [(0, pause(level, 0, at[here[0]][0] + 0.15, 0)[1])]
    for n, m in zip(here, here[1:]):
        first, last, over = at[m][0], at[n][1], at[n][2]
        stop, start, clear = pause(level, last - 0.2, min(first + 0.9, (first + at[m][2]) / 2), (over + first) / 2)
        if start - stop < 0.2 or clear < 0.1:
            print(f"look at {lines[m]['file']}: {start - stop:.2f} s of quiet before it, clear by {clear:.2f}")
        edges.append((stop, start))
    stop = pause(level, at[here[-1]][1], end, end)[0]
    edges.append((stop if stop > at[here[-1]][1] + 0.1 else end, end))
    out = {}
    for i, n in enumerate(here):
        s, e = max(0, edges[i][1] - BEFORE), min(end, edges[i + 1][0] + AFTER, edges[i + 1][1])
        if not 0.1 < (e - s) / len(plain(lines[n]["text"])) < 0.9:
            print(f"look at {lines[n]['file']}: {e - s:.2f} s for “{lines[n]['text']}”")
        piece = a[int(s * RATE) : int(e * RATE)].copy()
        k = RATE // 50
        piece[:k] *= np.linspace(0, 1, k)
        piece[-2 * k :] *= np.linspace(1, 0, 2 * k)
        out[lines[n]["file"]] = piece
    return out


def write(name, pieces):
    gap = np.zeros(int(JOIN * RATE), np.float32)
    whole = np.concatenate([p for piece in pieces for p in (gap, piece)][1:])
    # Softens what would clip and leaves the rest alone.
    top = 0.8
    over = np.abs(whole) > top
    whole[over] = np.sign(whole[over]) * (top + (0.98 - top) * np.tanh((np.abs(whole[over]) - top) / (0.98 - top)))
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-",
         "-c:a", "libvorbis", "-b:a", "28k", str(OUT / f"{name}.ogg")],
        input=whole.astype(np.float32).tobytes(), check=True,
    )
    return len(whole) / RATE


OUT.mkdir(parents=True, exist_ok=True)
found, missing = {}, []
for script in json.loads((FOLDER / "lines.json").read_text()):
    lines = script["lines"]
    for path in sorted((FOLDER / "recordings").glob("*.mp3")):
        if re.fullmatch(re.escape(script["name"]) + "[a-z]?", path.stem):
            said = next(path.parent.glob(f"{path.stem}.*.json"), None)
            found |= cut(path, lines, places(lines, times(said)) if said else alone(path, lines))
    missing += [line["file"] for line in lines if line["file"] not in found]

names = {}
for file in sorted(found):
    names.setdefault(re.sub(r"\.\d+$", "", file), []).append(found[file])
seconds = sum(write(name, pieces) for name, pieces in names.items())
size = sum((OUT / f"{name}.ogg").stat().st_size for name in names)
print(f"{len(found)} lines, {len(names)} sounds, {seconds:.0f} s, {size // 1024} KB")
if missing:
    print("not found:", ", ".join(missing))
