# Nova Shift: game design document

A puzzle game for Android about Nova, a small light on a line, who keeps finding one more direction. The same room is real
in 1D, 2D, 3D and 4D at once. Nova folds down or unfolds up to find the way out.

## In short

- **The game:** open rooms with one puzzle each. You get a few changes of dimension, moves are counted, and there is no timer.
- **Four worlds,** one for each dimension. Each has chapters that end in a small boss, a big boss at the very end, and a power
  of its own: pause time, flip gravity, turn the room, slip between layers.
- **The look:** five realistic places, each in two lights, and Nova as the one warm living thing in them.
- **The voice:** a storyteller, a guide and the characters all speak, with the words on screen.
- **Where it stands:** the whole story, both endings and free play can be played in the Android app. A store release comes later.
- **Still ahead:** more rooms, coins for extra hints, a store release, and co-op after that.

### How to read this

- **[Decided]** The owner said it or agreed to it.
- **[Built]** How the game works today. It was chosen while building, and the owner hasn't been asked about it.
- **[Proposed]** A suggestion. Ask the owner before building on it.

A mark counts for everything under it, until the next mark. Where the game differs from something [Decided], this document says
so. If it doesn't say so, the game is wrong. The state of the work and how to build and test are in [handover.md](handover.md).

## Still open

### For the owner to choose

| #   | The choice                                 | Today                                                                                                                                                                                    | Suggestion                                                                                               |
| --- | ------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------- |
| 1   | Does the name stay?                        | Nova Shift, chosen by the owner. Close to it on Steam: NovaShift: Universe, an action game from September 2026, and Nova Drift, a space shooter. itch.io has a VR game called Nova Shift | Look for a new name before a store or an ad account knows this one. Nobody has checked trademarks        |
| 2   | Do the characters' voices fit? (9.4)       | The owner likes the storyteller and the guide. The others were picked while building                                                                                                     | Listen to the four big bosses first                                                                      |
| 3   | Can chapters added later be skipped? (7.8) | There are none yet                                                                                                                                                                       | Yes. Otherwise a new player has to clear more and more rooms before seeing the next dimension            |
| 4   | How do two players meet in co-op? (7.11)   | Not built. The first plan used Khelghar's rooms and voice chat                                                                                                                           | Decide when co-op begins, since playing over the internet needs a server that somebody runs and pays for |
| 5   | Is there a daily room?                     | Not built                                                                                                                                                                                | Not for the first release                                                                                |

### Settled by the build, not by the owner

These decisions didn't fit together by themselves. The game had to pick, and this is what it does. Any of them can still be
changed, but the rooms depend on the first six.

| What didn't fit                                                                 | What the game does                                                                                                           |
| ------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| Going down a dimension has to be useful, but 2D is only a part of 3D            | Nova is thinner in lower dimensions and fits through smaller gaps (4.2)                                                      |
| 2D is seen from the side. Before, it was seen from above, like a map            | From the side, so there is an up to find                                                                                     |
| Gravity can be flipped. Before, there was none                                  | Things fall from 2D on. A line has no down                                                                                   |
| There are timing puzzles, but no timer                                          | Time moves one beat with each step (4.5)                                                                                     |
| Turn lines paths up "like an optical illusion", but everything is real geometry | Turn changes which slice Nova keeps when he goes flat, so the path really is joined                                          |
| Phase passes through layers, but the slider already moves Nova through them     | The slider moves him where there is room. Phase makes him one layer thin, for gaps that are too tight                        |
| Four powers and limited shifts are a lot to count                               | Most rooms give one power or none, and every stage leaves something to spare                                                 |
| One power button, but some fights need two powers                               | A power works only in its own dimension, so combining them costs shifts                                                      |
| A boss door opens with all of a world's map pieces                              | There is no door in the rooms. Each room opens when the one before it is done, so nobody gets to a boss with a piece missing |

### Replaced, so nobody brings it back

| It was once                                                | Now, since 26 December 2026                                                                          |
| ---------------------------------------------------------- | ---------------------------------------------------------------------------------------------------- |
| A browser game on the website Khelghar                     | **[Decided]** An Android app with a repo of its own and no website. A Play Store release comes later |
| Deep space, dark glass, polished and stylized              | **[Decided]** Five realistic places (section 8)                                                      |
| Three.js, with Tone.js for music and Howler.js for effects | **[Decided]** All of it in Godot. The sound files are made by our own scripts (9.5)                  |
| Khelghar's coins                                           | **[Decided]** Coins of the game's own, earned by watching ads (7.7)                                  |
| Khelghar's accounts, rooms with friends and voice chat     | Gone with the site. See choice 4                                                                     |

## What is built

Check here before assuming something exists.

| World    | Rooms                                                                                                                                                                                                                                                                                                                      | Guardians                                                                                     |
| -------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| The Line | Ahead, Count with it, Right behind it, There and back, The key that kept going, Hold still, Two lamps, A gap in time, A push from behind                                                                                                                                                                                   | The Follower (small), The Blinker (small), The Keeper of the Line (big)                       |
| The Flat | There is an up, Thinner than a door, A line has no down, The pocket, Two windows, The other floor, Two floors, When down changes its mind, The floor that forgets                                                                                                                                                          | The Hedge (small), The Press (small), The Folded King (big)                                   |
| The Deep | Off the page, The slit, What the page hides, High and thin, Two blades, The room turns, One for each way, The lamp that faces you, The lighthouse                                                                                                                                                                          | The Locksmith (small), The Weathervane (small), The Watcher (big)                             |
| The Open | Something passing through, The floor next door, Two of them, One layer thick, A hill in another layer, The closed box, A key in a jar, The box with a door, From box to box, Pushed next door, Between, Thin, and again, The gap that wanders, Carried, Wide and thin, One of each, Upside out, Hold it, turn it, The seam | The Drifter (small), The Nest (small), The Sieve (small), The Echo (small), The Builder (big) |

