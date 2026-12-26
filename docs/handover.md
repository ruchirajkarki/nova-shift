# Hand-over, 26 December 2026

For whoever goes on with Nova Shift and knows nothing about it yet. Read `AGENTS.md` first, then this, and then the
parts of `docs/design.md` you need. Delete this file once everything under "Left to do" is done.

## Where it stands

- The whole game is in Godot 4.7.2 (`game/`): 50 rooms in ten chapters, four big bosses, two endings and free play.
- All 193 lines the game can say are recorded and in the app, with captions.
- The app is on the branch `builds`: `nova-shift.apk` (about 42 MB) and `nova-shift-small.apk` (about 30 MB, with the engine
  from `engine.yml`). Every push to `main` that touches `game/` makes a new build. The build number is the run number of the App
  workflow.
- Newest changes: a guardian's light is solid red where it looks now and dashed where it looks next, and voices finish while
  Nova moves (`Sound.say` takes over, `Sound.remark` waits for its turn and gets stale after four seconds).
- `old-web/` is the first version of the game, kept to look things up. Nothing uses it.

## Left to do, in this order

### 1. A playable guide for new players

The owner: there is no proper guide when somebody opens the game for the first time.

What a new player gets today: a story comic (skippable), then the first room with one line of help
(`Words.HOW` in `game/src/ui/words.gd`) that stays until he has moved a little. The hint button plays a clip of the way
(`demo.gd`, with a finger from `finger.gd`), and lights up after a minute without progress. "How to play" in the menu is
five lines of text (`panels.gd`). So nothing waits for the player to do a thing, and nothing explains the goal, the limited
folds, undo or the hint button.

What it should be:

- Playable, short and skippable. One thing at a time, showing where to put the thumb, and waiting until it is done.
- The goal, the limited folds, undo and the hint button are explained when they first matter. Each new dimension and power
  is taught when it first appears, not at the start.
- For the joystick, for tap to move and for the keyboard.
- Can be played again from the menu, and never shows again to someone who has finished it. Whoever has saved progress isn't
  put through it.
- Uses recorded lines where they fit. New lines go in with captions first. Then list them, one line each with who says it,
  for the owner to have recorded. The guide's voice is the one that says the `go-`, `tip-`, `how-` and `power-` lines.

`Finger` can already point at the stick, the ladder, the slider and the power button: see `point()` in `room_screen.gd`.

### 2. The first realistic chapter, with three qualities

The owner chose realistic places on 26 December and approved all five: desert ruins at sunset, snow with a frozen lake, a
pebble beach, a marble courtyard and an old forest. Different chapters have different places. Puzzles, moves, solver checks,
voices and saves stay as they are.

The plan for the chapters, five places in two lights each, so that every chapter looks new and each world has a home:

| World            | Chapters                                 | Place          | Light                                       |
| ---------------- | ---------------------------------------- | -------------- | ------------------------------------------- |
| 1, the Line      | 1 Ahead, 2 Hold still                    | Desert ruins   | late sun, then dusk with lamps              |
| 2, the Flat      | 3 Up, 4 Over                             | Old forest     | morning sun through leaves, then mist       |
| 3, the Deep      | 5 Off the page, 6 Around                 | Marble court   | noon, then evening with long column shadows |
| 4, the Open      | 7 Shapes, 8 Boxes                        | Pebble beach   | bright day, then a storm light              |
| 4, the Open      | 9 Between, 10 Everything                 | Snow and ice   | clear day, then night with a green sky      |

Begin with chapter 5, Off the page: the trial room, High and thin, is in it, and it has both a flat view and a deep one.

What exists is on the branch `trial/realistic-places`. Its `game/tools/places/README.md` says how to light a place and draw the
room in it. Blender lights the place once from the game's own camera. The game puts that picture back on its real shape and
draws the room, Nova and their shadows live in the same light. The environment variable `PLACE` picks one. It is a trial:

- Only High and thin, from its one resting view, has places. A room that turns (chapter 6 and some bosses) needs a picture for
  each of the four sides, or a real model. Flat rooms need a side view of their own.
