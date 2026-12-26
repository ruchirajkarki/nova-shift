/** What sits around a room: stars, hints, and which room comes next. */

import { LEVELS, type LevelText } from "./levels";
import type { Room } from "./room";
import type { Act, State } from "./rules";
import { solveStage } from "./solver";

export interface Result {
  moves: number;
  shifts: number;
  powers: number;
}

/** Solved, few moves, few shifts. */
export type Stars = readonly [boolean, boolean, boolean];

/** A little more than the best, so a third star asks for a good way and not a perfect one. */
export const movesForStar = (level: LevelText) => Math.ceil(level.par.moves * 1.15);

export function starsFor(level: LevelText, result: Result): Stars {
  const { par } = level;
  return [
    true,
    result.moves <= movesForStar(level),
    result.shifts + result.powers <= par.shifts + par.powers,
  ];
}

export const resultOf = (state: State): Result => ({
  moves: state.moves,
  shifts: state.usedShifts,
  powers: state.usedPowers,
});

export type Hint =
  /** The next thing to do, how many times in a row, and how far it is to the end of the stage. */
  | { kind: "act"; what: Act; times: number; left: number }
  /** There is no way on from here with what is left. */
  | { kind: "undo" };

/** The best next step from exactly here. */
export function hint(room: Room, state: State): Hint {
  const acts = solveStage(room, state)?.acts ?? [];
  if (!acts.length) return { kind: "undo" };
  const what = acts[0];
  const other = acts.findIndex(
    (a) => a.kind !== "step" || what.kind !== "step" || a.way !== what.way,
  );
  const times = other < 0 ? acts.length : Math.max(1, other);
  return { kind: "act", what, times, left: acts.length };
}

export interface Done extends Result {
  stars: Stars;
}

export interface Save {
  version: 1;
  /** Best of each room, by its id. */
  done: Record<string, Done>;
  /** Story scenes already seen. */
  scenes: string[];
  /** The room he was last in. */
  last: string | null;
  /** Free play in the Godot version: a bit for each light found, and the people met. */
  free?: { lights: number; met: string[] };
}

export const newSave = (): Save => ({ version: 1, done: {}, scenes: [], last: null });

/** Keeps the best of each count, and every star ever won. */
export function record(save: Save, level: LevelText, result: Result): Save {
  const stars = starsFor(level, result);
  const old = save.done[level.id];
  const best: Done = old
    ? {
        moves: Math.min(old.moves, result.moves),
        shifts: Math.min(old.shifts, result.shifts),
        powers: Math.min(old.powers, result.powers),
        stars: [true, old.stars[1] || stars[1], old.stars[2] || stars[2]],
      }
    : { ...result, stars };
  return { ...save, done: { ...save.done, [level.id]: best } };
}

/** The first room not finished yet, or the number of rooms when all are. */
export function reached(save: Save) {
  const next = LEVELS.findIndex((level) => !save.done[level.id]);
  return next < 0 ? LEVELS.length : next;
}

/** A room opens when the one before it is done, and never shuts again. */
export const isOpen = (save: Save, index: number) =>
  index === 0 || !!save.done[LEVELS[index].id] || !!save.done[LEVELS[index - 1]?.id];

const isCount = (x: unknown): x is number =>
  typeof x === "number" && Number.isInteger(x) && x >= 0 && x < 1e6;

function isDone(x: unknown): x is Done {
  if (typeof x !== "object" || x === null) return false;
  const { moves, shifts, powers, stars } = x as Record<string, unknown>;
  return (
    isCount(moves) &&
    isCount(shifts) &&
    isCount(powers) &&
    Array.isArray(stars) &&
    stars.length === 3 &&
    stars.every((s) => typeof s === "boolean")
  );
}

/** Is this really a save? Anything else in storage is ignored. */
export function isSave(x: unknown): x is Save {
  if (typeof x !== "object" || x === null) return false;
  const { version, done, scenes, last } = x as Record<string, unknown>;
  return (
    version === 1 &&
    typeof done === "object" &&
    done !== null &&
    !Array.isArray(done) &&
    Object.values(done).every(isDone) &&
    Array.isArray(scenes) &&
    scenes.length < 100 &&
    scenes.every((s) => typeof s === "string") &&
    (last === null || typeof last === "string")
  );
}
