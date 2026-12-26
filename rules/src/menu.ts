/** The room behind the main menu, and the walk Nova takes in it, round and round. */

import type { LevelText } from "./levels";
import type { Act, Way } from "./rules";

export const MENU_ROOM: LevelText = {
  id: "menu",
  world: 3,
  chapter: 4,
  name: "",
  story: "",
  nudge: "",
  size: [17, 9, 11, 7],
  dims: [1, 2, 3, 4],
  walls: [
    { from: [0, 0], to: [16, 0] },
    // Steps at the back, up to the way out.
    { from: [6, 1, 0], to: [16, 1, 2] },
    { from: [9, 2, 0], to: [16, 2, 2] },
    { from: [12, 3, 0], to: [16, 4, 2] },
    { from: [0, 1, 0], to: [1, 6, 1] },
    { from: [15, 1, 8], to: [16, 2, 10] },
    // A sheet of glass that isn't in every layer.
    { from: [3, 1, 0, 5], to: [3, 5, 3, 6], look: "glass" },
  ],
  stages: [{ start: { at: [2, 2, 6, 3], dim: 1 }, goal: [14, 6, 1, 3], shifts: 99 }],
  needs: [],
  par: { moves: 0, shifts: 0, powers: 0 },
};

const go = (way: Way, times: number): Act[] =>
  Array.from({ length: times }, () => ({ kind: "step", way }) as const);
const to = (dim: 1 | 2 | 3 | 4): Act => ({ kind: "shift", dim });

/** Ends exactly where it began, a line again. */
export const MENU_WALK: readonly Act[] = [
  ...go("right", 3),
  to(2),
  ...go("right", 3),
  to(3),
  ...go("far", 1),
  ...go("right", 3),
  ...go("near", 2),
  to(4),
  ...go("ana", 2),
  ...go("left", 3),
  ...go("kata", 2),
  ...go("far", 1),
  to(3),
  ...go("left", 3),
  to(2),
  ...go("left", 3),
  to(1),
];
