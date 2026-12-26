# Nova Shift: game design document

> Parts below that speak of "the site", rooms with friends or coins were written while the game lived on Khelghar.

> Status: all 60 rooms, four guardians, two endings and free play are in, as an Android app. The game began on the website
> Khelghar and got this repo on 26 December 2026.

From design talks with the owner on 25 and 26 December 2026.

**How to read this.** Every section is marked:

- **[Decided]** The owner said it or agreed to it.
- **[Proposed]** A design suggestion the owner hasn't confirmed. Ask before building on it.

A line with its own mark goes by that mark.

## What is built

The first playable part, from 26 December 2026. The rest of this document is the whole design, so check here before
assuming something exists.

| World    | Rooms                                                                                                                                                                                                                                                                                                                      | Guardians                                                                                     |
| -------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| The Line | Ahead, Count with it, Right behind it, There and back, The key that kept going, Hold still, Two lamps, A gap in time, A push from behind                                                                                                                                                                                   | The Follower (small), The Blinker (small), The Keeper of the Line (big)                       |
| The Flat | There is an up, Thinner than a door, A line has no down, The pocket, Two windows, The other floor, Two floors, When down changes its mind, The floor that forgets                                                                                                                                                          | The Hedge (small), The Press (small), The Folded King (big)                                   |
| The Deep | Off the page, The slit, What the page hides, High and thin, Two blades, The room turns, One for each way, The lamp that faces you, The lighthouse                                                                                                                                                                          | The Locksmith (small), The Weathervane (small), The Watcher (big)                             |
| The Open | Something passing through, The floor next door, Two of them, One layer thick, A hill in another layer, The closed box, A key in a jar, The box with a door, From box to box, Pushed next door, Between, Thin, and again, The gap that wanders, Carried, Wide and thin, One of each, Upside out, Hold it, turn it, The seam | The Drifter (small), The Nest (small), The Sieve (small), The Echo (small), The Builder (big) |

Also in: the main menu, a pause menu, settings and how to play, all four powers, peeking, undo, stars, hints that light up when you are stuck, a story line before every room,
four comic scenes, the scrolling map, the music and the sound effects, saving to the account.

Not in yet: co-op, bonus rooms in 5D and up, generated levels, and coins for hints.

**Where the build had to choose** (all still open to the owner, see section 11):

- **The body rule (4.2) is in,** because the rooms depend on it.
- **Pause holds four steps,** not three. With three the Keeper left no room for a mistake.
- **A power belongs to its dimension.** Phase lasts until Nova leaves 4D.
- **Gates never shut on Nova.** Only a guardian's light or a moving ball can catch him. That puts him back at the start of the
  stage with every shift and power back, so nobody can get stuck.
- **Moves for a star** are the best there is plus 15 percent. The third star counts shifts and powers together.
- **Q and E** go through the layers. The down arrow, or the stick pulled down, waits a beat.
- **The main menu comes first,** also the first time. Behind it Nova walks through all four dimensions and back
  (`rules/src/menu.ts`), with the whole tune playing. Asked for by the owner on 26 December 2026.
- **On the Line the one note has the tune's rhythm,** so the first rooms don't sound as if the music were missing.
- **On a phone, playing means full screen.** The picture starts at medium and drops to fewer pixels by itself when it runs
  slower than about 45 a second. The settings can fix it at one level.
- **Something outside the slice** is hidden, except the way out and the keys, which leave a faint mark.

### Code map

The game is the Godot app below. The lower rows of this table are the first web version, kept whole in `old-web/`.

| Part                                          | What it does                                                                                  |
| --------------------------------------------- | --------------------------------------------------------------------------------------------- |
| `rules/src/room.ts`                           | What a room is made of, and how the short form in `levels.ts` is filled in                    |
| `.../rules.ts`                                | One act in, the next state out: steps, shifts, powers, beats, what catches him                |
| `.../solver.ts`                               | The best way through (`solveRoom`), and every place he can get to (`survey`)                  |
| `.../levels.ts`                               | The rooms and their stories. `pnpm par` prints what the solver finds                          |
| `.../play.ts`                                 | Stars, hints, the save                                                                        |
| `old-web/page/web-version/show.ts`            | What is drawn right now, easing towards what the rules say                                    |
| `.../room-scene.tsx`                          | The canvas. `slabs.ts`, `things.ts`, `nova-body.ts`, `space.ts` and `camera.ts` are its parts |
| `.../room-play.tsx`, `pad.tsx`, `controls.ts` | A room being played: undo, hints, stick, swipe, slider, keys                                  |
| `.../journey-map.tsx`, `comic.tsx`            | The map and the scenes, drawn as SVG                                                          |
| `.../main-menu.tsx`, `pause-menu.tsx`         | The way in, and the menu over a room. `panels.tsx` has the settings and how to play           |
| `.../settings.ts`                             | Music, effects, picture and vibration, kept in the browser                                    |
| `.../score.ts`, `sound.ts`                    | The tune as notes, and the effects                                                            |
| `game/tools/sounds.py`                        | Makes every effect from sums, no recordings                                                   |

**To add a room:** write it in `levels.ts` with an `id` that will never change, say in `needs` what it is about, run
`pnpm par`, copy the numbers into `par`, and run the tests. They fail if it can't be done, if `par` isn't the best, if it can
be done without what it `needs`, if it leaves nothing to spare, or if there is a place that traps him.

### The Godot app

`game/` is the game in Godot 4.7, built as an Android app; it can also be built for a browser. The rules and rooms are
written and proven in `rules/`; `pnpm godot` writes them to `game/data/rooms.json`, together with walks that check the GDScript rules act for act.

- **Drawing:** every shader works out its own light in one pass (`shaders/real.gdshaderinc`). No lamps, shadow maps,
  glow or other full-screen passes, because those are what a phone can't afford. The shadows on a floor are worked out
  from the room's own blocks into one small picture (`src/view/shades.gd`).
- **The look** is sculpted and lit beforehand (`tools/sculpt/README.md`): stone, places and everybody in them. The story
  scenes are photographs of the same actors (`tools/scenes`).
- **Every chapter is in a real place**: desert, forest, marble court, beach and snow, each in two lights. A
  place is lit once in Blender and only looked up in the game (`tools/places/README.md`, `src/view/scenery.gd`).
- **Three pictures:** low, medium and high (`src/settings.gd`). Low has fewer pixels and simpler light, and takes about
  half as long to draw. High has every pixel, smooth edges and polished floors. Left on automatic, the game steps down by
  itself when it runs slower than 45 a second.
- **Hints:** `src/rules/solver.gd` first heads back to the known best way, then looks for a better one for a moment, on
  a thread of its own. `tests/hints.gd` times it from places nobody planned.
- **Hints are clips:** `src/ui/demo.gd` plays the next stretch of the way in the room itself, from where the player is,
  with a finger on the controls (or a key on a computer) and a line of words. Nothing of it counts, and it stops before
  the winning step. The first hint shows the room's idea first.
- **The guide:** `src/ui/lesson.gd` is one thing to learn, with a test for having done it. `lessons.gd` lists them for the
  three rooms before the story (`guide_screen.gd`) and for the rooms where something is new, and `coach.gd` shows them.
  `tests/guide.tscn` plays it all by doing only what it points at.
- **The ending:** after the Builder the scene `end` asks what becomes of the walls. `tear` and `leave` each have a scene
  of their own and change the borders on the map. He can choose again from the map.
- **Free play:** `src/ui/free_screen.gd`, open once the room in `FREE_AFTER` (`rules/src/free.ts`) is
  done. 24 lights to find, seven people to meet, and a map to go back to any place from. Lights and people are saved.
- **Joystick or tap to move:** a setting on touch screens. `src/ui/walker.gd` finds the way to the tapped place, with
  steps only and never into something that would catch him. A tap on Nova waits a beat.
