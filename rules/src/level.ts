/** What goes with a room besides the room itself. */

import type { Dim, PowerName, RoomText } from "./room";

export type World = 1 | 2 | 3 | 4;

/** Every chapter ends with a small guardian, and every world with a big one. */
export const CHAPTERS = [
  "Ahead",
  "Hold still",
  "Up",
  "Over",
  "Off the page",
  "Around",
  "Shapes",
  "Boxes",
  "Between",
  "Everything",
] as const;

export interface LevelText extends RoomText {
  /** Never changes, so saves keep working when rooms are added. */
  id: string;
  world: World;
  name: string;
  /** Its place in CHAPTERS. */
  chapter: number;
  /** Said before the room starts: what he saw, or who is in the way. */
  story: string;
  /** The first hint: the idea, never the answer. */
  nudge: string;
  /** A guardian: `small` ends a chapter, `big` ends a world. */
  boss?: "small" | "big";
  /** In 4D all of its layers are shown at once, in rows. For a room with only a few of them. */
  rows?: true;
  needs: readonly (Dim | PowerName)[];
  par: { moves: number; shifts: number; powers: number };
}

/** The same floor for every flat and deep room, unless it says otherwise. */
export const FLOOR = { from: [0, 0], to: [99, 0] };
