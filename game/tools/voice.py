"""Writes the script for the voices: every spoken line, who says it, and its file.

    python3 tools/voice.py <story lines file> <out folder>

The story comes from the list of story lines, the first hints from data/rooms.json, and the
rest of what the guide says from GUIDE below, which src/ui/words.gd shows as text. The same
lines go to lines.json, which tools/voice_cut.py uses to cut the recordings apart.
"""

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).parent.parent
STORY = Path(sys.argv[1])
OUT = Path(sys.argv[2])
MOST = 2800

VOICES = {
    "narrator": "Narrator: warm, calm, a little older. Tells a bedtime story to an adult, unhurried, with a small smile.",
    "guide": "Guide: a friend sitting beside you. Close, light and encouraging, never like an announcement.",
    "keeper": "The Keeper, also the Watcher and the Nest: very old, very low, slow and heavy. Not evil, only certain.",
    "king": "The Folded King: theatrical, vain, a little silly. Enjoys the sound of his own voice.",
    "builder": "The Builder, also the people of the Deep: an old maker, gentle and tired, kind underneath.",
    "flat": "The flat ones: prim, thin and quick, quite sure of themselves. A gossiping neighbour.",
    "nova": "Nova: small, young and curious. Says very little, softly.",
}
WHO = {
    "The Keeper": "keeper", "The Watcher": "keeper", "The Nest": "keeper", "The Folded King": "king",
    "The Builder": "builder", "The people of the Deep": "builder", "A deep one": "builder",
    "A round one": "builder", "The flat ones": "flat", "A flat one": "flat", "Nova": "nova",
}

GUIDE = {
    "go-0": "Go right.",
    "go-1": "Go left.",
    "go-2": "Walk to the far side.",
    "go-3": "Walk to the near side.",
    "go-4": "Go up through the layers.",
    "go-5": "Go down through the layers.",
    "go-6": "Wait here.",
    "power-1": "Hold time still, now.",
    "power-2": "Turn gravity over here.",
    "power-3": "Turn the room here.",
    "power-4": "Phase, so you are one layer thin.",
    "unfold-2": "Unfold into two dimensions, right here.",
    "unfold-3": "Unfold into three dimensions, right here.",
    "unfold-4": "Unfold into four dimensions, right here.",
    "fold-1": "Fold down to a line, right here.",
    "fold-2": "Fold down to two dimensions, right here.",
    "fold-3": "Fold down to three dimensions, right here.",
    "now-you": "Now you.",
    "no-way": "There is no way on from here. Undo a few steps, or start again.",
    "caught-void": "Down turned over with nothing there to land on. Watch the count, and the line that shows where you will land.",
    "caught-crushed": "The block pushed, and there was no room behind you.",
    "caught-light": "The light burned while you were in it.",
    "caught-ball": "The shape came through your layer. The rings show how big it will be there.",
    "caught-beam": "You were in its light. The dashed lines show where it looks next.",
    "caught-foe": "It caught up with you. It takes a step whenever you do.",
    "no-seen": "The light would be on you.",
    "no-drop": "There is nothing down there to land on.",
    "no-roof": "There is nothing up there to land on.",
    "no-power": "None left. Undo gives one back.",
    "no-shift": "No shifts left. Undo gives one back.",
    "no-room": "Something is in the way of being that big here.",
    "no-floor": "There would be nothing under your feet here.",
    "more-1": "Once more.",
    "more-2": "It cracked. Twice more.",
    "how-ahead-0": "The left and right arrows move you.",
    "how-ahead-1": "The joystick moves you, left and right.",
    "how-ahead-2": "Tap where you want to go.",
    "how-count-0": "Time moves one beat with each of your steps. The down arrow waits.",
    "how-count-1": "Time moves one beat with each of your steps. Pull the joystick down to wait.",
    "how-count-2": "Time moves one beat with each of your steps. Tap Nova to wait.",
    "how-hold-still-0": "Space holds time still for four of your steps.",
    "how-hold-still-1": "The round button holds time still for four of your steps.",
    "how-up-0": "Press two to unfold into two dimensions, or hold it to look first.",
    "how-up-1": "Swipe up the middle of the screen to unfold into two dimensions. Drag slowly to look first.",
    "how-thin-0": "Press one to fold down to a line, two to unfold again.",
    "how-thin-1": "Swipe down to fold to a line, up to unfold again.",
    "how-ceiling-0": "Space turns up and down over.",
    "how-ceiling-1": "The round button turns up and down over.",
    "how-tide-0": "Down turns over by itself here. The dots count your steps until it does.",
    "how-off-the-page-0": "Press three to step off the page. Then all four arrows move you. Drag to lean the view.",
    "how-off-the-page-1": "Swipe up to step off the page. Then the joystick goes all four ways.",
    "how-off-the-page-2": "Swipe up to step off the page. Then tap anywhere on the floor.",
    "how-turn-0": "In three dimensions, Space turns the room by a quarter. The dashed sheet shows what you would keep.",
    "how-turn-1": "In three dimensions, the round button turns the room by a quarter. The dashed sheet shows what you would keep.",
    "how-passing-0": "Press four. The room opens into all of its layers, one above the other.",
    "how-passing-1": "Swipe up. The room opens into all of its layers, one above the other.",
    "three-0": "There are three of you now. Press the up arrow until none of you has the ball in front.",
    "three-1": "There are three of you now. Push the joystick up until none of you has the ball in front.",
    "three-2": "There are three of you now. Tap a higher layer, until none of you has the ball in front.",
    "how-next-door-0": "One floor is enough: whoever stands on it holds up all three of you.",
    "how-one-layer-0": "One gap, and three of you. Fold back into three dimensions, and only the one in the middle is left.",
    "one-of-you": "One of the three of you has no room there.",
    "how-drifter-0": "Press four. The red mark on the stack is the layer it is in. Walk past while you are at the other end.",
    "how-drifter-1": "Swipe up into four dimensions. The red mark on the stack is the layer it is in. Walk past while you are at the other end.",
    "how-between-0": "Space makes you one layer thin, for as long as you stay in four dimensions.",
    "how-between-1": "The round button makes you one layer thin, for as long as you stay in four dimensions.",
    "tip-0": "Reach the green light. When there is no way through, change dimension: the same room has another way out.",
    "tip-1": "In one dimension you are thin enough for any gap. Pause holds time for four steps.",
    "tip-2": "In two dimensions you can climb. Flip turns up and down over.",
    "tip-3": "In three dimensions you can walk around things. Turn swings the room by a quarter.",
    "tip-4": "In four dimensions you can slip past walls. Phase makes you one layer thin.",
    "guide-light": "The green light is the way out. Walk into it.",
    "guide-undo": "A shift uses up one of these. Undo takes back your last step, and gives the shift back. Try it.",
    "guide-done": "That is all you need for now. Whenever something new comes, I will be there to show you.",
    "stuck": "Would you like a hint? The button at the top is lit.",
    "sideways": "Turn your phone on its side for a closer look.",
}


