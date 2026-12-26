/**
 * Free play: the Line, the Flat, the Deep and the Open as one place. Nothing is counted and
 * nothing runs out. There are lights to find, folk to meet, and landmarks to come back to.
 */

import type { Dim, RoomText, Short } from "./room";

/** Free play opens when this room is done. Change this one line to open it later, or sooner. */
export const FREE_AFTER = "builder";

export interface Place {
  id: string;
  name: string;
  at: Short;
  dim: Dim;
}

export interface Folk {
  id: string;
  /** Which kind of body: a guardian at rest, or one of the people of its world. */
  kind: "keeper" | "flat" | "king" | "deep" | "watcher" | "open" | "builder";
  at: Short;
  /** What it says when he comes by. */
  says: string;
}

const glass = "glass" as const;

export const FREE_WORLD: RoomText = {
  size: [66, 13, 25, 7],
  dims: [1, 2, 3, 4],
  walls: [
    // The Line: a yard, a wall with a pinhole, and then nothing but the thread.
    { from: [0, 0], to: [13, 0] },
    { from: [0, 12], to: [13, 12] },
    { from: [9, 1], to: [11, 1] },
    { from: [9, 3], to: [11, 7] },
    { from: [9, 2, 0], to: [11, 2, 11] },
    { from: [9, 2, 13], to: [11, 2, 24] },
    // The Flat: a street as thin as a page, with a floor above it.
    { from: [23, 0], to: [38, 0] },
    { from: [26, 1, 0], to: [35, 12, 11], look: glass },
    { from: [26, 1, 13], to: [35, 12, 24], look: glass },
    { from: [26, 12, 12], to: [35, 12, 12] },
    { from: [29, 4, 12], to: [35, 4, 12] },
    // The Deep: stairs, a room with its door round the corner, and a slit.
    { from: [39, 0], to: [51, 0] },
    { from: [41, 1, 0], to: [47, 1, 3] },
    { from: [42, 2, 0], to: [47, 2, 3] },
    { from: [43, 3, 0], to: [47, 3, 3] },
    { from: [44, 4, 0], to: [47, 4, 3] },
    { from: [39, 1, 16], to: [42, 9, 16] },
    { from: [44, 1, 16], to: [47, 9, 16] },
    { from: [47, 1, 17], to: [47, 9, 24] },
    { from: [39, 1, 17], to: [39, 9, 24] },
    { from: [43, 1, 8], to: [44, 6, 9] },
    { from: [51, 1, 0], to: [51, 9, 11], look: glass },
    { from: [51, 1, 13], to: [51, 9, 24], look: glass },
    // The Open: a jar, something round, and a wall with a gap where nobody looks.
    { from: [52, 0], to: [65, 0] },
    { from: [54, 1, 3, 0], to: [54, 6, 7, 3], look: glass },
    { from: [58, 1, 3, 0], to: [58, 6, 7, 3], look: glass },
    { from: [55, 1, 3, 0], to: [57, 6, 3, 3], look: glass },
    { from: [55, 1, 7, 0], to: [57, 6, 7, 3], look: glass },
    { from: [61, 1, 0, 0], to: [61, 9, 24, 3], look: glass },
    { from: [61, 1, 0, 5], to: [61, 9, 24, 6], look: glass },
  ],
  stages: [
    {
      start: { at: [4, 2, 12, 3], dim: 2 },
      free: true,
      shifts: 9,
      powers: { pause: 0, flip: 9, turn: 9, phase: 9 },
      balls: [{ at: [56, 4, 19], r: 2.9, drift: [1] }],
      keys: [
        // The Line
        { path: [[1, 2, 12, 3]] },
        { path: [[10, 2, 12, 3]] },
        { path: [[18, 2, 12, 3]] },
        { path: [[7, 10, 12, 3]] },
        { path: [[4, 2, 3, 3]] },
        { path: [[6, 2, 21, 6]] },
        // The Flat
        { path: [[34, 2, 12, 3]] },
        { path: [[33, 6, 12, 3]] },
        { path: [[28, 10, 12, 3]] },
        { path: [[24, 2, 2, 3]] },
        { path: [[37, 2, 22, 3]] },
        { path: [[24, 2, 22, 0]] },
        // The Deep
        { path: [[46, 6, 2, 3]] },
        { path: [[43, 2, 21, 3]] },
        { path: [[49, 2, 23, 3]] },
        { path: [[40, 2, 6, 3]] },
        { path: [[43, 2, 13, 3]] },
        { path: [[49, 2, 2, 6]] },
        // The Open
        { path: [[56, 2, 5, 1]] },
        { path: [[56, 2, 19, 6]] },
        { path: [[53, 2, 22, 3]] },
        { path: [[63, 2, 4, 4]] },
        { path: [[64, 2, 21, 0]] },
        { path: [[59, 2, 12, 5]] },
      ],
    },
  ],
};

export const PLACES: readonly Place[] = [
  { id: "yard", name: "Where it began", at: [4, 2, 12, 3], dim: 2 },
  { id: "thread", name: "The bare thread", at: [18, 2, 12, 3], dim: 1 },
  { id: "street", name: "The thin street", at: [27, 2, 12, 3], dim: 2 },
  { id: "storey", name: "The floor above", at: [32, 6, 12, 3], dim: 2 },
  { id: "stones", name: "The stone yard", at: [45, 2, 12, 3], dim: 3 },
  { id: "corner", name: "The room round the corner", at: [43, 2, 20, 3], dim: 3 },
  { id: "jars", name: "The jar field", at: [55, 2, 12, 3], dim: 3 },
  { id: "edge", name: "The other side", at: [63, 2, 12, 3], dim: 3 },
];

export const FOLK: readonly Folk[] = [
  {
    id: "keeper",
    kind: "keeper",
    at: [21, 2, 12, 3],
    says: "“So that is what ahead was like,” said the Keeper. It had moved up a little, to see better.",
  },
  {
    id: "neighbour",
    kind: "flat",
    at: [30, 2, 12, 3],
    says: "“Up, down, left, right,” said the flat one. “Four ways to go home. How many do you need?”",
  },
  {
    id: "king",
    kind: "king",
    at: [35, 6, 12, 3],
    says: "The King had folded himself very small. “From in here,” he said, “everything is behind something.”",
  },
  {
    id: "climber",
    kind: "deep",
    at: [48, 2, 14, 3],
    says: "“I have walked all the way round it,” said the deep one, “and it is the same stone.”",
  },
  {
    id: "watcher",
    kind: "watcher",
    at: [49, 3, 6, 3],
    says: "The Watcher kept its eyes shut, all six. It was finding out what that was like.",
  },
  {
    id: "passer",
    kind: "open",
    at: [59, 3, 16, 3],
    says: "“You are standing in my garden,” said the round one, kindly. “A little to the side of it.”",
  },
  {
    id: "builder",
    kind: "builder",
    at: [64, 3, 14, 3],
    says: "The Builder was holding a stone and looking at where it might have gone.",
  },
];