- **Voices:** the story, everyone who speaks and the guide are recordings in `audio/voice`, one for each line, made with
  ElevenLabs. `tools/voice.py` writes the script and `tools/voice_cut.py` cuts the recordings apart. `Sound.say` plays a
  line and turns the music down meanwhile. The words stay on screen, and Settings has a switch and a volume.
- **Tests:** `tests/run.gd` (rules and rooms), `tests/hints.gd`, `tests/hands.tscn` (buttons and screens),
  `tests/voices.tscn` (every line has its recording),
  `tests/speed.tscn` (time for each picture), `tests/shots.tscn` (screenshots).
- **In a page:** `src/page.gd` lets a page that shows the browser build in a frame keep the save, the sound switch and
  full screen. `old-web/page/nova-shift-frame.tsx` is the other side of it.
- **Builds:** `.github/workflows/app.yml` builds everything and puts it on the branch `builds`: the Android app, a smaller
  one, and the browser version in `web/`. The smaller two run on the engine that `engine.yml` builds from Godot's source
  and keeps on the branch `engine`.

## 1. High concept

**[Decided]** The title is **Nova Shift**: Nova, and what he does. It was called "the dimension game" while it was being
designed.

**[Decided]** the idea; the wording, and slipping out by being thinner (see 4.2), are **[Proposed]**.

> One room. Four ways to exist in it. You are locked in as a cube, but a line could slip out.

A sci-fi puzzle game about Nova, a spark of light that keeps finding one more direction nobody believed in, and about
changing what you are to follow it. Every level is one open room adrift in deep space, and
that room is real in 1D, 2D, 3D and 4D at once. Fold yourself down to a line or unfold into the fourth
dimension, and the same room becomes a different place with a different way out. You get only a few folds,
so the puzzle is knowing which one, where and when. (A **fold** in this document is one switch of dimension, up or
down.)

| At a glance |                                                                                                         |
| ----------- | ------------------------------------------------------------------------------------------------------- |
| Genre       | Spatial puzzle with light platforming, one room at a time                                               |
| Modes       | Single player at launch: story levels, and free play in an open world. Co-op for two comes after launch |
| Setting     | Deep space, abstract sci-fi. No Nepali theme                                                            |
| Size        | About 50 handmade levels at first, maybe more than 1000 later                                           |
| Pressure    | None from the clock. Moves and folds are counted, time is not                                           |
| Platform    | Browser, on phone and desktop                                                                           |

### Design pillars

1. **The maths is the magic. [Decided]** Everything you see and do follows from real geometry. If a trick
   can't happen in a real slice of space, it isn't in the game.
2. **Think, then fold. [Decided]** Folds are few. The best moment is the pause before you spend one.
3. **Down is as strong as up. [Decided]** Losing a dimension is a power, not a punishment.
4. **Teach with rooms, not words. [Decided]** The player finds each rule by using it.
5. **Quiet awe. [Proposed]** The game is calm and never scolds. The wonder comes from watching space open.

## 2. Story

### 2.1 Premise

**[Decided]** You are Nova, a tiny spark of light, and you live on a single line. Everything you know is
ahead of you or behind you. You have never heard of "up". (In the doc and the game, Nova is "he".)

Then a crack appears. Through it, for a moment, you see a world that is flat and wide. You push, and level by
level you get through.

Every world you reach believes it is the whole universe. Every world has a guardian at its edge who wants
things to stay as they are. And every time, you find one more direction.

**What it is about [Proposed]:** curiosity, and how small a world feels only after you have left it. The first
three guardians aren't villains. They are afraid. The fourth is waiting to be proved wrong.

### 2.2 The four acts

**[Decided]** The shape of the story, the four guardians, the flat creatures and the ending. **[Proposed]** The
world names, and everything in italics.

| Act | World        | What happens                                                                                             | Who guards the edge                                            |
| --- | ------------ | -------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------- |
| 1   | 1D, the Line | A crack shows Nova something that is neither ahead nor behind                                            | The Keeper of the Line, who wants everyone to stay put         |
| 2   | 2D, the Flat | Flat creatures think 2D is everything, and laugh at the idea of more                                     | The Folded King, a huge flat shape who thinks 2D is everything |
| 3   | 3D, the Deep | _Creatures proud of their depth, sure that nothing can be hidden from them_                              | The Watcher, a giant floating cube with an eye on every face   |
| 4   | 4D, the Open | _Nova sees the old worlds from outside, each one thin as a page._ Nova finds the one who built the walls | The Builder, who made all the walls and is testing Nova        |

### 2.3 The ending

**[Decided]** The walls were never prisons. They were cradles. The Builder made them to keep each world safe until
its creatures were ready, and they open only for someone curious enough to push.

Then the last choice is yours: **tear every wall down, or leave a crack for the next spark.**

**[Proposed]** Neither answer is the right one, and the game doesn't judge. Each has its own short last scene, and
each leaves its mark on the level map: the borders between worlds dissolve into light, or one thin bright crack
stays in every wall. You can come back and choose again.

### 2.4 How it is told

**[Decided]**

- **A comic for every new world.** When Nova breaks into a dimension, a short comic-style scene plays.
- **One or two lines before every level.** Each room has its own small reason: something he saw, something he found,
  someone in the way, and an end point to get to.
- Never long text.

**[Proposed]**

- **The panels obey the world.** The comic for the Line is one thin strip. In the Flat it becomes a full page, in the
  Deep the panels gain depth, and in the Open a figure in one panel reaches into another.
- **You set the pace.** Tap for the next panel, or skip. Seen scenes can be replayed from the map.
- **The line before a level is a small hook,** such as "Something is humming behind that wall". It hints at the
  mood, never at the answer, and the room starts without waiting for a tap.
- **The rules are the story.** The flat creatures laugh because there really is no depth in their world. What a creature says about
  its world is always true of that dimension.
- **Winning is a way through, not a kill.** No guardian dies. Each one breaks open, and the opening is the door to the
  next world.
- **An echo.** The first room of a new world still shows that opening behind you, glowing.
- Generated levels (see 7.9) can't each have a line written by hand. They share short chapters instead.

The idea of worlds with fewer dimensions goes back to Flatland, Edwin Abbott's 1884 book. The characters, places
and words here are our own.

### 2.5 Nova

**[Decided]** Nova is a small glowing creature. He is not fully human, and he is never just a box. Each world gives
him a new form:

| World | What he is                                      |
| ----- | ----------------------------------------------- |
| 1D    | A dot of light                                  |
| 2D    | A flat shape, as if cut from paper              |
| 3D    | A solid little figure                           |
| 4D    | A shimmer who seems to be in two places at once |

**[Proposed]** How to make him one character in four bodies:

- **The same three marks everywhere:** the ember glow in his chest, two bright eyes and a small trailing wisp of light.
  In 1D there is only the glow, and it still blinks.
- **He acts out what the player feels.** He leans towards the goal, peers into slits, looks up the first time there is
  an up, and sits down when you stop to think. He never taps his foot at you.
- **He grows up.** The dot is shy, the paper shape is cheeky, the figure is brave, the shimmer is calm.
- **His size tells the truth.** The rules in 4.2 give him a width of three cells along every axis he is in, so his glow
  or body fills that width. A soft outline on the grid shows it whenever a gap is near, so the player can judge what
  he fits through.
- **In the Flat** he is seen from the side, in profile, and flips over like a page when he turns round.
- **"Two places at once" is real.** In 4D his body reaches one step each way along the hidden direction, so faint
  copies of him stand in the slices next to yours.

## 3. Core loop

**[Proposed]**

