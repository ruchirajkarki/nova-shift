/**
 * Writes what the Godot game (game/) reads from here: the rooms, and a set of
 * played-through walks that its own copy of the rules has to follow exactly.
 *
 * Each walk is a list of acts and a checksum over every state on the way, so one step
 * that goes differently in Godot fails its tests.
 */

import { writeFileSync } from "node:fs";
import {
  type Act,
  act,
  begin,
  buildRoom,
  CHAPTERS,
  choices,
  FOLK,
  FREE_AFTER,
  FREE_WORLD,
  GUIDE,
  LEVELS,
  type LevelText,
  MENU_ROOM,
  MENU_WALK,
  type Outcome,
  PLACES,
  type Room,
  type State,
  solveRoom,
  type Way,
} from "../src/index";

const HOME = new URL("../../game/", import.meta.url);
const WAYS: readonly Way[] = ["right", "left", "far", "near", "ana", "kata", "wait"];

/** An act as a number, the way Godot has it: see rules.gd. */
const code = (what: Act) =>
  what.kind === "step" ? WAYS.indexOf(what.way) : what.kind === "shift" ? 10 + what.dim : 20;

const numbers = (s: State) => [
  s.stage,
  ...s.at,
  s.dim,
  s.turn,
  s.fall,
  s.thin ? 1 : 0,
  s.beat,
  s.held,
  s.keys,
  s.foe,
  // Where the echo is going to be.
  s.trail.reduce((n, b) => (n * 31 + b.at[0] * 7 + b.at[2] * 5 + b.at[3] * 3 + b.dim) % 65536, 7),
  s.shifts,
  s.powers.pause,
  s.powers.flip,
  s.powers.turn,
  s.powers.phase,
  s.moves,
  s.usedShifts,
  s.usedPowers,
  s.won ? 1 : 0,
];
const WHY = ["wall", "drop", "tight", "spent", "never", "seen"];
const KINDS = ["key", "hit", "fell", "stage", "won", "shoved", "gone", "tide"];

const PRIME = 1_000_003;
const LIMIT = 2_147_483_647;
function add(sum: number, value: number) {
  return Number((BigInt(sum) * BigInt(PRIME) + BigInt(value) + 7n) % BigInt(LIMIT));
}
function check(sum: number, result: Outcome) {
  if (!result.ok) return add(sum, 1000 + WHY.indexOf(result.why));
  let out = sum;
  for (const n of numbers(result.state)) out = add(out, n);
  for (const e of result.events) out = add(out, KINDS.indexOf(e.kind));
  return out;
}

let seed = 20261226;
const random = () => {
  seed = (seed * 48271) % LIMIT;
  return seed / LIMIT;
};

function walk(room: Room, stage: number, pick: (s: State, i: number) => Act | null) {
  let state = begin(room, stage);
  let sum = 1;
  const acts: number[] = [];
  for (let i = 0; i < 160; i++) {
    const what = pick(state, i);
    if (!what) break;
    acts.push(code(what));
    const result = act(room, state, what);
    sum = check(sum, result);
    if (result.ok) state = result.state;
    if (state.won) break;
  }
  return { stage, acts, sum, won: state.won };
}

const shape = (room: Room) => ({
  size: room.size,
  dims: room.dims,
  stages: room.stages.map(({ start, powers, ...rest }) => ({
    at: start.at,
    dim: start.dim,
    powers: [powers.pause, powers.flip, powers.turn, powers.phase],
    ...rest,
  })),
});

const data = (level: LevelText) => {
  const room = buildRoom(level);
  const { id, world, chapter, name, story, nudge, boss, rows, par } = level;
  return {
    id,
    world,
    chapter,
    name,
    story,
    nudge,
    boss: boss ?? "",
    ...(rows ? { rows } : {}),
    par,
    ...shape(room),
  };
};

/** Wanders through every stage, now and then trying what may not be allowed at all. */
function wander(room: Room, best: readonly Act[], many: number) {
  const all: ReturnType<typeof walk>[] = [];
  for (let stage = 0; stage < room.stages.length; stage++)
    for (let n = 0; n < many; n++) {
      // Some way through the best way first, so the far end of a room is walked too.
      const lead = stage ? 0 : Math.floor(random() * best.length);
      let same: Act | null = null;
      all.push(
        walk(room, stage, (s, i) => {
          if (i < lead) return best[i];
          // Now and then something that may not be allowed here at all.
          if (random() < 0.06) {
            const wild = Math.floor(random() * 12);
            if (wild < 7) return { kind: "step", way: WAYS[wild] };
            if (wild < 11) return { kind: "shift", dim: (wild - 6) as 1 | 2 | 3 | 4 };
            return { kind: "power" };
          }
          const open = choices(room, s).filter((c) => c.kind === "step" || random() < 0.25);
          if (same && random() < 0.6) return same;
          same = open[Math.floor(random() * open.length)] ?? { kind: "step", way: "right" };
          return same;
        }),
      );
    }
  return all;
}

const ways = new Map<string, Act[]>();

const walks = [...LEVELS, ...GUIDE].map((level) => {
  const room = buildRoom(level);
  const best = solveRoom(room);
  if (!best) throw new Error(`${level.id} can't be done`);
  ways.set(level.id, best.acts);
  const all = [walk(room, 0, (_, i) => best.acts[i] ?? null)];
  if (!all[0].won) throw new Error(`${level.id}: the best way doesn't win`);
  all.push(...wander(room, best.acts, 24));
  return { id: level.id, walks: all };
});

const free = buildRoom(FREE_WORLD);
walks.push({ id: "free", walks: wander(free, [], 60) });

const write = (path: string, value: unknown) =>
  writeFileSync(new URL(path, HOME), `${JSON.stringify(value)}\n`);
// With the best way through, so a hint only has to find the way back to it.
const whole = (level: LevelText) => ({
  ...data(level),
  way: (ways.get(level.id) ?? []).map(code),
});
write("data/rooms.json", {
  chapters: CHAPTERS,
  rooms: LEVELS.map(whole),
  guide: GUIDE.map(whole),
  menu: { ...data(MENU_ROOM), walk: MENU_WALK.map(code) },
  free: { after: FREE_AFTER, ...shape(free), places: PLACES, folk: FOLK },
});
write("tests/walks.json", walks);
console.log(
  `${LEVELS.length} rooms, ${walks.reduce((n, w) => n + w.walks.length, 0)} walks, ${walks.reduce((n, w) => n + w.walks.reduce((m, x) => m + x.acts.length, 0), 0)} acts`,
);