Also in: the guide for new players, the main menu, a pause menu, settings and how to play, all four powers, peeking, undo, stars,
hints that light up when you are stuck and play as clips, a spoken story line before every room, the comic scenes, both endings, the
scrolling map, free play, the music and the sound effects, and a save on the phone.

Not in yet: ten more rooms, two for each place (asked for by the owner on 26 December 2026), coins and ads,
co-op, bonus rooms in 5D and up, levels put together by a tool, a credits page, a setting for less movement, and a layout for left-handed players.

**[Built]** Numbers the game had to pick:

- **Pause holds four steps.** With three, the Keeper left no room for a mistake.
- **Phase lasts until Nova leaves 4D.**
- **A star for moves** asks for the best there is plus 15 percent. The third star counts shifts and powers together and asks
  for the fewest there are.
- **The hint button lights up** after a minute without getting closer, or after two restarts.
- **The picture steps down by itself** when the game runs slower than about 45 pictures a second.

### Code map

`game/` is the game in Godot 4.7, built as an Android app. The rules and rooms are written and proven in `rules/`; `pnpm godot`
writes them to `game/data/rooms.json`, together with walks that check the GDScript rules act for act.

| Part                                       | What it does                                                                                  |
| ------------------------------------------ | --------------------------------------------------------------------------------------------- |
| `rules/src/room.ts`                        | What a room is made of, and how the short form is filled in                                   |
| `rules/src/rules.ts`                       | One act in, the next state out: steps, shifts, powers, beats, what catches him                |
| `rules/src/solver.ts`                      | The best way through a stage, and every place he can get to                                   |
| `rules/src/rooms/`                         | The rooms and their stories, one file for each world. `pnpm par` prints what the solver finds |
| `rules/src/play.ts`                        | Stars, hints, the save                                                                        |
| `rules/src/guide.ts`, `menu.ts`, `free.ts` | The practice rooms, the walk behind the main menu, and free play                              |
| `game/src/ui/`                             | The screens: rooms, map, scenes, menus, the guide                                             |
| `game/src/view/`                           | What is drawn, easing towards what the rules say                                              |
| `game/tools/`                              | Makes the places, sculptures, story pictures, music, effects and voices                       |

**To add a room:** write it in `rules/src/rooms/` with an `id` that will never change, say in `needs` what it is about, run
`pnpm par`, copy the numbers into `par`, and run the tests. They fail if it can't be done, if `par` isn't the best, if it can
be done without what it `needs`, if it leaves nothing to spare, or if there is a place that traps him.

- **Drawing:** every shader works out its own light in one pass (`shaders/real.gdshaderinc`). No lamps, shadow maps,
  glow or other full-screen passes, because those are what a phone can't afford. The shadows on a floor are worked out
  from the room's own blocks into one small picture (`src/view/shades.gd`).
- **The look** is sculpted and lit beforehand (`tools/sculpt/README.md`): stone, places and everybody in them. The story
  scenes are photographs of the same actors (`tools/scenes`).
- **Places:** lit once in Blender and only looked up in the game (`tools/places/README.md`, `src/view/scenery.gd`).
  `Look.place` in `src/view/look.gd` says which chapter gets which.
- **Three pictures:** low, medium and high (`src/settings.gd`). See 8.7.
- **Hints:** `src/rules/solver.gd` first heads back to the known best way, then looks for a better one for a moment, on
  a thread of its own. `src/ui/demo.gd` plays the clip in the room itself, from where the player is. Nothing of it counts, and it
  stops before the winning step.
- **The guide:** `src/ui/lesson.gd` is one thing to learn, with a test for having done it. `lessons.gd` lists them for the
  three practice rooms (`guide_screen.gd`) and for the rooms where something is new, and `coach.gd` shows them.
- **The ending:** the scene `end` asks what becomes of the walls. `tear` and `leave` each have a scene of their own and change the
  borders on the map.
- **Free play:** `src/ui/free_screen.gd`, open once the room in `FREE_AFTER` (`rules/src/free.ts`) is done.
- **Tap to move:** `src/ui/walker.gd` finds the way to the tapped place, with steps only and never into something that would
  catch him.
- **Voices:** one recording for each line in `audio/voice`. `tools/voice.py` writes the script and `tools/voice_cut.py` cuts
  recordings apart. `Sound.say` takes over from what is being said, and `Sound.remark` waits for its turn.
- **Tests:** `tests/run.gd` (rules and rooms), `hints.gd`, `hands.tscn` (buttons and screens), `voices.tscn` (every line has
  its recording), `guide.tscn` (plays the guide by doing only what it points at), `speed.tscn` and `shots.tscn` (screenshots).
- **Builds:** `.github/workflows/app.yml` puts the Android app and a smaller one on the branch `builds`, and a browser version
  that no site shows. The smaller app and the browser version run on the engine that `engine.yml` builds from Godot's source.

## 1. High concept

**[Decided]** The title is **Nova Shift**: Nova, and what he does. See choice 1.

> One room. Four ways to exist in it. You are locked in as a cube, but a line could slip out.

Every level is one open room, and that room is real in 1D, 2D, 3D and 4D at once. Fold down to a line or unfold into the
fourth dimension, and the same room becomes a different place with a different way out. You get only a few changes, so the puzzle
is knowing which one, where and when.

The game calls a change of dimension a **shift**. Going down is **folding**, going up is **unfolding**.

| At a glance |                                                                                               |
| ----------- | --------------------------------------------------------------------------------------------- |
| Genre       | Spatial puzzle, one room at a time                                                            |
| Modes       | Single player: story levels, and free play in an open world. Co-op for two comes after launch |
| Setting     | Five realistic places. No Nepali theme                                                        |
| Size        | About 50 handmade levels at first, maybe more than 1000 later                                 |
| Pressure    | None from the clock. Moves, shifts and powers are counted, time is not                        |
| Platform    | Android. It has to run smoothly on any phone. A Play Store release comes later                |

### Design pillars

1. **The maths is the magic. [Decided]** Everything you see and do follows from real geometry. If a trick
   can't happen in a real slice of space, it isn't in the game.
