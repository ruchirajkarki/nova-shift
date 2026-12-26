# Hand-over, 26 December 2026

For whoever goes on with Flatborn and knows nothing about it yet. Read `AGENTS.md` first, then this, and then the
parts of `docs/design.md` you need. Delete this file once everything under "Left to do" is done.

## Where it stands

- The game is called Flatborn since 26 December 2026, and its hero is still Nova. Before, it was Nova Shift: the repo and the
  test page on Khelghar still say so, and the app is on `builds` under both names. The app's id changed with the name, to
  `np.info.ruchirajkarki.flatborn`, so it installs beside the old one and starts from the beginning.
- The whole game is in Godot 4.7.2 (`game/`): 60 rooms in ten chapters, four big bosses, two endings and free play.
- All 216 lines the game can say are recorded and in the app, with captions.
- The app is on the branch `builds`: `flatborn.apk` (about 46 MB) and `flatborn-small.apk` (about 34 MB, with the engine
  from `engine.yml`). Every push to `main` that touches `game/` makes a new build. The build number is the run number of the App
  workflow.
- Free play opens after the last boss (`FREE_AFTER` in `rules/src/free.ts`), as the owner chose. Until build 8 it was the first
  one. Who had it open there finds it closed until the Builder is done; the lights and people found stay in the save.
- Extra hints cost coins, and an ad gives coins, as the owner chose. The first hint in a room is free. All the numbers are at the
  top of `game/src/ui/coins.gd`; only a hint that was shown is paid for. Where there are no ads, as in the browser version, hints
  stay free. `NOVA_ADS=earned`, `closed` or `none` pretends to have ads on a computer.
- The ads are Google's (AdMob, Next-Gen SDK), one kind only: the player asks for it and gets coins. `game/src/ads.gd` talks to
  `game/addons/nova_ads/NovaAds.java`, and `plugin.gd` beside that puts Google's kit into the export. Nothing of Google's runs
  until the coins page is opened. That needs Godot's Gradle build, which the App workflow sets up in `game/android/`.
- Godot ends the game when Android opens its window again after a change of the letter size, the SIM card or the like.
  `game/addons/nova_ads/window.patch` changes Godot's Android project so that it stays open, or starts itself again.
- The ad places in `game/project.godot` under `[ads]` are Google's own test ads. The real ones go beside them as `app.store` and
  `rewarded.store`, which only an export with the feature `store` reads. A build for testing must never ask for a real ad: Google
  can close the account for it.
- Every player is treated as a child (`ads/for_children`): ads for everyone, nothing personal, no advertising id. Ads pay less that
  way. It stays until the owner says whom the game is for.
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

### 3. The other chapters: done

The owner approved five places on 26 December. Each has two lights, so that every chapter looks new and each world has a home.
Puzzles, moves, solver checks, voices and saves are as they were. The map and the pictures of the story show the same places.

| World       | Chapters                 | Place        | Light                                      | How it is made |
| ----------- | ------------------------ | ------------ | ------------------------------------------ | -------------- |
| 1, the Line | 1 Ahead, 2 Hold still    | Desert ruins | late sun, then dusk                        | photograph     |
| 2, the Flat | 3 Up, 4 Over             | Old forest   | morning sun through leaves, then mist      | photograph     |
| 3, the Deep | 5 Off the page, 6 Around | Marble court | noon, then evening with lanterns           | built          |
| 4, the Open | 7 Shapes, 8 Boxes        | Pebble beach | bright day, then a storm light             | photograph     |
| 4, the Open | 9 Between, 10 Everything | Snow and ice | clear day, then night with northern lights | photograph     |

Free play is in the snow at night. Milliseconds for a frame, on this machine without a graphics card, at 1600 by 900, against the
look before the places (first run at medium, except The closed box):

| Room                    | Medium, before | Medium, now | Low, before | Low, now |
| ----------------------- | -------------- | ----------- | ----------- | -------- |
| Ahead                   | 60             | 51          |             |          |
| There is an up          | 75             | 64          | 41          | 34       |
| The lamp that faces you | 119            | 109         | 52          | 57       |
| The floor next door     | 77             | 66          |             |          |
| Between                 | 94             | 82          |             |          |
| The closed box          | 117            | 92          | 49          | 47       |

The two apps are expected at about 44 and 32 MB. The small one is over the 30 MB that can be sent in a chat; the skins of the
figures were packed tighter to win back most of a megabyte.

