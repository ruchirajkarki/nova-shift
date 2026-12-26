# Hand-over, 26 December 2026

For whoever goes on with Nova Shift and knows nothing about it yet. Read `AGENTS.md` first, then this, and then the
parts of `docs/design.md` you need. Delete this file once everything under "Left to do" is done.

## Where it stands

- The whole game is in Godot 4.7.2 (`game/`): 50 rooms in ten chapters, four big bosses, two endings and free play.
- All 196 lines the game can say are recorded and in the app, with captions.
- The app is on the branch `builds`: `nova-shift.apk` (about 42 MB) and `nova-shift-small.apk` (about 30 MB, with the engine
  from `engine.yml`). Every push to `main` that touches `game/` makes a new build. The build number is the run number of the App
  workflow.
- Newest changes: a guardian's light is solid red where it looks now and dashed where it looks next, and voices finish while
  Nova moves (`Sound.say` takes over, `Sound.remark` waits for its turn and gets stale after four seconds).
- `old-web/` is the first version of the game, kept to look things up. Nothing uses it.

## Left to do, in this order

### 1. The guide for new players: done

See "Onboarding" in `docs/design.md`. All of its lines are recorded.

### 2. The first realistic chapter: done

Chapter 5, Off the page, and the menu stand in the marble court. `game/tools/places/README.md` says how a place is made and
what the game gets from it.

A frame takes about as long as in the old look, on this machine without a graphics card, at 1600 by 900: 109 ms against 116 in
High and thin and 93 against 88 in The slit at medium. In The slit it is 45 against 40 at low and 103 against 93 at high. The trial
on the branch `trial/realistic-places` took more than four times as long. What made the difference:

- All the light of a place is worked out beforehand, so the ground needs two looks at a picture and no sums.
- What is outside the picture, or between the room and the camera, isn't drawn. Neither is the sky when one looks down: even
  behind the ground it took 13 ms.
- Whole walls have a shader of their own that never throws a point away (`real_stone`). `real_stone_cut` takes over while a room
  folds. That made every room in the game lighter.
- Pictures are looked up in one size, not blended between two (`use_nearest_mipmap_filter`).

A place adds less than 1 MB to the app. High has polished floors that mirror the place, low has no mirrors.

### 3. The other chapters

The owner chose realistic places on 26 December and approved all five: desert ruins at sunset, snow with a frozen lake, a
pebble beach, a marble courtyard and an old forest. Different chapters have different places. Puzzles, moves, solver checks,
voices and saves stay as they are.

Five places in two lights each, so that every chapter looks new and each world has a home:

| World       | Chapters                 | Place        | Light                                       |
| ----------- | ------------------------ | ------------ | ------------------------------------------- |
| 1, the Line | 1 Ahead, 2 Hold still    | Desert ruins | late sun, then dusk with lamps              |
| 2, the Flat | 3 Up, 4 Over             | Old forest   | morning sun through leaves, then mist       |
| 3, the Deep | 5 Off the page, 6 Around | Marble court | noon, then evening with long column shadows |
| 4, the Open | 7 Shapes, 8 Boxes        | Pebble beach | bright day, then a storm light              |
| 4, the Open | 9 Between, 10 Everything | Snow and ice | clear day, then night with a green sky      |

- The pictures the owner approved are the measure. They are drawn by the scripts on `trial/realistic-places`, whose shapes and
  materials can be taken over.
- The sun's side is the constant `KEY`, in `real.gdshaderinc`, `shades.gdshader` and `kit.py`. A place with another sun needs it to
  be a value of the place.
- Rooms with holes in the floor stand on nothing in a place whose ground is at 0. Their ground has to lie lower.
- Nova, the way out, glass and beams must be easy to see in every place. Keep the picture for mirrors (`-around`) as dark as the
  court's, or crystals turn white.

One after another, each pushed when it is done. New rooms or more places only after all 50 are in, and only after the owner
has heard the ideas. Say how big the app gets before it goes far over 42 MB, and keep the small one under 30 MB.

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
    godot --headless res://tests/guide.tscn                         # a new player gets through the guide
    NOVA_TOUCH=1 godot --resolution 800x360 res://tests/hands.tscn  # the controls; also at 360x800; needs a window
    godot --resolution 1600x720 res://tests/speed.tscn -- watcher   # time a change against main, on the same machine
    SHOTS=/tmp godot --resolution 1600x720 res://tests/shots.tscn -- a=room:watcher:way32

`tests/shots.gd` says how to ask for a picture. `way32` plays 32 acts of the room's own way first, through its stages. `PICTURE`
is 0, 1 or 2 for low, medium or high. Look at every changed room at both phone shapes.

A change goes on a branch with a pull request into `main`. `App` runs after the merge and takes about ten minutes.

## Voices

- `game/tools/voice.py` lists what everybody says, `voice_cut.py` cuts long recordings into lines, and `game/tools/voice/lines.json`
  is the script they were recorded from. The recordings themselves are not in the repo.
- Never make lines again that exist: it costs the owner money.

## What nobody has checked on a phone

- How smoothly any build runs. The owner plays it on an Android phone and has not said yet.
- The new beams, and voices while moving. Both were tested on a computer without a graphics card or a loudspeaker.
- The small app with its own engine.
- The voices of the characters, by ear, apart from the storyteller and the guide, whom the owner likes.
- The marble court. It was only timed on a computer without a graphics card.

## Known problems

- The default branch of the repo is `engine`, because it was pushed first. The owner has to change it to `main` under Settings,
  General, Default branch.
- `godot --headless` complains about leaked objects when a test ends. It did so before, and it is harmless.