2. **Think, then shift. [Decided]** Shifts are few. The best moment is the pause before you spend one.
3. **Down is as strong as up. [Decided]** Losing a dimension is a power, not a punishment.
4. **Teach with rooms, not words. [Decided]** The player finds each rule by using it.
5. **Nothing hits you unseen. [Decided]** Every danger shows itself first, and the game says what caught you.
6. **Quiet awe. [Proposed]** The game is calm and never scolds. The wonder comes from watching space open.

## 2. Story

### 2.1 Premise

**[Decided]** You are Nova, a tiny spark of light, and you live on a single line. Everything you know is
ahead of you or behind you. You have never heard of "up". (In this document and in the game, Nova is "he".)

Then a crack appears. Through it, for a moment, you see a world that is flat and wide. You push, and level by
level you get through.

Every world you reach believes it is the whole universe. Every world has a guardian at its edge who wants
things to stay as they are. And every time, you find one more direction.

**[Built]** What it is about: curiosity, and how small a world feels only after you have left it. The first
three guardians aren't villains. They are afraid. The fourth is waiting to be proved wrong.

### 2.2 The four acts

**[Decided]** The shape of the story, the four guardians, the flat creatures and the ending. **[Built]** The world names, and
everything in italics.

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

**[Built]** Neither answer is the right one, and the game doesn't judge. Each has its own short last scene, and
each leaves its mark on the level map: the borders between worlds dissolve into light, or one bright crack
stays in every wall. You can choose again from the map.

### 2.4 How it is told

**[Decided]**

- **A comic for every new world.** When Nova breaks into a dimension, a short comic-style scene plays.
- **One or two lines before every level.** Each room has its own small reason: something he saw, something he found,
  someone in the way, and an end point to get to.
- **It is spoken,** so that it feels like playing with somebody human (9.4).
- Never long text.

**[Built]**

- There is one more scene before the Builder, one for the last choice and one for each ending.
- **You set the pace.** Tap for the next panel, or skip. Seen scenes can be replayed from the map.
- **The line before a level is a small hook.** It hints at the mood, never at the answer, and the room starts without waiting
  for a tap.
- **The rules are the story.** The flat creatures laugh because there really is no depth in their world. What a creature says about
  its world is always true of that dimension.
- **Winning is a way through, not a kill.** No guardian dies. Each one breaks open, and the opening is the door to the
  next world.

The idea of worlds with fewer dimensions goes back to Flatland, Edwin Abbott's 1884 book. The characters, places
and words here are our own.

### 2.5 Nova

**[Decided]** Nova is a small glowing creature. He is not fully human, and he is never just a box. Each world gives
him a new form:

| World | What he is                                      | In the game **[Built]**                                              |
| ----- | ----------------------------------------------- | -------------------------------------------------------------------- |
| 1D    | A dot of light                                  | Only his own fire, which blinks                                      |
| 2D    | A flat shape, as if cut from paper              | The same creature, pressed almost flat and seen from the side        |
| 3D    | A solid little figure                           | A small ember salamander on two legs, with a crest, gills and a tail |
| 4D    | A shimmer who seems to be in two places at once | His body, with faint copies in the layers next to it                 |

**[Built]** What makes him one character in four bodies: the fire, the bright eyes and a wisp of light that trails behind him.
He breathes, looks about, and settles when you stop to think.

"Two places at once" is real. In 4D his body reaches one layer each way along the hidden direction (4.2).

## 3. Core loop

**[Built]**

1. **Look.** The whole room is in view in the dimension you are in. Find the green light and what blocks it.
2. **Peek.** Preview another dimension for free, and see what would change.
3. **Plan.** Pick the spot and the order. Shifting in the wrong place wastes the shift.
4. **Shift.** The room folds or opens around you.
5. **Move.** Slip through, step around, use the power this world gave you, reach the light.
6. **Collect.** Nova finds a piece of the map and the way ahead lights up. Come back for the stars.

The feeling to aim for, in order: "that's impossible", "wait, what if I were flat", "of course".

## 4. Mechanics

### 4.1 The world is one, the view is a slice

**[Decided]** Everything in a room has a position with one number per axis. The dimension you are in decides which slice of the
room you see and move in. A shift changes the slice; it never loads another level. There may be up to eight axes, for bonus
rooms (7.2). The game has four today.

**[Built]**

- Positions are whole numbers on a grid and Nova moves one step at a time, so the solver can try everything.
- The axes, in order: left and right, up and down, near and far, and the hidden one.
- In dimension `d` Nova can move along the first `d` axes. On every other axis he stays where he is.
- You see and touch only what crosses your slice. The rest is still there when you come back. The way out and the keys leave a
  faint mark even outside it.
- Gravity pulls along the second axis, so it exists from 2D on. In 1D nothing falls, which makes folding to a line a way to
  cross open space.
- Falling never hurts. Nova lands on whatever is below him. If nothing is, the step isn't taken.

### 4.2 Your body is the key

**[Built]** The puzzles depend on this rule. The owner hasn't been asked about it on its own.

Nova is wide only along the axes he is in, and thin along the rest. That is what a body of that dimension really is, and it
turns every shift into a trade:

| Shift | What you gain                                   | What you give up             |
| ----- | ----------------------------------------------- | ---------------------------- |
| Down  | You are thinner, so you fit through narrow gaps | A direction to move in       |
| Up    | A new direction, so you can go around things    | You are wider, and need room |

Without it, going down would never solve anything: the 2D slice is part of the 3D one, so any path you can
walk in 2D you could also walk in 3D.

- On the grid, he reaches one cell to each side along an axis he is in, and only his own cell along the rest.
- Unfolding works only where the wider body fits. If it doesn't, nothing happens and no shift is spent.

### 4.3 Shifts, moves and stars

**[Decided]**

- Each level gives you a limited number of shifts, about three.
- Moves are counted. There is no timer.
- Fewer moves and fewer shifts earn more stars.

**[Built]**

