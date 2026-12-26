import { expect, it } from "vitest";
import {
  act,
  begin,
  bodyBox,
  buildRoom,
  choices,
  type Dim,
  FOLK,
  FREE_AFTER,
  FREE_WORLD,
  holds,
  LEVELS,
  PLACES,
  type State,
  stateKey,
} from "./index";

const room = buildRoom(FREE_WORLD);
const home = begin(room);

/** Everywhere he can get to with these dimensions, and the way back from each. */
function roam(dims: readonly Dim[]) {
  const ids = new Map<number, number>();
  const states: State[] = [];
  const back: number[][] = [];
  const visit = (s: State) => {
    const id = stateKey(room, { ...s, keys: 0 }, false);
    const old = ids.get(id);
    if (old !== undefined) return old;
    ids.set(id, states.length);
    // The keys are lights here: they open nothing, so they are left out.
    states.push({ ...s, keys: 0, moves: 0 });
    back.push([]);
    return states.length - 1;
  };
  visit(home);
  for (let i = 0; i < states.length; i++)
    for (const what of choices(room, states[i])) {
      if (what.kind === "shift" && !dims.includes(what.dim)) continue;
      const result = act(room, states[i], what);
      if (result.ok) back[visit(result.state)].push(i);
    }
  const canGoHome = new Set([0]);
  for (const i of canGoHome) for (const j of back[i]) canGoHome.add(j);
  const found = room.stages[0].keys.map((k) => states.some((s) => holds(bodyBox(s), k.path[0])));
  return { states, lost: states.length - canGoHome.size, found };
}

it("opens after the last boss, because it shows them all at rest", () => {
  expect(LEVELS.at(-1)?.id).toBe(FREE_AFTER);
});

it("has something for him with only a line and a page, and never traps him", () => {
  const { found, lost } = roam([1, 2]);
  expect(lost).toBe(0);
  expect(found.filter(Boolean).length).toBeGreaterThanOrEqual(7);
});

it("gives more with depth", () => {
  const { found, lost } = roam([1, 2, 3]);
  expect(lost).toBe(0);
  expect(found.filter(Boolean).length).toBeGreaterThanOrEqual(14);
}, 60_000);

it("lets him reach every light and every place with all four, and always come back", () => {
  const { found, lost, states } = roam([1, 2, 3, 4]);
  expect(lost).toBe(0);
  expect(found.map((f, i) => (f ? "" : i)).filter((x) => x !== "")).toEqual([]);
  for (const place of PLACES)
    expect(
      states.some((s) => s.dim === place.dim && s.at.every((v, i) => v === place.at[i])),
      place.id,
    ).toBe(true);
  expect(new Set(FOLK.map((f) => f.id)).size).toBe(FOLK.length);
}, 60_000);