1. **Look.** The whole room is in view in the dimension you are in. Find the goal and what blocks it.
2. **Peek.** Preview another dimension as a ghost, for free, and see what would change.
3. **Plan.** Pick the spot and the order. Folding in the wrong place wastes the fold.
4. **Fold.** Spend a switch. The room folds or opens around you.
5. **Move.** Slip through, step around, use the power this world gave you, reach the goal.
6. **Collect.** Nova finds a piece of the map and the way ahead lights up. Come back for the stars: fewer moves,
   fewer folds.

The feeling to aim for, in order: "that's impossible", "wait, what if I were flat", "of course".

## 4. Mechanics

### 4.1 The world is one, the view is a slice

**[Decided]** There is one world with up to eight axes. Everything in it has a position with one number per
axis. The dimension you are in decides which slice of it you see and move in. A switch changes the slice; it
never loads another level.

**[Proposed]** details:

- Positions are whole numbers on a grid and you move one step at a time, so the solver can try everything.
- In dimension `d` you can move along axes 1 to `d`. On every other axis you stay where you are.
- You see and touch only what crosses your slice. The rest is still there, and in the same place when you
  come back.
- The axes, in order: left and right, up and down, near and far, and the hidden one.
- Gravity pulls along the second axis, so it exists from 2D on. A line has no "down": in 1D nothing falls. That makes
  folding to 1D a way to cross open space.
- Falling never hurts. Nova lands on whatever is below him. If nothing is, the step isn't taken.

### 4.2 Your body is the key