- You win when you reach the light. A shift isn't a move.
- Three stars: one for finishing the room, one for few moves, one for few shifts and powers.
- Undo and restart are always there. Undo gives shifts and powers back.
- Peeking is free, and so is a shift that is refused.
- A gate never shuts on Nova. What catches him puts him back at the start of the stage with every shift and power back, so
  nobody can get stuck.

### 4.4 The puzzle vocabulary

**[Built]** Rooms are made from a small set of pieces, and the depth comes from combining them.

| Piece        | What it does                                                | What it asks of you                                       |
| ------------ | ----------------------------------------------------------- | --------------------------------------------------------- |
| Wall         | Blocks your line or your plane                              | Unfold, and go over or around                             |
| Slit         | A gap too thin for a solid body                             | Line up with it, fold to 2D, slide through                |
| Pinhole      | A gap too thin for a flat one                               | Line up, fold to a line, thread it                        |
| Gap          | Nothing below to land on                                    | Find another way over, or fold to a line and glide across |
| Key and door | The key opens the door, and may sit where you can't fit yet | Be the right shape to reach it. A key can move about      |
| Gate         | Opens and closes on the beat                                | Count, or pause time                                      |
| Light        | A pulse on the line that burns and goes dark                | Pass while it is dark, or hold it there                   |
| Moving block | Goes from place to place and shoves you along               | Follow it, ride it, or stay out of its way                |
| Turning down | Down turns over by itself on a count                        | Be under something solid when it does                     |
| Beam         | A guardian's light that catches you                         | Stay on its blind side, or turn the room                  |
| Closed box   | Shut on every side in 3D                                    | Go through the layers until it is gone, walk, come back   |
| Ball         | Grows and shrinks from layer to layer                       | Read it like a gauge of where you are                     |
| Plate        | Opens a wall while somebody stands on it                    | Send your echo to stand there                             |

A key seen only in 2D can't exist, because whatever is in the 2D slice is in the 3D one too. So keys hide by being out of
reach, not out of sight.

### 4.5 Four worlds, four powers

**[Decided]** Each world plays in its own way, and in each one Nova learns a new power. He keeps what he has learned,
and the last boss needs all four powers together.

| World | How it plays                                                                                     | Nova's new power                                                                             | Mixed with  |
| ----- | ------------------------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------- | ----------- |
| 1D    | Forward and back only. Timing puzzles: gates that open and close, blocks that slide              | **Pause:** hold time still for a moment                                                      | Nothing yet |
| 2D    | Seen from the side, with floors and ceilings                                                     | **Flip:** turn gravity over and walk on the ceiling                                          | Pause       |
| 3D    | Depth, and a room you can turn                                                                   | **Turn:** rotate the world so that paths which look broken line up, like an optical illusion | Flip        |
| 4D    | The same room in layers. A slider moves Nova through them. A wall in one may be gone in the next | **Phase:** pass through slices                                                               | Everything  |

**Each power bends the newest thing in Nova's world.** On the line all he has is before and after, so he bends time. In the Flat
he has just met up and down, so he bends gravity. In the Deep it is the view, and in the Open the walls between the layers.

**[Built]** How each one works:

- **Time moves in beats.** Every step is one beat, and everything that moves by itself moves on the beat. Waiting is a move too.
  So there are timing puzzles without a clock.
- **Pause** holds everything but Nova for four steps.
- **Flip** swaps up and down for Nova, and he falls to the other side.
- **Turn** rotates the room by a quarter. After it, a different direction is "depth", so a different slice is waiting when you go
  flat. A dashed sheet shows which slice you would keep.
- **Phase** makes Nova one layer thin, where he normally fills three, until he leaves 4D.
- **Each power belongs to its dimension,** because there is one button **[Decided]** and it does what the dimension you are in can
  do. What a power has done lasts when you shift: time stays held for its steps, gravity stays turned over, the room stays turned.
- **Powers are limited in each room** and counted apart from shifts.
- **A power arrives alone.** The first room with it needs nothing else.

- **What the game does differently:** few rooms mix powers yet. The Watcher, the Builder and Hold it, turn it do.

**[Proposed]** Lean on mixed powers in the rooms that are added. Pausing on the line and then unfolding while the gates are still
frozen is the deepest idea here, and the least used.

## 5. Controls

**[Decided]**

| Action                     | Phone                                            | Computer            |
| -------------------------- | ------------------------------------------------ | ------------------- |
| Move                       | Joystick on the left, or tap to move (a setting) | Arrow keys          |
| Use the power              | One big button on the right                      | Space               |
| Change dimension           | Swipe up or down                                 | 1, 2, 3, 4          |
| Move through layers, in 4D | Slider on the right, under the thumb             | Q and E **[Built]** |

The left thumb is where Nova goes, the right thumb is what he is.

**[Built]**

- **Swipe up to gain a dimension, down to lose one.** A longer swipe skips one, and still counts as one shift.
- **The swipe is also the peek.** Drag slowly to look, and slide back to change your mind. On a computer, hold the number.
- **The marks for the dimensions** at the top left are buttons too.
- **Moves are clean steps,** one cell at a time, and repeat while held. Nova climbs one step by himself. There is no jump to time.
- **Waiting a beat:** pull the stick down in 1D and 2D, press Wait a beat, tap Nova when tap to move is on, or press the down arrow.
- **Drag sideways to lean the view** in 3D and 4D.
- **The slider** shows which layers are open and which ones something dangerous is in.
- **Upright or sideways:** the game plays both ways. Long rooms are bigger sideways, and the game says so.
- Undo, restart, hint and menu stay at the top.

**[Proposed]** A mirrored layout for left-handed players, and a button that turns the game sideways.

## 6. Onboarding

**[Decided]** The game teaches the dimensions, by playing and not by reading.

- **A guide before the story.** Somebody who has never played is led through it first.
- **The story starts on the line,** where there is only left and right. The 2D shift comes with the first wall you can't pass.
- **Every dimension opens the same way:** a small room of its own and a hint of one line.
- **Between worlds, Nova's story moves on.** A few seconds, never a wall of text.
- **4D is where people get lost,** so it is taught in three beats. Watch: a shape passes through and grows and shrinks. Touch: push the
  slider and see the shape change. Move: only now step there yourself. A small shadow of the whole 4D object stays on screen.

