# Nova Shift

A puzzle game about Nova, a small light who keeps finding one more direction. The same room is real in 1D, 2D, 3D
and 4D at once: fold down to a line or unfold into 4D, and it has a different way out. 50 rooms, four guardians, two
endings and a free play world, made in Godot for Android.

## Get the app

The newest build is on the branch [`builds`](https://github.com/ruchirajkarki/nova-shift/tree/builds): `nova-shift.apk`, or
`nova-shift-small.apk`, which downloads faster. These are signed with a test key, for trying the game out.

## Work on it

| Folder     | What is in it                                                                          |
| ---------- | -------------------------------------------------------------------------------------- |
| `game/`    | The Godot 4.7 project. Open this folder in Godot                                       |
| `rules/`   | The rules and rooms in TypeScript, with a solver that proves every room can be done    |
| `docs/`    | `design.md`: the design, what is built and a code map. `credits.md`: what others made  |
| `old-web/` | The first web version, kept in case it is wanted again. Nothing here runs or builds it |

```bash
pnpm install
pnpm test                                             # the rules, and every room solved
pnpm godot                                            # writes the rooms to game/data/rooms.json

cd game
godot --headless --import                             # once, and after a new picture or sound
godot --headless --script tests/run.gd                # the same rules in Godot, act for act
godot --headless --script tests/hints.gd              # a hint from anywhere, soon
godot --headless res://tests/voices.tscn              # every line has its voice
```

A push to `main` that changes `game/` builds the app on GitHub and renews the branch `builds`.