**[Proposed, and it needs the owner's yes, because the puzzles depend on it.]** The prototype uses this rule.

You have width only along the axes you are in, and none along the rest. To the rules you are a line in 1D, a
flat square in 2D, a cube in 3D and a hypercube in 4D. On screen you are Nova, who fills that space (see 2.5).
That is what a body of that dimension really is, and it turns every fold into a trade:

| Fold | What you gain                                   | What you give up             |
| ---- | ----------------------------------------------- | ---------------------------- |
| Down | You are thinner, so you fit through narrow gaps | A direction to move in       |
| Up   | A new direction, so you can go around things    | You are wider, and need room |

Without it, going down would never solve anything: the 2D slice is part of the 3D one, so any path you can
walk in 2D you could also walk in 3D.

- On the grid, you reach one cell to each side along an axis you are in, and only your own cell along the rest.
- Going down always works. Going up works only where the wider body fits. If it doesn't, nothing happens and no
  switch is spent.

### 4.3 Folds, moves and stars

**[Decided]**

- Each level gives you a limited number of switches, about three.
- Moves are counted. There is no timer.
- Fewer moves and fewer switches earn more stars.

**[Proposed]**

- You win when you reach the goal. A level can ask you to arrive in a given dimension.
- Moves and switches are counted apart. A switch isn't a move.
- Three stars: one for solving the room, one for few moves, one for few switches, set by the solver's best.
- Undo and restart are always there. Undo gives the switch back.
- Peeking is free. Only switching costs.

### 4.4 The puzzle vocabulary

**[Proposed]** Rooms are built from a small set of pieces, and the depth comes from combining them. The slit,
the pinhole and the locked box were talked through with the owner.

| Piece          | What it does                                                   | What it asks of you                                          |
| -------------- | -------------------------------------------------------------- | ------------------------------------------------------------ |
| Wall           | Blocks your line or your plane                                 | Unfold and go over or around                                 |
| Slit           | A gap too thin for a cube                                      | Line up with it, fold to 2D, slide through                   |
| Pinhole        | A gap too thin for a square                                    | Line up twice, fold to 1D, thread it                         |
| Narrow beam    | A bridge one cell wide                                         | Become a line to cross it                                    |
| Gap            | Open space between platforms, with nothing below to land on    | Find another way over, or fold to a line and glide across    |
| Key in a slit  | You can see it in 3D but are too wide to reach it              | Go flat to pick it up                                        |
| Door           | Its lock hangs outside the 2D slice                            | Be in 3D to reach it                                         |
| Gate           | Opens and closes to a steady beat                              | Count the beat, or pause time                                |
| Gravity switch | Turns the pull over for the whole room when touched            | Decide which way up you want to be before you touch it       |
| Sliding block  | Moves back and forth, in or out of your way                    | Follow it, or freeze it where it helps                       |
| Crossing shape | Enters your slice and leaves again, one step for each of yours | Time your move by counting                                   |
| Locked box     | Closed on every side in 3D                                     | Step along the fourth axis until it is gone, walk, step back |
| Ball           | Grows and shrinks as you move along the fourth axis            | Read it like a gauge of where you are                        |

The first idea was a key seen only in 2D and a door that opens only in 3D. Whatever is in the 2D slice is in
the 3D one too, so the key hides by being out of reach, not out of sight.

### 4.5 Four worlds, four powers

**[Decided]** Each world plays in its own way, and in each one Nova learns a new power. He keeps what he has learned,
and each world mixes the new power with the ones before.

| World | How it plays                                                                                                      | Nova's new power                                                                             | Mixed with  |
| ----- | ----------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- | ----------- |
| 1D    | Forward and back only. Timing puzzles: gates that open and close, blocks that slide                               | **Pause:** hold time still for a moment                                                      | Nothing yet |
| 2D    | Side-view platforming                                                                                             | **Flip:** turn gravity over and walk on the ceiling                                          | Pause       |
| 3D    | Depth, and a camera you can turn                                                                                  | **Turn:** rotate the world so that paths which look broken line up, like an optical illusion | Flip        |
| 4D    | The same room in layers, shown as slices. A slider moves Nova through them. A wall in one may be gone in the next | **Phase:** pass through slices                                                               | Everything  |

The last boss needs all four powers together.

**[Proposed]** What makes them one set: **each power bends the newest thing in Nova's world.** On the line all he has
is before and after, so he bends time. In the Flat he has just met up and down, so he bends gravity. In the Deep he has
just met depth, so he bends the view. In the Open he has just met the layers, so he bends the walls between them.

**[Proposed]** How each one works, so that it fits the rules above and the solver can follow it:

- **Time moves in beats.** Every step Nova takes is one beat, and gates and blocks move on the beat. Waiting is a move
  too. So there are timing puzzles without a clock.
- **Pause** holds everything but Nova for three beats. Freeze a gate open, or a block where it makes a step.
- **Flip** swaps up and down for Nova alone, and he falls to the other side.
- **Turn** rotates the room by a quarter, and this is where it joins the folding. After a turn, a different direction
  is "depth", so a different slice is waiting when you go flat. Platforms that looked scattered now lie in one plane,
  and the 2D path across them is whole. It looks like a trick of the eye and is real geometry.
- **Phase** lets Nova draw himself thin along the hidden direction. In 4D he normally fills three layers, so he can't
  stand where the next layer is solid. Thin, he fits in a single layer and slips between two walls.
- **Each power belongs to its dimension.** The one power button does what the dimension you are in can do **[Decided]**,
  so to use Pause you have to be on the line. What a power has done lasts when you shift: time stays held for its
  beats, gravity stays turned over, the room stays turned.
- **So combining powers is a matter of order.** Pause on the line, then unfold into the Flat while the gates are still
  frozen. Turn in the Deep, then go flat along the path that has just appeared. This is what makes the last boss need
  all four dimensions, not just four buttons.
- **Powers are limited per room,** like switches, and are counted apart from them. Undo gives them back.
- **A power arrives alone.** The first room with it needs nothing else, and early rooms in a world don't have it yet.

## 5. Controls

**[Decided]**

| Action                     | Phone                                            | Computer   |
| -------------------------- | ------------------------------------------------ | ---------- |
| Move                       | Joystick on the left, or tap to move (a setting) | Arrow keys |
| Use the power              | One big button on the right                      | Space      |
| Switch dimension           | Swipe up or down                                 | 1, 2, 3, 4 |
| Move through layers, in 4D | Slider along the right edge, under the thumb     | Open       |

The power button always does what the current dimension can do: pause in 1D, flip in 2D, turn in 3D, phase in 4D.

The idea is two thumbs and nothing to learn twice. The left thumb is where Nova goes, the right thumb is what he is.

**[Proposed]** Making it feel good:

- **Swipe up to gain a dimension, down to lose one.** Unfolding feels like lifting something open, folding like
  pressing it flat.
- **The swipe is also the peek.** Drag slowly and the next dimension appears as a ghost under your finger. Let go to
  commit, or slide back to change your mind. On a computer, hold the number to peek and tap it to switch.
- **Skipping a dimension is one switch.** A longer drag goes from 1D past 2D to 3D, and only where you let go counts. So
  a phone player pays the same as someone pressing 3.
- **The joystick moves in clean steps,** one cell at a time in four directions, and repeats while held. A small nudge is
  always exactly one step, because a wrong step costs a move.
- **What the stick means:** along the line in 1D; left, right and climbing in 2D; left, right, near and far in 3D and
  4D. Height in 3D comes from steps, ledges and flipping, so no extra button is needed for it.
- **The swipe area** is the open middle of the screen, clear of the stick, the button, the slider and the phone's own edge
  gestures.
- **The camera** in 3D turns with two fingers, or by dragging with the mouse. "Near" and "far" follow the camera, so
  the stick always points where you expect.
- **The slider** has a soft stop at every layer and shows where walls are before you get there. On a computer, Q and E do
  the same.
- **Left-handed players** can mirror the whole layout.
- Undo, restart and hint stay on screen, small, along the top.
- Platforming here is about where to stand, not about reflexes. Nova climbs one step by himself, and there is no jump to
  time.
- Bonus rooms use 5 to 8 on a computer and the same swipe on a phone.

## 6. Onboarding

**[Decided]** The game teaches the dimensions, by playing and not by reading.

- **A guide before the story. [Decided]** Somebody who has never played is led through three small rooms first: walk to
  the light, change dimension over a wall and through a hole, and use a power. On the way he tries Undo and Hint. One thing
  at a time, with a finger that shows where to press, and it waits until he has done it. It can be skipped, is never shown
  twice, and can be played again from How to play. Rooms in `rules/src/guide.ts`, words and order in
  `game/src/ui/lessons.gd`.
- **Every new thing is taught where it first appears,** in the same way: waiting, each dimension, moving through depth and
  layers, and each power. For what only helps in one place, the finger comes when he has stood there a while.
- **Then you wake as Nova, a spark on a line,** and the story begins.
- **Then something you can't pass.** The 2D switch lights up for the first time.
- **Every dimension opens the same way:** a small room of its own and a hint of one line, such as "a flat
  world has no near or far".
- **Between worlds, Nova's story moves on** (see 2.4). A few seconds, never a wall of text.

4D is where people get lost, so it is taught in three beats:

1. **Watch.** A shape passes through your 3D room, growing and shrinking. You do nothing.
2. **Touch.** You push a slider along the hidden direction and see the same shape change under your thumb.
3. **Move.** Only now do you step into it yourself.

A small shadow of the whole 4D object stays on screen, so you always know where it is.

**[Proposed]** A teaching room holds a single idea, and the solver shows it can't be solved without that idea.

## 7. Progression and level design

### 7.1 Room philosophy

**[Decided]** No mazes. Each level is one open room: platforms floating in space, with gaps, walls and locked
doors. One room, one puzzle, all of it visible at once. The player should never be lost, only stumped.

"All of it" means all of the room in the dimension you are in. What lies outside your slice stays hidden until
you switch or peek.

### 7.2 The journey

**[Decided]** The game has three layers: **worlds, chapters and rooms.**

- Each dimension is a world, made of several chapters.
- Each chapter ends in a **small boss.**
- The **big boss** waits only at the very end of its world.
- So the game can grow: new chapters slot in before the big boss, from about 50 levels at the start towards 1000 or
  more, and the ending of each world stays where it is.

**[Proposed]** The four worlds at launch, with ten chapters in all:

| World | Levels   | The world in one line         | Chapters | Rooms, small bosses, big boss | Big boss, see 7.3      |
| ----- | -------- | ----------------------------- | -------- | ----------------------------- | ---------------------- |
| 1D    | 1 to 10  | "There is only ahead"         | 2        | 7 + 2 + 1                     | The Keeper of the Line |
| 2D    | 11 to 20 | "There is an up"              | 2        | 7 + 2 + 1                     | The Folded King        |
| 3D    | 21 to 30 | "Step off the page"           | 2        | 7 + 2 + 1                     | The Watcher            |
| 4D    | 31 to 50 | "The walls were never closed" | 4        | 15 + 4 + 1                    | The Builder            |

A chapter is about five levels: three or four rooms around one idea, then its small boss. Every chapter has a name, a
theme and a small boss with one trick:

| Chapter              | Its idea                              | Its small boss                                                                      |
| -------------------- | ------------------------------------- | ----------------------------------------------------------------------------------- |
| Line 1, Ahead        | Left and right, gates, sliding blocks | **The Follower:** a block that comes after you. Lead it on, then shut a gate on it  |
| Line 2, Hold still   | Pause                                 | **The Blinker:** a light that fires a slow pulse. A first taste of the Keeper       |
| Flat 1, Up           | Climbing, and thinning to a line      | **The Hedge:** a wall that grows a row at a time. Find its pinhole before it closes |
| Flat 2, Over         | Flip                                  | **The Press:** a ceiling that comes down, and has a floor of its own on top         |
| Deep 1, Off the page | Going around, slits, keys             | **The Locksmith:** carries its key from slit to slit                                |
| Deep 2, Around       | Turn                                  | **The Weathervane:** a beam that always points one way, until you turn the room     |
| Open 1, Shapes       | Watch, touch, move                    | **The Drifter:** a ball that swells and shrinks. Pass where it is small             |
| Open 2, Boxes        | Stepping out of closed things         | **The Nest:** a box in a box in a box                                               |
| Open 3, Between      | Phase                                 | **The Sieve:** wall after wall, each with one thin gap in the layers                |
| Open 4, Everything   | All four powers and dimensions        | **The Echo:** a copy of Nova that repeats your steps, a few beats late              |

- A small boss has one stage, one trick and is over in a couple of minutes. It says "you've got it" about its chapter. A
  big boss asks for the whole world.
- Fourteen of the first 50 levels are bosses. If that leaves too few easy rooms, add rooms instead of cutting bosses:
  "about 50" can be 60.
- This replaces the first idea of five worlds with four rooms each. The mixed world is now the last chapter of 4D.
- Bonus rooms in 5D and up are rare treats that unlock after each world. That they are rare is **[Decided]**.

One thing to get right in the 1D world: on a line, nothing can ever get past anything else, however well you
time it. So gates must open, and a sliding block must leave the line for a while or be followed. A block that only slides
back and forth on the line would shut it for good.

### 7.3 Boss fights

**[Decided]** Four guardians, one at the very end of each world. These are the big bosses; the small ones that close each
chapter are in 7.2. Each fight is built on the power Nova has just learned, and
each ends with the guardian breaking open into the next dimension.

**1. The Keeper of the Line (1D).** A long glowing bar that fills the way ahead. It slides along the line, pushes Nova
back and fires fast pulses at him. Pause time to freeze a pulse and slip past, then touch the cracks in its glow. It
takes three touches, and it gets faster after each one. On the last, the line itself splits open, and there is 2D.

**2. The Folded King (2D).** Pleated bronze round one eye, sure that 2D is all there is. He turns the room over on a count
of six steps, and the count is always on screen. The whole room fits a phone held upright. First he carries you over a
gap on the ceiling, then he shakes the room and only a Flip of your own lasts, and last you fall onto a ledge and fold to
a line, which has no down for him to turn over. You go in through the slit he leaves.

**3. The Watcher (3D).** A giant floating cube with an eye on every face, but it sees only from the face that points at
you. Rotate the world to stay out of its sight, creep round to the blind side, and flip gravity to reach the weak spots
on top. When all six faces have been hit, it cracks open into 4D.

**4. The Builder (4D).** The one who made every wall. Not evil, only testing Nova. The fight moves through all four worlds
and asks for every power, a last exam in everything the player has learned. Winning leads to the choice in 2.3.

**[Proposed]** How to make them fair, readable and fun:

- **Bosses move in beats too,** like the rest of the game. "Faster" means more cells for each step Nova takes, never
  faster fingers. Thinking is always allowed.
- **You see it coming.** One beat before a pulse, a flip or a turn of the head, the guardian shows it: a glow gathers, the
  dust starts to drift, an eye narrows.
- **A pulse has a dark moment.** On a line nothing can pass through anything else, not even something frozen. So a pulse
  blinks as it travels, and the trick is to pause it while it is dark and walk through the gap.
- **A hit costs ground, not the fight.** Nova is thrown back to where that stage began. Every crack, edge or face already
  hit stays hit.
- **Each stage is its own small puzzle** with its own switches and powers, so a mistake early on can't spoil the end.
- **The Watcher's six faces come in pairs,** three short stages of two, so the fight doesn't drag.
- **The Builder's four stages** each borrow from one world, in order. The first is a single line and a single note, and the
  last has everything at once.
- **The solver plays them.** Guardians follow fixed patterns, so every stage can be checked for a way to win, like any
  room.
- **They must be easier than the prototype's boss,** which was too hard. Test the Keeper of the Line first, with people who
  have only played the first nine rooms.

One guardian asks for powers from different dimensions at once: the Watcher wants
Turn and Flip. With one power button for each dimension, the player has to drop a dimension, use the power and come back.
That can be the best part of the fight, or too fiddly. See question 11 in 11.2, and try it early.

**[Decided]** Nothing may catch Nova unseen. A step that would get him caught is marked with a red arrow before he takes
it, a line shows where he will land when down turns over, the whole room is in the picture, and when he is caught the
game shows it happen and says what did it.

### 7.4 Rewards

**[Decided]** Finishing a level always unlocks something. In each level Nova finds a **map piece**, and it lights up
on the map. When he has all the pieces of a world, its boss door opens.

**[Proposed]**

- **With chapters, it works in two steps.** The pieces of a chapter open its small boss. Each small boss gives a bigger
  piece, and those open the big boss.
- **A door that has opened stays open.** When a new chapter is added later, nobody is locked out of a world they had
  already reached.
- The piece is found in the room, at the goal. Taking it is the moment the level is won.
- Each piece shows a bit of the world's own picture, so a finished world is also a finished image.
- Stars never lock anything. They are for pride.
- Since bosses need every piece before them, no room may be a dead stop: hints help anyone through, and a room
  solved with hints gives its piece all the same.

### 7.5 The level map

**[Decided]** The levels sit on one long path that you scroll up and down, with a stretch for each dimension. You
always see where you have been, where you are and that there is more ahead. The look is our own: the scrolling path
is a common pattern, but no art, names or layout come from another game.

**[Proposed]** The map is Nova's journey, drawn. You start at the bottom and climb, and the path itself obeys
the world it runs through:

| Stretch      | What the path does                                                                                           |
| ------------ | ------------------------------------------------------------------------------------------------------------ |
| **The Line** | A single straight thread of light. Nothing beside it, because there is no beside                             |
| **The Flat** | The thread climbs left and right through a tall drawing seen from the side, past the homes of flat creatures |
| **The Deep** | The path steps off the drawing, climbs around great solids and passes behind them                            |
| **The Open** | Pieces of the path fade out and return a little further on. Shapes along it swell and shrink as you scroll   |

- **Rooms** are points of light on the path. Solved rooms show their map piece, lit, and carry their stars.
  The next one pulses slowly, and the ones ahead are faint.
- **Nova** rests on your newest room and travels to the next when you solve it.
- **Chapters** are clearings along the path, each with its name, its own scenery and its small boss at the end. The way
  on opens there.
- **Borders** are walls right across the map, one at the end of each world, each with its guardian, a crack and the boss
  door, which fills in as pieces are found. Beating the big boss widens the crack, and the view pushes through into the
  next world. That first crossing is a big moment, so give it space.
- **New chapters** grow in just before the border, with a soft "new" glow. If you have already passed that border, they
  wait there for you and nothing you have done moves or locks.
- **Jump list:** once there are many chapters, a small list by chapter saves a long scroll.
- **What lies past the border** shows only as a glimmer. The player should wonder.
- **Bonus rooms** in 5D and up hang off the path on side threads.
- **Opening the game** puts you at your newest room. When you scroll away, one small button brings you back.
- **Nothing but puzzles stands in the way:** no lives, no waiting, nothing to buy with real money.
- It works by finger, wheel and keyboard, and each room is a real button with its number and stars read out.
- The path is built from data and drawn one stretch at a time, so it can grow from 50 rooms to 1000 without slowing
  down.

### 7.6 Difficulty curve

**[Decided]** "Chill for the lower level and then tricky later on", in the owner's words. Easier rooms come
before anything like the prototype's rooms 6 and 7.

**What the prototype showed.** The [prototype](https://claude.ai/artifact/1f7eu65oxD8B3iSmFnn8JV) is a private
page with eight rooms, from 1D to a 4D boss. The owner played to about room 6 or 7 and tried the boss: "the game
is quite good, but I think it is really hard right now". The hard part was "the puzzle itself", not the
controls.

| Prototype room      | Fewest switches (limit) | Fewest moves | Why it spikes                                                              |
| ------------------- | ----------------------- | ------------ | -------------------------------------------------------------------------- |
| 6 Thread the needle | 2 (3)                   | 24           | The first pinhole, and you must line up for it before you ever see it work |
| 7 The sealed box    | 1 (3)                   | 17           | The first 4D room, with no gentle ones before it                           |
| 8 Boss              | 3 (3)                   | 37           | Every idea at once, and no spare switch                                    |

Rooms 6 and 7 had switches to spare and were still too hard. The answer isn't more switches. It is meeting each
idea alone first.

**[Proposed]** The curve is a staircase, not a ramp. It climbs through a chapter, peaks a little at the small
boss, then drops so the player can breathe. The big boss is the highest step of its world.

| Stretch         | Switches needed | Spare switches | Feeling                       |
| --------------- | --------------- | -------------- | ----------------------------- |
| 1D world        | 0               | None needed    | Curious, safe                 |
| 2D world        | 1 to 2          | 2              | "Oh, that's clever"           |
| 3D world        | 1 to 3          | 2, later 1     | Planning before touching      |
| 4D, first half  | 1 to 2          | 2              | Wonder first, then confidence |
| 4D, second half | 3 to 4          | 1              | Everything I know, at once    |

**[Proposed]** Rules for whoever builds rooms:

- **One new thing at a time.** A new idea arrives alone, gets two or three easy rooms, and only then meets
  another idea.
- **One dial at a time.** From one room to the next, raise one of these: a new idea, more switches, or less to
  spare.
- **No dead ends early.** In the 1D and 2D worlds, no place you can get to cuts you off from the goal. Only running
  out of switches can, and undo gives those back.
- **Bosses are exams, not surprises.** A small boss tests its chapter and a big boss tests its world. Each combines what was taught, brings nothing new, and leaves at
  least one spare switch.
- **Reward the climb.** The first room after a boss is easy again.

### 7.7 Hints

**[Decided]** When you have been stuck for a while, the hint button lights up. Nothing opens by itself: asking
is the player's choice.

**[Decided]** While the game is being tested, hints are unlimited. Later, extra hints cost Khelghar's own coins. Coins
are play money: they are earned, never bought or cashed out for real money.

**[Proposed]**

- **The first hint in a room is always free,** so nobody is shut out of a boss door for lack of coins. Only the ones
  after it cost.
- The price is shown on the button before you press, and a hint you have paid for stays open in that room.
- Coins belong to the whole site and are planned but not built yet (`AGENTS.md`, "Progression"). Until they are, hints
  stay free. Coins need a check on the server, unlike the rest of this solo game's save.
- **When it lights up:** after a minute of play without getting closer to the goal, by the solver's count, or
  after two restarts of the same room. Time away from the tab doesn't count, and this clock is never shown.
- **How it helps:** first a nudge about the idea ("You are too wide for this gap"), then the next step. The
  prototype only had the next step.
- **When the room can't be finished** from where you are, the hint says so and offers undo.
- A room solved with a hint still counts, and the next one opens.

### 7.8 The road to a thousand

**[Decided]** The game grows by adding chapters before each big boss (see 7.2).

**[Proposed]** What growing must not break:

- **Nobody should have to clear hundreds of rooms on a line before seeing 2D.** The chapters from launch are the main
  road, and only they are needed for the big boss. Chapters added later are extra: on the same path, marked as such, and
  free to skip.
- **Worlds don't grow evenly.** A line has few ideas in it, so the Line gets few new chapters. Most of the growth goes to
  the Deep and the Open, where powers and dimensions combine.
- **Levels are named by chapter,** such as "Hold still 3", not by one running number. Saves keep a fixed id for each room,
  so nothing shifts when a chapter is added.
- **A new chapter is a small release of its own:** a name, an idea, about five levels, a small boss and a few lines of
  story.

### 7.9 Procedural level generation

**[Decided]** Most of the levels on the way to 1000 are put together by the game's own tools, from pieces made by hand.

- **Building blocks.** A level is assembled from small handmade pieces: a gate, a moving block, a gravity switch, a slice
  wall. In time there are a few hundred of them.
- **Rules for each chapter.** The rules say which pieces fit together and how many kinds a level may use. Early chapters
  mix two kinds, later ones mix four.
- **A solver bot plays every level.** If it can be beaten, the level is kept. If not, the generator shuffles the pieces
  and tries again.
- **Special levels stay handmade:** every boss, small and big.

The craft moves from drawing rooms to designing pieces and the rules for joining them. A good piece is a sentence, a
level is a paragraph, and the chapter's rules are the grammar.

**[Proposed] What a piece is**

- A small block of space with one clear job, drawn with the same care as a handmade room, since players will see it often.
- It has marked openings on its sides, along every axis it uses, so the generator knows what can join to what.
- It carries tags: which dimension it asks for, which power, how hard it is, and which pieces it goes well or badly with.
- It comes with its own small test: the solver shows what it takes to get through the piece alone.

**[Proposed] How a level is made**

1. **Take the chapter's brief:** its idea, its kinds of pieces, how many switches, how hard.
2. **Lay the way first.** Start from the solution, a path from start to goal that needs the chapter's idea, and place
   pieces along it. Building around an answer gives far fewer dead rooms than shuffling at random.
3. **Add what misleads:** a side platform, a tempting wrong shift. Nothing that traps the player.
4. **Send in the bot.** It finds the shortest way, and then looks for cheats: a way through that skips the idea.
5. **Score it:** switches, moves, ideas, wrong turns. Put it in its place on the chapter's curve (7.6).
6. **Dress it** in the chapter's look, light and music.

**[Proposed] Beatable isn't the same as good.** The bot can prove that a level works. It can't tell whether it is worth
playing. So a level is also thrown away if:

- it can be solved without the chapter's idea, or by walking straight to the goal;
- it is a near copy of one already kept;
- the same few steps repeat, or long stretches ask for nothing;
- part of the room is never needed and doesn't even tempt.

Then a person plays what is left and picks the best. Make many, keep few.

**[Proposed] When and where it runs**

- **Before release, never while someone plays.** The generator runs on our side and the chosen levels are saved as ordinary
  level files. Everyone gets the same levels, stars can be compared, and no phone has to run the solver to make a room.
- **Every level remembers its seed and its pieces,** so it can be made again, or found if a piece turns out to have a fault.
- **The first 50 are made by hand,** using the same pieces. That tests the pieces on real players before the generator
  leans on them, and shows whether its idea of "hard" matches theirs.
- Foldlands already makes its daily maps with a generator and a solver ([foldlands.md](foldlands.md)), so start by reading
  how it does it.

### 7.10 Free play

**[Decided]** A separate mode beside the levels: one big open world where you can go anywhere and switch to any
dimension. You start from a big world map.

**[Proposed]**

- **The fantasy:** the levels ask "can you?". Free play asks "what's over there?".
- **One continuous place.** The Line, the Flat, the Deep and the Open are the same world seen in different ways, now
  joined up. A thread on the ground in the Deep turns out to be the Line, with its people still on it.
- **No limits.** Switches and moves aren't counted, and nothing can be lost.
- **Reasons to wander:** small scenes with creatures from the story, hidden lights, shortcuts that exist in only one
  dimension, and views worth stopping for.
- **The world map** is this place seen from far away, with the parts you have visited lit. Tap a lit landmark to go
  there.
- **It unlocks after the first big boss.** By then the player knows how to switch.
- **Build it last.** It needs far more world, art and testing than any level, so the 50 levels come first and free play
  reuses their pieces.

One thing to settle: if free play opens after the first big boss and allows every dimension, players meet 4D long before
its gentle lessons. Either it opens with only the dimensions Nova has reached, or it opens later.

### 7.11 Co-op, after launch

**[Decided]** The game launches as single player. A co-op mode for two players is planned after launch.

**[Proposed]** Everything below.

**The fantasy: "I can see it, you can reach it."** Two players share one room, each stuck in a different dimension.
The one in 2D is facing a wall. The one in 3D can see the way around it, but is too wide for the slit where the key
lies. Neither can finish alone, so the real puzzle is explaining what you see to someone who can't see it.

- **What each one gets.** The player in the higher dimension has the overview and more ways to move. The player in the
  lower one fits where the other can't, and sees things close up. Both must matter in every room.
- **You look strange to each other, and it's true geometry.** To the player in 2D, a partner in 3D is a slice of light
  that appears from nowhere, changes shape and is gone. That is also how you find each other.
- **Swapping.** You start fixed in your dimensions. Later rooms give the pair a few shared switches, so who goes where
  becomes part of the plan.
- **Who the second player is:** another spark, the one who came through the crack Nova may have left at the end.
- **Talking.** The site's voice chat carries it: mics on in private rooms, muted with strangers until each turns theirs
  on. Because strangers may play muted, every room must also work with pointing: a tap places a marker that the other
  sees wherever it crosses their slice.
- **Ways to play,** as on the rest of the site: a private room by code, quick play with a stranger, or a bot as partner,
  so nobody needs a friend online. The bot uses the solver, does its own part, points at things and lets the player
  find the idea.
- **House rules.** The host picks the room and how many switches the pair gets. Quick play uses the defaults.
- **Its own rooms.** Solo rooms don't become co-op rooms by adding a player. Co-op gets a small set made for two, and
  the solver checks that neither player could do it alone.

What it needs to be built on: the server runs the room and sends each player only what is in their own slice, since what
the other one sees is the secret. The rules are already pure and move in beats, which suits this. How a beat passes with
two players is still open: when both have moved, or whenever either does.

## 8. Art direction

### 8.1 Vision

**[Decided]** Sci-fi, with clean lines, glowing shapes and the feel of deep space. The owner asked for graphics that
feel "really realistic" and "really nice". Full realism is too heavy for a browser game, so the target is **polished,
stylized art with high-fidelity light**: rich lighting, soft shadows and smooth animation. The look is our own. The
prototype's rough look belongs to the prototype only. Don't carry it over.

**[Proposed]** The picture to hold in mind: **a small living light in a vast, quiet, beautifully made place.** The
realism is in how light behaves, not in how much detail there is: glass bends it, stone soaks it up, dust catches it.
Few objects, perfectly made, and one thing worth looking at.

### 8.2 Style and materials

**[Proposed]**

- **Light and surface carry the realism.** Every material reacts to Nova's glow in its own way, and every object sits
  on its shadow.
- **Shapes** are pure geometry with fine bevels, so every edge catches a thin line of light. No panels, bolts
  or pipes: this is space as an idea, not a spaceship.
- **Walls** are thick smoked glass. You sense what is behind them and still read them as solid.
- **Platforms** are pale, matt stone-like slabs with a faint engraved grid, so steps can be counted by eye.
- **Nova** is the one warm living thing. Everything else is hard and still; he is soft and always moving a little. His
  four forms are in 2.5.
- **Creatures and guardians** belong to their world: strokes on the Line, cut paper in the Flat, solid stone and glass in
  the Deep.
- **The goal** is a doorway of light that turns slowly.

### 8.3 Palette

**[Proposed]** Dark, with one warm voice. Colour always means something:

| Role             | Colour                       | Also told by                      |
| ---------------- | ---------------------------- | --------------------------------- |
| Space            | Warm black, dusty green haze | Slow drift of fine dust           |
| Platforms, walls | Bone white, smoked grey      | Matt slab, clear glass            |
| Nova             | Ember orange                 | The only thing with a living glow |
| Goal             | Pale mint                    | A slowly turning ring             |
| Keys and locks   | Amber                        | Matching cut-out shapes           |
| Hidden direction | Chalk white                  | Dashed outlines, never solid      |

- No purple-to-blue gradients and no neon on navy: [design.md](design.md) rules them out as generic.
- The glow is the owner's choice for this game and stays inside the play area. The page around it follows the
  site theme.
- Colour and brightness are never the only clue.

### 8.4 Lighting

**[Proposed]** **Nova is the lamp.** His light reaches only along the directions he has, so the light itself
teaches the dimension:

- **1D:** it runs down the line and fades, which is why near things are bright and far things dim.
- **2D:** it spreads as a pool across the plane, and walls throw long flat shadows.
- **3D:** it fills the room, and slits cut bright blades through the glass.
- **4D:** it touches what is about to enter your slice, so shapes begin to glimmer before they arrive.

Shadows are soft and move with him, so his light also shows how far away things are. A soft, cool light from far away
keeps every platform readable. The puzzle must never be lost in the dark.

### 8.5 How each dimension looks

**[Decided]**

| Dimension | View                                                                     |
| --------- | ------------------------------------------------------------------------ |
| 1D        | One glowing line. Things on it are brighter the closer they are          |
| 2D        | A side view, like a drawing you can walk in                              |
| 3D        | A full 3D scene with a camera you can turn, in the same engine as Yatra  |
| 4D        | A 3D slice of the layers. Things grow and shrink as they pass through it |
| 5D and up | The same 3D slice, with faint shadows of what lies outside it            |

**[Proposed]** The camera follows the idea: level with the line in 1D, square to the page in
2D, a three-quarter view in 3D and 4D that you can turn. The whole room always fits the screen.

What keeps it honest **[Proposed]**:

- In 1D you see only the nearest thing on each side. It hides whatever is behind it.
- A ball of radius `R` whose centre is `w` away along the fourth axis shows as a ball of radius `sqrt(R² - w²)`,
  and is gone once `w` is more than `R`. A straight-sided block doesn't change size: it is there, then gone. So
  rooms that teach 4D use balls.

### 8.6 The fold: signature effect

**[Decided]** Every switch plays a short animation of the world folding or unfolding.

**[Proposed]** This is the shot people will remember, so it gets the most care. It lasts about half a second,
and a tap skips it.

- **Folding down.** The room takes a breath in. The direction you are losing closes like a fan, its light draws
  back into Nova, and he flattens with it: figure to paper, paper to dot.
- **Unfolding up.** Nova stretches first, as if waking. A thin seam of light opens along the new direction. The room swings out of it, edges first,
  then surfaces, then light, and dust drifts into the new space.
- **Into 4D.** The camera holds still while everything else moves: shapes swell, slip through each other's
  places and settle. Outlines of the near slices linger as chalk dashes.
- **No room to unfold.** Nova pushes against what blocks him, that surface flares, and nothing is spent.

When you go down, whatever lies outside the new slice fades away. It must not be squashed onto the slice, which
would show things that aren't there.

Smaller moments **[Proposed]**: a ripple in the grid under each step, a key that dissolves into Nova's glow, a lock
that opens like an iris, and a solved room that unfolds once more by itself, just to be looked at.

**[Proposed]** The powers get a look of their own, smaller than the fold:

- **Pause:** colour drains from everything but Nova, and dust hangs in the air.
- **Flip:** his wisp of light swings over first, then he follows, and loose dust falls upwards.
- **Turn:** the room swings round on its base like a heavy stage, and joined edges light up as they meet.
- **Phase:** his outline doubles, slides apart and closes again on the other side.

### 8.7 Interface

**[Proposed]** Quiet and thin, at the edges. The room is the interface.

- **Always in view:** switches left, moves, undo, restart, hint.
- **Switches left** are small folded shapes, one for each. Using one unfolds it and it fades.
- **The dimension mark** shows where you are: a line, a square, a cube or a cube within a cube, stacked from low to high.
  The ones this room doesn't use are dimmed. It fills in as you swipe.
- **The power button** is the one bold control. Its symbol changes with the dimension, and dots around it show the uses
  left.
- **The slice slider** shows the room as a stack of small slices with yours marked. It appears only in 4D.
- **The hint button** lights with a slow pulse when you are stuck. It never bounces or nags.
- **The level map** has its own design in 7.5 and shares the game's light, glass and dust.
- Text is plain and in sentence case. Buttons and the page frame use the site's shared controls.

### 8.8 Quality bar

**[Proposed]**

- A still from any room should look good enough to hang on a wall, and a new player should be able to point at the
  way out of it.
- It runs smoothly on a cheap phone, with light baked into the rooms where it doesn't need to move. When it still can't
  keep up, dust goes first, then reflections, then soft shadows. Shapes, edges
  and light on the path never go.
- With reduced motion, the fold is a plain fade and nothing drifts.
- Before all the rooms are built, one room and Nova's four forms are finished to this level and shown to the owner.

## 9. Audio direction

### 9.1 Vision

**[Decided]** Every world has a sound of its own, and all of it is original. The music grows as Nova's world grows:

| World | What you hear                                                       |
| ----- | ------------------------------------------------------------------- |
| 1D    | A single simple note                                                |
| 2D    | A melody                                                            |
| 3D    | Full music                                                          |
| 4D    | Strange, layered music, as if it were playing in two places at once |

Original music only, and no lyrics: the site's rules.

**[Proposed]** The idea that holds it together: **it is one tune all along.** The lonely note on the Line is its first
note. In the Flat you finally hear the melody that note belongs to. In the Deep the melody gets its harmony, its bass and
a room to ring in. In the Open the whole piece plays against a copy of itself, a little apart, so new tunes appear between
the two. A player who comes back to the first level after the ending should hear that single note and smile.

You should know which dimension you are in with your eyes closed.

### 9.2 Music that plays along

**[Proposed]** The music answers what the player does.

- **A shift never changes the song, only how much of it you hear.** All the layers keep running together, silent or not.
  Going down peels layers away until one note is left. Going up brings them back in step.
- **The powers bend the tune:**
  - **Pause** holds the note that is sounding for as long as time stands still.
  - **Flip** turns the melody upside down: where it rose, it falls.
  - **Turn** swings the music round you, and the voices trade places.
  - **Phase** slides the two copies of the tune into one, and out again.
- **Thinking is quiet.** When you stop moving, the music thins out and leaves room.
- **Big bosses** play the tune as the guardian would have it: the same notes, stiff, going round and never moving on.
  Solving the room lets it finish.
- **The map** plays the music of the world you are looking at, and one flows into the next as you scroll.

### 9.3 Sound effects

**[Proposed]**

- **The fold** is the signature sound: glass, breath and one low note. It falls going down and rises going up.
- **Steps** are soft ticks in tune with the music, with a pitch for each direction.
- **Gates count out loud.** Time moves when Nova moves, so each step gives a gate's next tick, rising as it is about to
  open. You can time it by ear as well as by eye.
- **Nova** has a voice without words: small warm tones that grow richer in each world.
- **Refusals** are a dull tap, never a buzzer.
- **Solving** lets the whole chord ring once, then leaves silence.

The game plays just as well on mute: nothing is told by sound alone. Music and effects have separate volumes, and both
follow the site's sound setting.

### 9.4 The bar for the music

**[Decided]** The music has to be really good. That is the owner's ask, not a nice extra.

**[Proposed]** What "really good" means here, so it can be checked:

- **You can hum it.** The melody holds up on a single plain voice, before any effects are added.
- **It never grates.** Someone stuck in a room for ten minutes should still like it: long phrases, small variations, and
  silence used on purpose.
- **It sounds like a place, not a ringtone.** Soft attacks, real depth and warm low notes, mixed for phone speakers as
  well as headphones.
- **The shift gives you a shiver.** Going from 1D to 2D and hearing the note become a melody is the moment to get right
  first.
- **The owner's ear decides.** The tune and its four versions are made early and played to the owner. The rest of the
  music waits for that yes.

### 9.5 How it is made

**[Decided]** Tone.js for the music, which is original and made in code. Howler.js for the sound effects.

**[Proposed]**

- The music is played live from our own note data. That is what lets it react the moment the dimension changes, and there
  are no music files to download.
- Howler.js plays short sound files. Make them ourselves, or use recordings whose licence allows it and list them on
  `/credits`. Raise or lower their pitch in code to keep steps and gates in tune with the music.
- Both libraries share one audio context, so music and effects stay together and one switch mutes both.
- Both are new to the repo, and both have an MIT licence. Load them only on this game's page.
- Browsers allow sound only after a tap or a key, so the first note comes with the player's first move.
- On a slow phone, cut echo and extra voices before anything makes the picture stutter.

## 10. Technical notes

- **[Decided]** The rules are pure TypeScript of their own, in `rules/`, with tests. The screen only draws
  what they say. 3D uses Three.js, like Yatra.
- **[Proposed]** All dimensions share one Three.js scene, seen by different cameras, so the fold is one
  continuous movement. The 4D slicing is our own maths.
- **[Proposed]** Draw it through React Three Fiber. The site's other 3D games use plain Three.js, so this would be
  a new dependency. Plain Three.js would also do.
- Progress saves on the phone (`game/src/game.gd`).
- Anything made elsewhere (models, sounds, fonts, pictures) goes in `docs/credits.md` in the same
  change, so it shows on `/credits`.

### 10.1 Level data

**[Decided]** Each level is a data file: one room, with its objects and where they sit, the start, the goal and
the number of switches. An example of how it could look **[Proposed]**:

```ts
// Slit: the wall fills x = 4, except for a gap one cell thin at z = 2.
{
  size: [9, 5, 5],
  dimensions: [2, 3],
  start: { at: [1, 2, 1], dimension: 3 },
  goal: { at: [7, 2, 3] },
  switches: 2,
  powers: {},
  walls: [
    { from: [0, 0, 0], to: [8, 0, 4] }, // the floor
    { from: [4, 0, 0], to: [4, 4, 1] },
    { from: [4, 0, 3], to: [4, 4, 4] },
  ],
}
```

The answer: line up with the slit, go to 2D, slide through, go back to 3D and step across to the goal. A
throwaway solver gives 2 switches and 8 moves as the best, and finds no answer in 2D alone, in 3D alone, or if
your body doesn't get thinner.

### 10.2 Solver

**[Decided]** A solver tries every move and every switch. Now that there are powers, it has to try those too. It proves that each level can be solved and finds the
fewest switches.

It is also the bot that plays the generated levels (7.9).

**[Proposed]** Checks for every level, run as tests:

- It can be solved within its switch limit.
- The fewest switches, then the fewest moves for that many, are what the level file says.
- It needs its dimensions: take away one the puzzle is about and it can't be solved.
- In the 1D and 2D worlds, the goal can be reached from every place, given a switch or two.

Crossing shapes move one step each time you do, so the solver can follow them. The tests should hold up under
mutation testing like the other packages ([mutation-testing.md](mutation-testing.md)). Worlds with five or more
axes grow fast, so bonus rooms should be small.

## 11. Open questions

### 11.1 Where new decisions meet old ones

The four worlds and their powers were agreed after the switching rules. These points don't fit together by
themselves. The doc follows the newest decision and proposes an answer, but each one needs the owner's yes.

| What meets what                                                                              | Why it matters                                                               | What this doc proposes                                                                       |
| -------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- |
| 2D is side-view platforming. Earlier it was a flat view from above, like a map               | It changes how every 2D room is built and drawn                              | Side view. It also suits the story: Nova finds "up" in his second world                      |
| Gravity and flipping it. Earlier there was no gravity, so Nova could move freely up and down | Rooms need floors, and up is no longer free                                  | Gravity from 2D on, none in 1D (4.1)                                                         |
| Timing puzzles and pausing time, but no timer                                                | Real-time gates would test reflexes, and the solver couldn't check them      | Time moves in beats, one for each step (4.5)                                                 |
| Turn lines paths up "like an optical illusion", but everything must be real geometry         | A path that only looks joined isn't joined                                   | Turn changes which slice you fold into, so the path really is joined (4.5)                   |
| Phase passes through slices, but the slider already moves Nova through layers                | One of them could be pointless                                               | The slider moves him where there is room. Phase makes him thin enough for tight layers (4.5) |
| Four powers as well as limited switches                                                      | Two things to count can make rooms hard fast, and rooms are already too hard | One new thing at a time, and few powers per room (7.6)                                       |

The prototype has none of the powers and looks at 2D from above. **[Proposed]** Before any real rooms are made, try one
rough room for each power and see whether it is fun.

### 11.2 Everything else

1. Is the title far enough from Nova Drift, a space shooter on Steam? The two could be mixed up in a search. No game
   called exactly Nova Shift turned up in a web search on 26 December 2026, but that isn't a trademark check.
2. Is the body rule in 4.2 right? The prototype uses it, but the owner hasn't been asked about the rule itself.
3. Are ten chapters of about five levels right (two each in 1D, 2D and 3D, four in 4D)? Is there a daily room?
4. Can chapters added later be skipped on the way to the big boss? See 7.8.
5. Do the art direction in section 8 and the map in 7.5 match the picture in the owner's head?
6. Are the key in a slit and the 3D-only lock wanted?
7. Do hints cost a star? How many are free, and what does an extra one cost?
8. When does free play open, and with which dimensions? See 7.10.
9. In co-op, does a beat pass when both players have moved, or whenever either does?
10. Which keys move through the layers in 4D on a computer? Q and E are proposed.
11. Is it right that a power works only in its own dimension? The single button suggests it, and it makes combining powers
    cost switches, so late rooms may need more than three.
12. Moving along axes 5 to 8 in bonus rooms.
13. React Three Fiber or plain Three.js.