- **It is far too slow.** On this machine, without a graphics card, at 1600 by 900 and medium quality, a frame took 386 to
  395 ms in a place and 86 ms in today's look. All five weigh the same. Most of it should be won back like this: 316,000
  triangles against 39,000, because the ground is a mesh of 480 by 270 points (try 120 by 68); a real shadow map (keep it for
  high); and the engine's own light in the stone and glass shaders, where today's shaders work out their light in one pass. The
  parts have not been timed one by one.
- In the forest the glass walls nearly disappear. Give glass a brighter edge there. Nova, the goal, the glass and the beams must
  be easy to see in every place. The new beams have not been tried in the places yet.
- Pictures and scripts are loaded from outside the project. For the app they have to become webp files under `game/art`.

Quality: `game/src/settings.gd` already has low, medium, high and automatic, and automatic comes down by itself when the game runs
slowly. Today they only change sharpness, smoothing, dust and the bumps in the stone. The owner wants very high, medium and low:
full detail on high, and low has to run smoothly on a weak phone.

Say how big the app gets before it goes far over 42 MB, and keep the small one under 30 MB. It is at the edge of that now, so the
places probably can't all be in it as they are.

Put this chapter in a build. If the measured time is clearly as good as today's look, go on. If not, wait until the owner has
tried it on a phone.

### 3. The other chapters

One after another, each pushed when it is done. New rooms or more places only after all 50 are in, and only after the owner
has heard the ideas.

### 4. Before a store

- A credits page in the game (see `docs/credits.md`).
- A new signing key that never comes near this repo. `game/android-test-key` is public.
- The owner still has to say whether the name stays. It is close to Nova Drift, a space shooter.

## How to build, test and take pictures

Godot 4.7.2 has to be on the path as `godot`. Without a screen, put `xvfb-run -a` in front and add
`--audio-driver Dummy --rendering-driver opengl3`.

    pnpm install && pnpm check:ci && pnpm typecheck && pnpm test    # the rules
    cd game
    godot --headless --import                                       # once, and after new files
    godot --headless --script tests/run.gd                          # the rules match, every room can be done
    godot --headless --script tests/hints.gd                        # a hint from anywhere, soon
    godot --headless res://tests/voices.tscn                        # every line is recorded, and none is cut off
    NOVA_TOUCH=1 godot --resolution 1600x720 res://tests/hands.tscn # the controls; also at 720x1600; needs a window
    godot --resolution 1600x720 res://tests/speed.tscn -- watcher   # time a change against main, on the same machine
    SHOTS=/tmp godot --resolution 1600x720 res://tests/shots.tscn -- a=room:watcher:way32

`tests/shots.gd` says how to ask for a picture. `way32` plays 32 acts of the room's own way first, through its stages. `PICTURE`
is 0, 1 or 2 for low, medium or high. Look at every changed room at both phone shapes.

A change goes on a branch with a pull request into `main`. `App` runs after the merge and takes about ten minutes.

## Voices

- `game/tools/voice.py` lists what everybody says, `voice_cut.py` cuts long recordings into lines, and `game/tools/voice/lines.json`
  is the script they were recorded from. The recordings themselves are not in the repo.
- One line should be recorded again. The screen says "You were in its light. The dashed lines show where it looks next." The
  recording still spoke of a faint beam, so it is cut after the first sentence. The guide says it, and the file is `caught-beam`.
- Never make lines again that exist: it costs the owner money.

## What nobody has checked on a phone

- How smoothly any build runs. The owner plays it on an Android phone and has not said yet.
- The new beams, and voices while moving. Both were tested on a computer without a graphics card or a loudspeaker.
- The small app with its own engine.
- The voices of the characters, by ear, apart from the storyteller and the guide, whom the owner likes.
- The places have only been seen as pictures.

## Known problems

- The default branch of the repo is `engine`, because it was pushed first. The owner has to change it to `main` under Settings,
  General, Default branch.
- `godot --headless` complains about leaked objects when a test ends. It did so before, and it is harmless.
