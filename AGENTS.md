# For everyone who works on Nova Shift, people and AI agents

Read `docs/design.md` before you change how the game plays, and update it in the same change. Sections marked
**[Decided]** are the owner's word; **[Proposed]** ones need the owner's yes before you build on them.

## Where things are

- `game/`: the Godot project (typed GDScript, GL Compatibility). Screens in `src/ui`, what is drawn in `src/view`, the
  rules in `src/rules`, all shaders in `shaders/`.
- `rules/`: the same rules in TypeScript, where rooms are written (`src/rooms/`) and proven. `game/data/rooms.json` is made
  from it, so never edit that file by hand.
- Tools for art, music, sounds and voices: `game/tools`.

## Rules

- **A room or a rule changed?** Run `pnpm par`, copy the numbers, then `pnpm test`, `pnpm godot` and `tests/run.gd`. A rule
  lives in both `rules/src/rules.ts` and `game/src/rules/rules.gd`, and they must agree act for act.
- **A room's `id` never changes.** Saves are kept by it.
- **It has to run smoothly on a phone.** Shaders work their light out in one pass. Time a change with `tests/speed.tscn`.
- **Show danger before it can catch the player**, and let a hint find the way from anywhere.
- **Keep the small app under 30 MB.**
- **Every spoken line is also on the screen.** A new line needs a recording: `tests/voices.tscn` fails without one.
- **Only original music, and no lyrics.** Anything made elsewhere goes in `docs/credits.md` in the same change.
- **This repo is public.** No secrets and nothing private. `game/android-test-key` is a test key that everybody can see: a
  store release needs a new key, which never comes near the repo.

## Commits and builds

Conventional commits (`feat:`, `fix:`, `docs:`). Work on a branch and open a pull request into `main`. `checks.yml` tests
the rules; `app.yml` tests the game and puts the apps on the branch `builds`. `engine.yml` builds the smaller Godot and only
runs when it changes.
