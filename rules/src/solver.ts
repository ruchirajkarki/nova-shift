/**
 * Plays a room every way it can be played. It proves that a room can be finished, finds
 * the best way, and gives the hints. "Best" is the fewest shifts and powers first, then
 * the fewest moves.
 */

import { PAUSE_BEATS, type Room } from "./room";
import { type Act, act, begin, bodyBox, choices, holds, type State } from "./rules";

export interface Plan {
  acts: Act[];
  moves: number;
  shifts: number;
  powers: number;
}

/** One number for everything about a state that can change what happens next. */
export function stateKey(room: Room, s: State, budget = true) {
  const [x, y, z] = room.size;
  const stage = room.stages[s.stage];
  let k = s.at[0] + x * (s.at[1] + y * (s.at[2] + z * s.at[3]));
  let base = x * y * z * room.size[3];
  const add = (v: number, n: number) => {
    k += v * base;
    base *= n;
  };
  add(s.dim - 1, 4);
  add(s.turn, 4);
  add(s.fall > 0 ? 1 : 0, 2);
  add(s.thin ? 1 : 0, 2);
  add(s.beat, stage.cycle);
  add(s.held, PAUSE_BEATS + 1);
  add(s.keys, 1 << stage.keys.length);
  if (stage.follower >= 0) add(s.foe + 1, x + 1);
  if (budget && !stage.free) {
    add(s.shifts, stage.shifts + 1);
    for (const name of ["pause", "flip", "turn", "phase"] as const)
      add(s.powers[name], stage.powers[name] + 1);
  }
  // The echo only matters for the plates it will stand on.
  if (stage.echo)
    for (let i = 0; i < stage.echo; i++) {
      const body = s.trail[s.trail.length - 1 - i];
      const box = body && bodyBox(body);
      stage.hatches.forEach((h) => {
        add(box && holds(box, h.plate) ? 1 : 0, 2);
      });
    }
  return k;
}

interface Node {
  state: State;
  from: Node | null;
  what: Act | null;
  moves: number;
  end: boolean;
}

export interface Limits {
  /** Give up after looking at this many states. */
  most?: number;
  /** Leave these out, to see whether a room can be done without them. */
  allow?: (what: Act, state: State) => boolean;
}

/**
 * The best way from here to the end of this stage, or null. Looks at everything that costs
 * no shift or power first, in order of moves, then at everything that costs one, and so on.
 */
export function solveStage(room: Room, from: State, limits: Limits = {}): Plan | null {
  const { most = 3_000_000, allow } = limits;
  const seen = new Set<number>();
  let looked = 0;
  /** Nodes that cost one more, by the moves it took to get there. */
  let queue: Node[][] = [[{ state: from, from: null, what: null, moves: 0, end: false }]];
  while (queue.length) {
    const later: Node[][] = [];
    for (let moves = 0; moves < queue.length; moves++) {
      for (const node of queue[moves] ?? []) {
        if (node.end) return wayTo(node);
        const { state } = node;
        const id = stateKey(room, state);
        if (seen.has(id)) continue;
        seen.add(id);
        if (++looked > most) return null;
        for (const what of choices(room, state)) {
          if (allow && !allow(what, state)) continue;
          const result = act(room, state, what);
          if (!result.ok) continue;
          const free = what.kind === "step";
          const next: Node = {
            state: result.state,
            from: node,
            what,
            moves: moves + (free ? 1 : 0),
            end: result.state.won || result.state.stage !== from.stage,
          };
          if (result.events.some((e) => e.kind === "hit")) continue;
          const into = free ? queue : later;
          if (!into[next.moves]) into[next.moves] = [];
          into[next.moves].push(next);
        }
      }
    }
    queue = later;
  }
  return null;
}

function wayTo(end: Node): Plan {
  const acts: Act[] = [];
  for (let n: Node | null = end; n?.what; n = n.from) acts.unshift(n.what);
  return {
    acts,
    moves: acts.filter((a) => a.kind === "step").length,
    shifts: acts.filter((a) => a.kind === "shift").length,
    powers: acts.filter((a) => a.kind === "power").length,
  };
}

/** The best way through every stage of a room. */
export function solveRoom(room: Room, limits: Limits = {}): Plan | null {
  const all: Plan = { acts: [], moves: 0, shifts: 0, powers: 0 };
  for (let i = 0; i < room.stages.length; i++) {
    const way = solveStage(room, begin(room, i), limits);
    if (!way) return null;
    all.acts.push(...way.acts);
    all.moves += way.moves;
    all.shifts += way.shifts;
    all.powers += way.powers;
  }
  return all;
}

export interface Survey {
  /** How many places and moments he can get into. */
  states: number;
  /** Those from which the stage can't be finished, however many shifts and powers he had. */
  stuck: State[];
}

/** Goes everywhere in a stage, with shifts and powers to spare, looking for traps. */
export function survey(room: Room, stage: number): Survey {
  const plenty = (s: State): State => {
    const full = room.stages[stage];
    return { ...s, shifts: full.shifts, powers: full.powers };
  };
  const ids = new Map<number, number>();
  const states: State[] = [];
  const back: number[][] = [];
  const done: number[] = [];
  const visit = (s: State) => {
    const id = stateKey(room, s, false);
    const old = ids.get(id);
    if (old !== undefined) return old;
    ids.set(id, states.length);
    states.push(s);
    back.push([]);
    return states.length - 1;
  };
  visit(plenty(begin(room, stage)));
  for (let i = 0; i < states.length; i++) {
    for (const what of choices(room, states[i])) {
      const result = act(room, states[i], what);
      if (!result.ok) continue;
      if (result.state.won || result.state.stage !== stage) {
        done.push(i);
        continue;
      }
      back[visit(plenty(result.state))].push(i);
    }
  }
  const good = new Set(done);
  for (const i of good) for (const j of back[i]) good.add(j);
  return { states: states.length, stuck: states.filter((_, i) => !good.has(i)) };
}
