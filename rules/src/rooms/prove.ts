/** Proves rooms, one world to a test file so that they run side by side. */

import { describe, expect, it, vi } from "vitest";
import {
  act,
  begin,
  buildRoom,
  type LevelText,
  type Plan,
  POWER_OF,
  solveRoom,
  solveStage,
  survey,
} from "../index";

export function prove(rooms: readonly LevelText[]) {
  // The last guardian takes the solver a few seconds, and longer on a slow machine.
  vi.setConfig({ testTimeout: 120_000 });
  describe.each(rooms.map((level) => [level.name, level] as const))("%s", (_, level) => {
    const room = buildRoom(level);
    // Looked for once: the big rooms take a while.
    let found: Plan | null | undefined;
    const best = () => {
      if (found === undefined) found = solveRoom(room);
      return found;
    };

    it("can be finished, and par is the best there is", () => {
      const way = best();
      expect(way).not.toBeNull();
      expect({ moves: way?.moves, shifts: way?.shifts, powers: way?.powers }).toEqual(level.par);
    });

    it("is won by playing that way out", () => {
      let state = begin(room);
      for (const what of best()?.acts ?? []) {
        const result = act(room, state, what);
        if (!result.ok) throw new Error(`refused: ${JSON.stringify(what)} (${result.why})`);
        expect(result.events.some((e) => e.kind === "hit")).toBe(false);
        state = result.state;
      }
      expect(state.won).toBe(true);
      expect(state.moves).toBe(level.par.moves);
    });

    it("can't be done without what it is about", () => {
      for (const need of level.needs) {
        const without = solveRoom(room, {
          allow: (what, state) =>
            typeof need === "number"
              ? !(what.kind === "shift" && what.dim === need)
              : !(what.kind === "power" && POWER_OF[state.dim] === need),
        });
        expect(without, `solved without ${need}`).toBeNull();
      }
    });

    it("leaves something to spare in every stage", () => {
      room.stages.forEach((stage, i) => {
        const way = solveStage(room, begin(room, i));
        if (!way) throw new Error("no way through");
        if (way.shifts) expect(stage.shifts).toBeGreaterThan(way.shifts);
        const powers = Object.values(stage.powers).reduce((a, b) => a + b, 0);
        if (way.powers) expect(powers).toBeGreaterThan(way.powers);
      });
    });

    it("has no place that traps him", () => {
      room.stages.forEach((_stage, i) => {
        expect(survey(room, i).stuck).toEqual([]);
      });
    });
  });
}