**[Built]**

- **Three practice rooms:** walk to the light, change dimension over a wall and through a hole, and use a power. On the way he
  tries Undo and Hint. One thing at a time, with a finger that shows where to press, and it waits until he has done it. It can be
  skipped, is never shown twice, and can be played again from How to play.
- **Every new thing is taught where it first appears,** in the same way: waiting, each dimension, moving through depth and
  layers, and each power. For what only helps in one place, the finger comes when he has stood there a while.
- **What the game does differently in 4D:** the first room joins the three beats, since the ball there changes only as Nova goes
  through the layers. Instead of a shadow of the whole object, rings show how big a ball will be one layer over, and the slider
  shows the room as a stack of layers.

**[Proposed]** A teaching room holds a single idea, and the solver shows it can't be solved without that idea.

## 7. Progression and level design

### 7.1 Room philosophy

**[Decided]** No mazes. Each level is one open room: platforms with gaps, walls and locked
doors. One room, one puzzle, all of it visible at once. The player should never be lost, only stumped.

"All of it" means all of the room in the dimension you are in. What lies outside your slice stays hidden until
you shift or peek.

### 7.2 The journey

**[Decided]** The game has three layers: **worlds, chapters and rooms.**

- Each dimension is a world, made of several chapters.
- Each chapter ends in a **small boss.**
- The **big boss** waits only at the very end of its world.
- So the game can grow: new chapters slot in before the big boss, from about 50 levels at the start towards 1000 or
  more, and the ending of each world stays where it is.

**[Built]** The four worlds, with ten chapters in all:

| World | Levels   | The world in one line         | Chapters | Rooms, small bosses, big boss | Big boss, see 7.3      |
| ----- | -------- | ----------------------------- | -------- | ----------------------------- | ---------------------- |
| 1D    | 1 to 12  | "There is only ahead"         | 2        | 9 + 2 + 1                     | The Keeper of the Line |
| 2D    | 13 to 24 | "There is an up"              | 2        | 9 + 2 + 1                     | The Folded King        |
| 3D    | 25 to 36 | "Step off the page"           | 2        | 9 + 2 + 1                     | The Watcher            |
| 4D    | 37 to 60 | "The walls were never closed" | 4        | 19 + 4 + 1                    | The Builder            |

A chapter is about six levels: four or five rooms around one idea, then its small boss. Every chapter has a name, a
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
- If the bosses leave too few easy rooms, add rooms instead of cutting bosses.
- Bonus rooms in 5D and up are rare treats that unlock after each world. That they are rare is **[Decided]**. The rules
  have four axes today, so these need new ones, and their rooms have to be small for the solver.

One thing to get right in the 1D world: on a line, nothing can ever get past anything else, however well you
time it. So gates must open, and a sliding block must leave the line for a while or be followed. A block that only slides
back and forth on the line would shut it for good.

### 7.3 Boss fights

**[Decided]** Four guardians, one at the very end of each world. These are the big bosses; the small ones that close each
chapter are in 7.2. Each fight is built on the power Nova has just learned, and
each ends with the guardian breaking open into the next dimension.

**1. The Keeper of the Line (1D).** It fills the way ahead and fires pulses along the line, which burn and go dark. Pause time
while a pulse is dark, walk through it, and touch the crack. It takes three touches, and each time the Keeper is closer and
faster. On the last, the line itself splits open, and there is 2D.

**2. The Folded King (2D).** Pleated bronze round one eye, sure that 2D is all there is. He turns the room over on a count
of six steps, and the count is always on screen. The whole room fits a phone held upright. First he carries you over a
gap on the ceiling, then he shakes the room and only a Flip of your own lasts, and last you fall onto a ledge and fold to
a line, which has no down for him to turn over. You go in through the slit he leaves.

**3. The Watcher (3D).** A giant floating cube with an eye on every face, but it sees only from the faces that point at
you. Turn the room to stay out of its sight, creep round to the blind side, and at the end flip gravity to reach the weak spot
on top. Then it cracks open into 4D.

**4. The Builder (4D).** The one who made every wall. Not evil, only testing Nova. Four rooms, one from each world and in order,
and together they ask for every power. Winning leads to the choice in 2.3.

**What the game does differently:** the Watcher was to be hit on all six faces. It has three stages instead, so that the
fight doesn't drag.

**[Built]** What keeps them fair:

- **Bosses move in beats too.** "Faster" means more cells for each step Nova takes, never faster fingers. Thinking is always
  allowed.
- **A pulse has a dark moment,** because on a line nothing can pass through anything else, not even something frozen.
- **Being caught costs ground, not the fight.** Nova is put back to where that stage began, and stages already won stay won.
- **Each stage is its own small puzzle** with its own shifts and powers, so a mistake early on can't spoil the end.
- **The solver plays them,** like any room.

**[Decided]** Nothing may catch Nova unseen. A step that would get him caught is marked with a red arrow before he takes
it, a line shows where he will land when down turns over, the whole room is in the picture, and when he is caught the
game shows it happen and says what did it. A guardian's light is solid red where it looks now and dashed in white where it looks
next.

### 7.4 Rewards

**[Decided]** Finishing a level always unlocks something. In each level Nova finds a **map piece**, and it lights up
on the map. When he has all the pieces of a world, its boss door opens.

**[Built]**

- The piece is found at the goal. Taking it is the moment the level is won.
- A room opens when the one before it is done, and stays open. So there is no door to see, and whoever reaches a
  boss has every piece before it.
- Stars never lock anything. They are for pride.
- No room is a dead stop. Hints help anyone through, and a room finished with hints gives its piece and its stars all the same.

**[Proposed]** Each piece shows a bit of the world's own picture, so a finished world is also a finished image.

### 7.5 The level map

