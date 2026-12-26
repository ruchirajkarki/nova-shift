/** Everything the game says that isn't a story: how to play, hints and refusals. */

import {
  type Act,
  type Dim,
  type Hint,
  POWER_OF,
  type Refusal,
  type State,
  type Way,
  type World,
} from "@khelghar/nova-shift";

export const NO_WEBGL =
  "This browser can't draw the rooms. Nova Shift needs WebGL: try another browser, or turn hardware graphics on.";

export const WORLDS: Record<World, { name: string; line: string }> = {
  1: { name: "The Line", line: "There is only ahead" },
  2: { name: "The Flat", line: "There is an up" },
  3: { name: "The Deep", line: "Step off the page" },
  4: { name: "The Open", line: "The walls were never closed" },
};

/** One line on how, in the first room that needs it: [keyboard, touch]. */
export const HOW: Record<string, readonly [string, string]> = {
  ahead: ["The left and right arrows move you.", "The stick moves you, left and right."],
  count: [
    "Time moves one beat with each of your steps. The down arrow waits.",
    "Time moves one beat with each of your steps. Pull the stick down to wait.",
  ],
  "hold-still": [
    "Space holds time still for four of your steps.",
    "The round button holds time still for four of your steps.",
  ],
  up: [
    "Press 2 to unfold into 2D, or hold it to look first.",
    "Swipe up the middle of the screen to unfold into 2D. Drag slowly to look first.",
  ],
  thin: [
    "Press 1 to fold down to a line, 2 to unfold again.",
    "Swipe down to fold to a line, up to unfold again.",
  ],
  ceiling: ["Space turns up and down over.", "The round button turns up and down over."],
  "off-the-page": [
    "Press 3 to step off the page. Then all four arrows move you. Drag to lean the view.",
    "Swipe up to step off the page. Then the stick goes all four ways.",
  ],
  turn: [
    "In 3D, Space turns the room by a quarter. The dashed sheet shows what you would keep.",
    "In 3D, the round button turns the room by a quarter. The dashed sheet shows what you would keep.",
  ],
  passing: [
    "Press 4. Then Q and E move you through the layers.",
    "Swipe up into 4D. Then drag up and down the stack of layers on the right.",
  ],
  between: [
    "Space makes you one layer thin, for as long as you stay in 4D.",
    "The round button makes you one layer thin, for as long as you stay in 4D.",
  ],
};

const DIM_NAME: Record<Dim, string> = { 1: "a line", 2: "2D", 3: "3D", 4: "4D" };

const WAY: Record<Way, string> = {
  right: "right",
  left: "left",
  far: "away from you",
  near: "towards you",
  ana: "up through the layers",
  kata: "down through the layers",
  wait: "",
};

const POWER_SAY = {
  pause: "Hold time still, now.",
  flip: "Turn gravity over here.",
  turn: "Turn the room here.",
  phase: "Phase, so you are one layer thin.",
} as const;

function sayAct(what: Act, times: number, state: State) {
  if (what.kind === "shift")
    return what.dim > state.dim
      ? `Unfold into ${DIM_NAME[what.dim]} right here.`
      : `Fold down to ${DIM_NAME[what.dim]} right here.`;
  if (what.kind === "power") return POWER_SAY[POWER_OF[state.dim]];
  if (what.way === "wait") return times > 1 ? `Wait here for ${times} beats.` : "Wait here a beat.";
  return times > 1 ? `Go ${times} steps ${WAY[what.way]}.` : `One step ${WAY[what.way]}.`;
}

export const sayHint = (hint: Hint, state: State) =>
  hint.kind === "undo"
    ? "There is no way on from here with what you have left. Undo a few steps, or start again."
    : sayAct(hint.what, hint.times, state);

/** Only what the picture doesn't already show. A wall needs no words. */
export function sayNo(why: Refusal, what: Act, state: State): string | null {
  if (what.kind === "step")
    return why === "drop" ? "There is nothing down there to land on." : null;
  if (what.kind === "power")
    return why === "drop"
      ? "There is nothing up there to land on."
      : why === "spent"
        ? "None left. Undo gives one back."
        : null;
  if (why === "spent") return "No shifts left. Undo gives one back.";
  if (why === "tight") return `Something is in the way of being ${DIM_NAME[what.dim]} here.`;
  if (why === "drop") return "There would be nothing under your feet here.";
  return what.dim === state.dim ? null : `This room has no ${what.dim}D.`;
}