def spoken(text):
    for a, b in {"1D": "one dimension", "2D": "two dimensions", "3D": "three dimensions", "4D": "four dimensions"}.items():
        text = text.replace(a, b)
    return text


def story():
    """Each line in the parts that one voice says: [(file, voice, words)]."""
    out = []
    for part in STORY.read_text().split("File: ")[1:]:
        name = part.split(".mp3")[0]
        voice = re.search(r"Voice: (.*)", part)[1]
        text = re.search(r"Text: (.*)", part)[1].strip()
        others = [WHO[w.split(" (")[0].strip()] for w in re.split(r", then ", re.sub(r"^Narrator(, and )?| for the words in quotes$", "", voice)) if w]
        pieces, quote = [], 0
        for bit in re.split(r"(“[^”]*”)", text):
            words = bit.strip()
            # “It said” is for the eye. Spoken, the change of voice says it already.
            if not re.search(r"\w", words) or words in ("it said.", "he said,"):
                continue
            if words.startswith("“"):
                who = others[min(quote, len(others) - 1)]
                # “Hello,” said one, “there.” is one voice twice. Two people take turns.
                if name == "flat-3":
                    who = "flat" if quote < 2 else "nova"
                quote += 1
                pieces.append((who, words.strip("“”")))
            else:
                pieces.append(("narrator", words))
        for i, (who, words) in enumerate(pieces):
            out.append((name if len(pieces) == 1 else f"{name}.{i + 1}", who, words))
    return out


rooms = json.loads((HERE / "data/rooms.json").read_text())["rooms"]
lines = story()
lines += [(key, "guide", text) for key, text in GUIDE.items()]
lines += [(f"nudge-{r['id']}", "guide", spoken(r["nudge"])) for r in rooms]

takes = []
for voice in VOICES:
    now, size = [], 0
    for line in [l for l in lines if l[1] == voice]:
        if size + len(line[2]) > MOST:
            takes.append((voice, now))
            now, size = [], 0
        now.append(line)
        size += len(line[2])
    takes.append((voice, now))

text = [
    "Nova Shift: everything to record",
    "",
    "%d lines in %d recordings, about %d characters." % (len(lines), len(takes), sum(len(l[2]) for l in lines)),
    "Each recording is one voice. Send the words between the two rulers as they stand, blank lines too:",
    "the blank line is the pause where the recording is cut. The list under it names each line's file, in order.",
    "Save each recording as <name>.mp3 and its word times as <name>.json in this folder.",
    "",
    "Voices",
]
text += [f"- {about}" for about in VOICES.values()]
data = []
count = {}
for voice, take in takes:
    count[voice] = count.get(voice, 0) + 1
    name = f"{voice}-{count[voice]}"
    data.append({"name": name, "voice": voice, "lines": [{"file": f, "text": t} for f, _, t in take]})
    text += ["", "", f"== {name}: {len(take)} lines, {sum(len(l[2]) for l in take)} characters ==", "-" * 60]
    text.append("\n\n".join(l[2] for l in take))
    text += ["-" * 60, "Files: " + ", ".join(l[0] for l in take)]
OUT.mkdir(parents=True, exist_ok=True)
(OUT / "to-record.txt").write_text("\n".join(text) + "\n")
(OUT / "lines.json").write_text(json.dumps(data, ensure_ascii=False, indent=1))
print(text[2])
for d in data:
    print(d["name"], len(d["lines"]), sum(len(l["text"]) for l in d["lines"]))