**[Decided]** The levels sit on one long path that you scroll up and down, with a stretch for each dimension. You
always see where you have been, where you are and that there is more ahead. The look is our own: the scrolling path
is a common pattern, but no art, names or layout come from another game.

**[Built]** You start at the bottom and climb, and the path itself obeys the world it runs through:

| Stretch      | What the path does                                    |
| ------------ | ----------------------------------------------------- |
| **The Line** | A single straight thread                              |
| **The Flat** | Climbs left and right in square corners               |
| **The Deep** | Swings from side to side in curves                    |
| **The Open** | Pieces of the path are gone, and come back further on |

- **Rooms** are circles on the path with their name, map piece and stars. The next one is lit and Nova stands beside it.
- **Borders** are walls right across the map, one at the end of each world. Beating the big boss cracks them, and the
  ending changes them (2.3).
- The map opens at your newest room. Seen story scenes can be watched again from it.
- **Nothing but puzzles stands in the way:** no lives and no waiting.
- The path is built from the list of rooms and drawn one stretch at a time, so it can grow.

**[Proposed]** For when there are many more rooms: clearings with the chapters' names, a short list to jump by chapter, and a soft
"new" glow on chapters that were added.

### 7.6 Difficulty curve

**[Decided]** "Chill for the lower level and then tricky later on", in the owner's words. An early prototype was too hard, because
it combined ideas before each had been met alone.

**[Built]** The curve is a staircase, not a ramp. It climbs through a chapter, peaks a little at the small
boss, then drops so the player can breathe. The big boss is the highest step of its world.

Rules for whoever builds rooms:

- **One new thing at a time.** A new idea arrives alone and gets easy rooms before it meets another idea.
- **One dial at a time.** From one room to the next, raise one of these: a new idea, more shifts, or less to spare.
- **No dead ends.** No place you can get to cuts you off from the goal. Only running out of shifts or powers can, and
  undo gives those back. The tests check this for every room.
- **Bosses are exams, not surprises.** Each combines what was taught and brings nothing new.
- **Something to spare.** Every stage gives at least one shift or power more than its best way needs.
- **Reward the climb.** The first room after a boss is easy again.

### 7.7 Hints

**[Decided]** When you have been stuck for a while, the hint button lights up. Nothing opens by itself: asking
is the player's choice. A hint is a short clip that shows how to do it.

**[Decided]** Extra hints cost coins, and players earn coins by watching ads from Google. While the game is being tested, hints
are unlimited.

**[Built]**

- **The first hint in a room says the idea,** and then plays the next stretch of the way from exactly where the player is, with a
  finger on the controls. Then it is the player's turn. Asking again shows the next stretch.
- **When the room can't be finished** from where you are, the hint says so and points to undo.
- Coins and ads aren't in the game yet. Until they are, every hint is free. How many are free, what an extra one costs and what
  an ad earns are picked when they are built.

**[Proposed]** What keeps it fair:

- **The first hint in every room is free,** so nobody who is stuck has to stop.
- **An ad plays only when the player asks for one,** to earn coins. Never before a room, after a room or in the middle of one.
- **The price is on the button** before it is pressed. When there is no way on from here, the hint says so and costs nothing.
- **Coins buy hints and nothing else.** Rooms, stars and the ending never depend on them.
- **Without internet the game still plays.** There are no ads then, but free hints and coins already earned work.

### 7.8 The road to a thousand

**[Decided]** The game grows by adding chapters before each big boss (see 7.2).

**[Built]** Saves keep a fixed id for each room, so nothing shifts when rooms are added.

**[Proposed]** What growing must not break:

- **Nobody should have to clear hundreds of rooms on a line before seeing 2D.** The chapters from launch are the main
  road, and only they are needed for the big boss. Later ones are extra and free to skip (choice 3).
- **Worlds don't grow evenly.** A line has few ideas in it, so the Line gets few new chapters. Most of the growth goes to
  the Deep and the Open, where powers and dimensions combine.
- **A new chapter is a small release of its own:** a name, an idea, about five levels, a small boss and a few lines of
  story, spoken.

### 7.9 Levels put together by a tool

**[Decided]** Most of the levels on the way to 1000 are put together by the game's own tools, from pieces made by hand. Not built
yet: every room so far is made by hand.

- **Building blocks.** A level is assembled from small handmade pieces: a gate, a moving block, a gravity switch, a slice
  wall. In time there are a few hundred of them.
- **Rules for each chapter** say which pieces fit together and how many kinds a level may use. Early chapters
  mix two kinds, later ones mix four.
- **A solver bot plays every level.** If it can be beaten, the level is kept. If not, the generator shuffles the pieces
  and tries again.
- **Special levels stay handmade:** every boss, small and big.

**[Proposed]** How to go about it:

- **A piece** has one clear job, marked openings on its sides, tags for its dimension, power and difficulty, and a small test of its
  own.
- **Lay the way first.** Start from a solution that needs the chapter's idea, and place pieces along it. Then add what misleads, but
  nothing that traps the player.
- **Beatable isn't the same as good.** Throw a level away if it can be solved without the chapter's idea, if it nearly
  copies another, if the same few steps repeat, or if part of the room is never needed and doesn't even tempt. Then a person plays
  what is left and picks the best.
- **Before a release, never while someone plays.** The chosen levels are saved like any other room. Everyone gets the same ones, and
  no phone has to run the solver to make a room.
- **Every level remembers how it was made,** so it can be made again, or found if a piece turns out to have a fault.

### 7.10 Free play

**[Decided]** A separate mode beside the levels: one big open world where you can go anywhere and switch to any
dimension. You start from a big world map.

**[Built]**

- **The fantasy:** the levels ask "can you?". Free play asks "what's over there?".
- **One continuous place.** The Line, the Flat, the Deep and the Open are joined up, one after the other.
- **No limits.** Nothing is counted, and nothing can be lost.
- **Reasons to wander:** 24 lights to find and seven people to meet, the four big bosses among them, at rest after their fights.
- **The map** shows the whole place from above, with eight landmarks to go back to at any time.
- All four dimensions are there from the start. Pause doesn't work, since nothing moves by itself.

