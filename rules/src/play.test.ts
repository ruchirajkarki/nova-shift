import { describe, expect, it } from "vitest";
import {
  act,
  begin,
  buildRoom,
  hint,
  isOpen,
  isSave,
  LEVELS,
  movesForStar,
  newSave,
  reached,
  record,
  starsFor,
} from "./index";

const thin = LEVELS.find((l) => l.id === "thin");
if (!thin) throw new Error("no such room");

describe("stars", () => {
  it("come one for solving, one for moves, one for shifts and powers", () => {
    expect(starsFor(thin, thin.par)).toEqual([true, true, true]);
    const { shifts, powers } = thin.par;
    const slow = { moves: movesForStar(thin) + 1, shifts, powers };
    expect(starsFor(thin, slow)).toEqual([true, false, true]);
    expect(starsFor(thin, { ...thin.par, shifts: shifts + 1 })).toEqual([true, true, false]);
  });

  it("don't ask for the very best number of moves", () => {
    for (const level of LEVELS) expect(movesForStar(level)).toBeGreaterThan(level.par.moves);
  });
});

describe("hints", () => {
  it("followed one after another finish every room", () => {
    // Every step asks the solver again, so the biggest rooms are left to rooms/*.test.ts.
    for (const level of LEVELS.filter((l) => l.world < 3 || !l.boss)) {
      const room = buildRoom(level);
      let state = begin(room);
      for (let i = 0; !state.won; i++) {
        expect(i, level.name).toBeLessThan(200);
        const next = hint(room, state);
        if (next.kind !== "act") throw new Error(`${level.name}: no way on`);
        const result = act(room, state, next.what);
        if (!result.ok) throw new Error(`${level.name}: ${result.why}`);
        state = result.state;
      }
    }
  }, 60_000);

  it("say how many times in a row", () => {
    const room = buildRoom(thin);
    expect(hint(room, begin(room))).toEqual({
      kind: "act",
      what: { kind: "step", way: "right" },
      times: 7,
      left: 18,
    });
  });

  it("say so when there is no way on", () => {
    const room = buildRoom(thin);
    expect(hint(room, { ...begin(room), shifts: 0 })).toEqual({ kind: "undo" });
  });
});

describe("the save", () => {
  it("keeps the best of each count and every star", () => {
    const { moves, shifts, powers } = thin.par;
    let save = record(newSave(), thin, { moves: moves + 30, shifts, powers });
    save = record(save, thin, { moves, shifts: shifts + 1, powers });
    expect(save.done.thin).toEqual({ moves, shifts, powers, stars: [true, true, true] });
  });

  it("opens rooms one after another", () => {
    let save = newSave();
    expect(reached(save)).toBe(0);
    expect(isOpen(save, 0)).toBe(true);
    expect(isOpen(save, 1)).toBe(false);
    save = record(save, LEVELS[0], LEVELS[0].par);
    expect(reached(save)).toBe(1);
    expect(isOpen(save, 1)).toBe(true);
    for (const level of LEVELS) save = record(save, level, level.par);
    expect(reached(save)).toBe(LEVELS.length);
  });

  it("is only read when it really is one", () => {
    const save = record(newSave(), thin, thin.par);
    expect(isSave(JSON.parse(JSON.stringify(save)))).toBe(true);
    expect(isSave(null)).toBe(false);
    expect(isSave({ ...save, version: 2 })).toBe(false);
    expect(isSave({ ...save, done: { thin: { moves: -1 } } })).toBe(false);
    expect(isSave({ ...save, done: [] })).toBe(false);
    expect(isSave({ ...save, scenes: [3] })).toBe(false);
    expect(isSave({ ...save, last: 4 })).toBe(false);
  });
});
