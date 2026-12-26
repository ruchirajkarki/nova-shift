/**
 * The rooms, in the order Nova meets them. `par` is the best there is, and the tests make
 * the solver prove it: change a room, run `pnpm par`, and copy what it says.
 *
 * `needs` lists what the room is about. The tests take each one away and check that the
 * room can no longer be done.
 */

import type { LevelText } from "./level";
import { DEEP } from "./rooms/deep";
import { FLAT } from "./rooms/flat";
import { LINE } from "./rooms/line";
import { OPEN } from "./rooms/open";

export { CHAPTERS, type LevelText, type World } from "./level";

export const LEVELS: readonly LevelText[] = [...LINE, ...FLAT, ...DEEP, ...OPEN];
