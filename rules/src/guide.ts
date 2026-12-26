/**
 * The three rooms a new player learns in, before the story begins: walk to the light, change
 * dimension, use a power. What is said in them is in game/src/ui/lessons.gd.
 */

import { FLOOR as floor, type LevelText } from "./level";

export const GUIDE: readonly LevelText[] = [
  {
    id: "guide-walk",
    world: 1,
    chapter: 0,
    name: "First steps",
    story: "",
    nudge: "",
    size: [13],
    dims: [1],
    stages: [{ start: { at: [2], dim: 1 }, goal: [10], shifts: 0 }],
    needs: [],
    par: { moves: 7, shifts: 0, powers: 0 },
  },
  {
    // Over a wall as something with an up, and through a hole as something without.
    id: "guide-shift",
    world: 2,
    chapter: 2,
    name: "First steps",
    story: "",
    nudge: "",
    size: [19, 9],
    dims: [1, 2],
    walls: [
      floor,
      { from: [5, 1], to: [8, 1] },
      { from: [6, 1], to: [7, 2] },
      { from: [13, 1], to: [13, 1], look: "glass" },
      { from: [13, 3], to: [13, 8], look: "glass" },
    ],
    stages: [{ start: { at: [1, 2], dim: 1 }, goal: [17, 2], shifts: 4 }],
    needs: [1, 2],
    par: { moves: 15, shifts: 2, powers: 0 },
  },
  {
    // A pit with a roof over it.
    id: "guide-power",
    world: 2,
    chapter: 3,
    name: "First steps",
    story: "",
    nudge: "",
    size: [19, 9],
    dims: [2],
    walls: [
      { from: [0, 0], to: [6, 0] },
      { from: [12, 0], to: [18, 0] },
      { from: [3, 8], to: [15, 8] },
    ],
    stages: [{ start: { at: [1, 2], dim: 2 }, goal: [17, 2], shifts: 0, powers: { flip: 4 } }],
    needs: ["flip"],
    par: { moves: 15, shifts: 0, powers: 2 },
  },
];