**[Decided]** Free play opens after the last boss, the Builder. By then players have had 4D's gentle lessons, and have fought all
four bosses before meeting them at rest.

**What the game does differently:** it still opens after the first boss, the Keeper of the Line, until `FREE_AFTER` in
`rules/src/free.ts` says `builder`. Take this paragraph out in that change.

### 7.11 Co-op, after launch

**[Decided]** The game launches as single player. A co-op mode for two players is planned after launch.

**[Proposed]** Everything below.

**The fantasy: "I can see it, you can reach it."** Two players share one room, each stuck in a different dimension.
The one in 2D is facing a wall. The one in 3D can see the way around it, but is too wide for the slit where the key
lies. Neither can finish alone, so the real puzzle is explaining what you see to someone who can't see it.

- **What each one gets.** The player in the higher dimension has the overview and more ways to move. The player in the
  lower one fits where the other can't. Both must matter in every room.
- **You look strange to each other, and it's true geometry.** To the player in 2D, a partner in 3D is a slice of light
  that appears from nowhere, changes shape and is gone.
- **Swapping.** Later rooms give the pair a few shared shifts, so who goes where becomes part of the plan.
- **Who the second player is:** another spark, the one who came through the crack Nova may have left at the end.
- **Pointing:** a tap places a marker that the other sees wherever it crosses their slice. Every room has to work with
  pointing alone, without talking.
- **Its own rooms.** Co-op gets a small set made for two, and the solver checks that neither player could do it alone.
- **A bot as partner,** so nobody needs a friend at hand.

Two things to settle when it begins: how the phones find each other (choice 4), and whether a beat passes when both have
moved or whenever either does.

## 8. Art direction

### 8.1 Vision

**[Decided]** Realistic graphics, in realistic places. The owner turned down ten stylized looks, then approved all five realistic
ones on 26 December 2026. Different levels have different looks, a chapter goes with its place, and more places may be added.

**[Decided]** It has to run smoothly on any phone. Where looks and speed collide, the picture gets lighter (8.7).

**[Built]** The picture to hold in mind: **a small living fire in a vast, quiet, beautifully made place.** The place is real, and
the room in it is plain, so the puzzle can always be read.

### 8.2 Places

**[Decided]** The five places, and that chapters follow them. The owner left it to us which chapter gets which, so that part and the
light are **[Built]**.

| World       | Place        | Its two lights                             |
| ----------- | ------------ | ------------------------------------------ |
| 1, the Line | Desert ruins | Late sun, then dusk                        |
| 2, the Flat | Old forest   | Morning sun through leaves, then mist      |
| 3, the Deep | Marble court | Noon, then evening with lanterns           |
| 4, the Open | Pebble beach | Bright day, then storm light               |
| 4, the Open | Snow and ice | Clear day, then night with northern lights |

The menu stands in the marble court, and free play in the snow at night. The map and the story pictures show the same places.

### 8.3 Materials and characters

**[Built]**

- **Platforms** are pale cut stone, laid in blocks that can be counted.
- **Glass** walls let you see what is behind them and still read as solid.
- **Guardians** are old, heavy things with eyes: bronze pleats, a hedge that looks back, a block with a brow, a tall stone builder.
- **The way out** is a green crystal that lights the stone round it.
- **Nova** is the one warm living thing. Everything else is still; he is always moving a little.

### 8.4 Colour and light

**[Built]** Colour always means something, whatever the place:

| Role                     | Colour       | Also told by                           |
| ------------------------ | ------------ | -------------------------------------- |
| Nova                     | Ember orange | The only thing that is alive with fire |
| The way out              | Mint         | A crystal that glows                   |
| Keys and doors           | Amber        | The key's shape                        |
| Danger                   | Rose red     | Arrows, and solid against dashed lines |
| What you can't touch yet | Chalk white  | Dashed outlines                        |

- Colour and brightness are never the only clue.
- Each place has its own sun and sky, and Nova's fire lights the stone near him.
- The puzzle must never be lost in the dark, or in the detail of the place behind it.

### 8.5 How each dimension looks

**[Decided]**

| Dimension | View                                                                     |
| --------- | ------------------------------------------------------------------------ |
| 1D        | One glowing line. Things on it are brighter the closer they are          |
| 2D        | A side view, like a drawing you can walk in                              |
| 3D        | A full 3D scene with a camera you can turn                               |
| 4D        | A 3D slice of the layers. Things grow and shrink as they pass through it |
| 5D and up | The same 3D slice, with faint shadows of what lies outside it            |

**[Built]** The camera is level with the line in 1D, square to the page in 2D, and leans in from above in 3D and 4D. The whole
room is always in the picture, except in free play.

What keeps it honest: a ball of radius `R` whose centre is `w` away along the fourth axis shows as a ball of radius
`sqrt(R² - w²)`, and is gone once `w` is more than `R`. A straight-sided block doesn't change size: it is there, then gone. So
rooms that teach 4D use balls.

### 8.6 The shift: signature effect

**[Decided]** Every shift plays a short animation of the world folding or unfolding.

**[Proposed]** This is the moment people will remember, so it deserves more care than anything else that moves:

- **Folding down.** The direction you are losing closes like a fan, and Nova flattens with it: figure to paper, paper to dot.
- **Unfolding up.** Nova stretches first, as if waking, and the room swings out of a thin seam of light.
- When you go down, whatever lies outside the new slice fades away. It must not be squashed onto the slice, which
  would show things that aren't there.
- **The powers** get a look of their own, smaller than the shift: dust hangs still for Pause and falls upwards for Flip, the room
  swings round heavily for Turn, and Nova's outline slides apart and closes again for Phase.

### 8.7 Three pictures, one game

**[Decided]** The player can choose low, medium or high.

**[Built]**

