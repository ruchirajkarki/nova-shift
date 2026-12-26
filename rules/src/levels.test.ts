import { describe, expect, it } from "vitest";
import { CHAPTERS, LEVELS } from "./index";

describe("the set of rooms", () => {
  it("has ids that are all different", () => {
    expect(new Set(LEVELS.map((l) => l.id)).size).toBe(LEVELS.length);
  });

  it("goes up through the four worlds and never back", () => {
    const worlds = LEVELS.map((l) => l.world);
    expect(worlds).toEqual([...worlds].sort());
    expect(new Set(worlds)).toEqual(new Set([1, 2, 3, 4]));
  });

  it("starts gently: no shift or power is needed in the first two rooms", () => {
    for (const level of LEVELS.slice(0, 2)) {
      expect(level.par.shifts).toBe(0);
      expect(level.par.powers).toBe(0);
    }
  });

  it("ends the Line with its Keeper, in three stages", () => {
    const line = LEVELS.filter((l) => l.world === 1);
    expect(line.at(-1)?.boss).toBe("big");
    expect(line.at(-1)?.stages).toHaveLength(3);
  });
});

describe("the worlds and their chapters", () => {
  it("has sixty rooms: twelve, twelve, twelve and twenty-four", () => {
    expect(([1, 2, 3, 4] as const).map((w) => LEVELS.filter((l) => l.world === w).length)).toEqual([
      12, 12, 12, 24,
    ]);
  });

  it("ends every chapter with a small guardian and every world with a big one", () => {
    CHAPTERS.forEach((_, i) => {
      const rooms = LEVELS.filter((l) => l.chapter === i);
      expect(rooms.filter((l) => l.boss === "small")).toHaveLength(1);
      const last = rooms.at(-1);
      const ends = LEVELS.filter((l) => l.world === last?.world).at(-1) === last;
      expect(last?.boss).toBe(ends ? "big" : "small");
    });
  });
});