The owner then asked for ten more rooms, one for each chapter, each around one idea: a key that moves on (`key-runs`), a stone
that carries him (`push`), two holes at two heights (`windows`), floor and ceiling that take turns (`forgetful`), two slits at
two depths and heights (`two-blades`), a lamp that never looks one way (`lighthouse`), a hill to walk over in another layer
(`hill`), a block that shoves him through the layers (`pushed`), a bridge for wide feet (`wide-and-thin`) and a tide with floor
and ceiling in different layers (`seam`). More rooms or places come only after the owner has heard the ideas.

### 4D in rows

The owner found 4D no fun, because the shift can't be followed: going into 4D changed next to nothing on screen, and the other
layers were hidden until one tried them. Now a room marked `rows` in `rules/src/rooms/open.ts` lies open in 4D. Every layer is a
row, one above the other (`Show.rise`), and he stands in all three layers he fills (`NovaFigure.Other`). The rules are the same.
All 22 rooms with 4D are laid out for it: most are three deep, with five or six layers.

- `Slabs` is there once for each layer (`_row`). Anything else that hangs in a layer is moved by `Show.rise(layer)`.
- A room where he can't go into 4D himself, but things move through the layers (`pushed`), lies open all the time.
- `part` in a stage crops what is shown to a cutaway (the Builder's last stage). Under a ceiling the rows stand further apart.
- Free play opens only as a strip round him, five rows of it (`Show._cut_strip`), built the first time it is needed.
- Lay a room out so that no layer is free from end to end, or he walks it in 3D. `pnpm par <id>` says whether 4D is needed.
- `tests/film.tscn` takes a strip of pictures of one act.

A picture of rooms in 4D, in milliseconds on a computer without a graphics card, 720 by 1600, against the heaviest room before
(The Watcher): The Builder's last stage 40 against 37 at low, 85 against 73 at medium and 95 against 83 at high. The Sieve 33, 64
and 71. Free play in 4D takes 60, 117 and 133, where in 3D it takes 44 at low and 91 at medium.

### 4. Before a store

- A credits page in the game (see `docs/credits.md`).
- For the ads: an AdMob account of the owner's own, its app and ad place under `[ads]`, Google's consent message set up there, a
  privacy policy, and Google Play's forms on data, ads and the age of the players.
- A new signing key that never comes near this repo. `game/android-test-key` is public.

## The stone, the walls and the balls (26 December)

The owner asked for better walls, platform bricks and balls. `game/tools/sculpt/stones.py` now makes a pair of pictures for each
kind of stone, straight from numpy, on nine shapes that all kinds share. `Look.KITS` and `Look.place(...).laid(...)` say which
place gets which, and what lies in the joints. `Masonry` darkens each stone towards the ones beside it. The ball's vein and glow
are in `real_ball.gdshader`, and its shadow on the floor in `shades.gdshader`.

- **Speed**, on this kind of machine without a graphics card, at 1600 by 720: the same or up to a tenth less time for a frame
  than before, at low, medium and high, because a stone has a quarter of the pieces. The pictures make up for them, so
  after a change to `cuts` or `CUTS` make the shapes and all four kinds again.
- **Size:** about 0.75 MB more. **Start:** the same.
- **Not checked:** a real phone.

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

A change goes on a branch with a pull request into `main`. A branch called `try/…` gets an app built without publishing it. `App` runs after the merge and takes about ten minutes.

## Voices

- `game/tools/voice.py` lists what everybody says, `voice_cut.py` cuts long recordings into lines, and `game/tools/voice/lines.json`
  is the script they were recorded from. The recordings themselves are not in the repo.
- Never make lines again that exist: it costs the owner money.

## What nobody has checked on a phone

- How smoothly any build runs. The owner plays it on an Android phone and has not said yet.
- The new beams, and voices while moving. Both were tested on a computer without a graphics card or a loudspeaker.
- The small app with its own engine.
- The ads. A real phone has not shown one yet.
- The voices of the characters, by ear, apart from the storyteller and the guide, whom the owner likes.
- The real places. They were only timed on a computer without a graphics card.

## Known problems

- The default branch of the repo is `engine`, because it was pushed first. The owner has to change it to `main` under Settings,
  General, Default branch.
- `godot --headless` complains about leaked objects when a test ends. It did so before, and it is harmless.
