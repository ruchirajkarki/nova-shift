import { expect, test } from "vitest";
import { MENU_ROOM, MENU_WALK } from "./menu";
import { buildRoom } from "./room";
import { act, begin } from "./rules";

test("the walk behind the menu never bumps into anything and comes back to its start", () => {
  const room = buildRoom(MENU_ROOM);
  const start = begin(room);
  let state = start;
  const seen = new Set([state.dim]);
  for (const what of MENU_WALK) {
    const next = act(room, state, what);
    if (!next.ok) throw new Error(`${JSON.stringify(what)}: ${next.why}`);
    state = next.state;
    seen.add(state.dim);
  }
  expect(state.at).toEqual(start.at);
  expect(state.dim).toBe(start.dim);
  expect([...seen].sort()).toEqual([1, 2, 3, 4]);
  expect(state.won).toBe(false);
});