- **Low** has fewer pixels, plain stone and no mirrors. It runs smoothest and saves battery.
- **Medium** is where a phone starts.
- **High** has every pixel, the smoothest edges and polished floors that mirror the place.
- **Automatic** is the default. It goes one step down by itself when the game runs slowly, and remembers it on that phone.
- The way through a room looks the same in all three. Only the finish changes.

### 8.8 Interface

**[Built]** Quiet and thin, at the edges. The room is the interface.

- **At the top left:** the room's name, moves, shifts left as small folded maps, and the dimensions, with those this room doesn't
  have dimmed.
- **At the top right:** undo, restart, hint and menu.
- **The power button** is the one bold control. Its symbol changes with the dimension, and dots round it show the uses left.
- **The hint button** glows slowly when you are stuck. It never bounces or nags.
- Text is plain and in sentence case.

### 8.9 Quality bar

**[Proposed]**

- A still from any room should look good enough to hang on a wall, and a new player should be able to point at the
  way out of it.
- When a phone can't keep up, dust and mirrors go first. Shapes, edges and light on the path never go.
- A setting for less movement, in which a shift is a plain fade and nothing shakes. The code has the switch, but no setting turns it
  on yet.

## 9. Audio direction

### 9.1 Vision

**[Decided]** Every world has a sound of its own, and all of it is original, with no lyrics. The music grows as Nova's world grows:

| World | What you hear                                                       |
| ----- | ------------------------------------------------------------------- |
| 1D    | A single simple note                                                |
| 2D    | A melody                                                            |
| 3D    | Full music                                                          |
| 4D    | Strange, layered music, as if it were playing in two places at once |

**[Built]** It is one tune all along. The lonely note on the Line has the tune's rhythm. In the Flat you hear the melody it belongs
to. In the Deep it gets its harmony and bass, and in the Open the tune plays against a copy of itself, a little apart.

You should know which dimension you are in with your eyes closed.

### 9.2 Music that plays along

**[Built]**

- **A shift never changes the song, only how much of it you hear.** All the layers keep running together, silent or not.
- **Pause** hushes everything but the note. **Flip** turns the melody upside down. **Phase** brings the two copies closer together.
- **Big bosses** add a stern layer of their own.
- The map and the story are quieter, and the music steps back whenever somebody speaks.

**[Proposed]** Music that thins out while the player thinks, and a change of its own for Turn.

### 9.3 Sound effects

**[Built]** Folding and unfolding, each power, steps, keys and doors have their own sounds. **Gates count out loud,** so you can time
them by ear as well as by eye. A refused move is a dull tap, never a buzzer.

The game plays just as well on mute: nothing is told by sound alone. Music, effects and voices have separate volumes.

### 9.4 Voices

**[Decided]** The game is spoken, so that playing it feels human. The storyteller and the guide have the voices the owner likes.
Voices finish their line while Nova moves.

**[Built]**

- **The storyteller** is warm, calm and a little older, telling a bedtime story to an adult.
- **The guide** is a friend sitting beside you, who explains controls, hints and what went wrong.
- **The characters** each have a voice that fits what they are: the Keeper very low and certain, the King vain and a little silly,
  the Builder old and gentle, the flat ones prim and quick, Nova small and curious. The owner hasn't said yet whether they fit
  (choice 2).
- Every spoken line is on the screen too, and voices can be switched off.
- A short remark waits for its turn, and is dropped if it comes too late to matter.

A line that is already recorded is never made again, since that costs money.

### 9.5 The bar for the music

**[Decided]** The music has to be really good. That is the owner's ask, not a nice extra.

**[Proposed]** What that means, so it can be checked:

- **You can hum it.** The melody holds up on a single plain voice.
- **It never grates.** Someone stuck in a room for ten minutes should still like it.
- **It sounds like a place, not a ringtone,** on phone speakers as well as headphones.
- **The shift gives you a shiver.** Hearing the note become a melody is the moment to get right first.
- **The owner's ear decides.**

**[Built]** The music and the effects are made from notes and sums by our own scripts (`game/tools/music.py`, `sounds.py`), as sound
files that Godot plays in step.

## 10. Technical notes

- **[Decided]** The game is a Godot app. The rules are kept apart from what is drawn, and have tests of their own.
- **[Built]** The rules exist twice, in TypeScript for making and proving rooms and in GDScript for playing them. Tests compare the
  two act for act.
- **[Built]** Progress and settings are saved on the phone, with no account and no server.
- **[Decided]** Google's ads come into the app for earning coins (7.7). The build that everybody can download uses Google's test ads
  only, and the real ad account's details stay out of this public repo.
- **[Decided]** A Play Store release comes later. It needs a private signing key and a credits page first (see
  [handover.md](handover.md) and [credits.md](credits.md)).
- Anything made elsewhere (models, sounds, fonts, pictures) goes in [credits.md](credits.md) in the same change.

### 10.1 Level data

**[Decided]** Each level is data: one room, with its objects and where they sit, the start, the goal and
the number of shifts. This is what the simplest room with a slit looks like:

```ts
{
  id: "slit",
  size: [17, 6, 11],
  dims: [2, 3],
  walls: [
    { from: [0, 0], to: [99, 0] }, // the floor
    { from: [8, 1, 0], to: [8, 5, 6], look: "glass" }, // a wall, open only where z is 7
    { from: [8, 1, 8], to: [8, 5, 10], look: "glass" },
  ],
  stages: [{ start: { at: [2, 2, 3], dim: 3 }, goal: [14, 2, 2], shifts: 4 }],
  needs: [2, 3],
  par: { moves: 19, shifts: 2, powers: 0 }, // line up, go flat, slide through, step off the page again
}
```

What a room leaves out runs through the whole room or sits in the middle. `rules/src/room.ts` has all of it.

### 10.2 Solver

**[Decided]** A solver tries every move, every shift and every power. It proves that each level can be finished and finds the best way.

**[Built]** The tests check for every room that:

- it can be finished, and `par` is the best there is;
- it can't be finished without the dimension or power it is about;
- every stage leaves something to spare;
- no place in it traps Nova.

The solver also gives the hints, and is meant to play the levels of 7.9.
