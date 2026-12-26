/**
 * The rules. Nova is as wide as the dimension he is in: three cells along every axis he
 * has, one along the rest. That one fact decides what he fits through.
 *
 * Time moves in beats, one for each step he takes, so nothing here ever needs a clock.
 */

import {
  type Ball,
  type Beam,
  type Box,
  type Dim,
  type Key,
  type Light,
  type Mover,
  PAUSE_BEATS,
  POWER_OF,
  type Point,
  type PowerName,
  type Room,
  type Stage,
} from "./room";

/** All it takes to know which cells he fills. */
export interface Body {
  at: Point;
  dim: Dim;
  turn: number;
  /** Phase: one layer thick along the hidden axis, until he leaves 4D. */
  thin: boolean;
}

export interface State extends Body {
  stage: number;
  /** Quarter turns the room has made. Decides which way "right" is, and what a fold keeps. */
  turn: number;
  /** Which way he falls along the second axis: -1 down, 1 up. */
  fall: 1 | -1;
  beat: number;
  /** Steps left before time moves again. */
  held: number;
  /** One bit for each key he has. */
  keys: number;
  /** The cell the Follower is in, or -1. */
  foe: number;
  /** Where he was on the last few beats, oldest first, if there is an echo of him. */
  trail: readonly Body[];
  shifts: number;
  powers: Readonly<Record<PowerName, number>>;
  /** Counted over the whole room, across stages. */
  moves: number;
  usedShifts: number;
  usedPowers: number;
  won: boolean;
}

export type Way = "right" | "left" | "far" | "near" | "ana" | "kata" | "wait";
export type Act = { kind: "step"; way: Way } | { kind: "shift"; dim: Dim } | { kind: "power" };

export type Refusal =
  /** Something is in the way. */
  | "wall"
  /** Nothing below to land on. */
  | "drop"
  /** No room for the wider body. */
  | "tight"
  /** He would be standing in a light. */
  | "seen"
  /** None left. */
  | "spent"
  /** This room, or this dimension, doesn't have it. */
  | "never";

export type Event =
  | { kind: "key"; key: number }
  /** A light or a moving ball caught him, and the stage starts again. */
  | { kind: "hit"; at: Point }
  | { kind: "fell"; cells: number }
  /** A block shoved him along. */
  | { kind: "shoved" }
  /** A gate shut on the Follower. */
  | { kind: "gone"; at: Point }
  /** Down has turned over. */
  | { kind: "tide" }
  | { kind: "stage"; stage: number }
  | { kind: "won" };

export type Outcome = { ok: true; state: State; events: Event[] } | { ok: false; why: Refusal };

const no = (why: Refusal): Outcome => ({ ok: false, why });

/** The world axis and direction of "right" and "far" after so many quarter turns. */
export function bearings(turn: number) {
  return (
    [
      { right: [0, 1], far: [2, -1] },
      { right: [2, -1], far: [0, -1] },
      { right: [0, -1], far: [2, 1] },
      { right: [2, 1], far: [0, 1] },
    ] as const
  )[((turn % 4) + 4) % 4];
}

/** The axis he keeps when he goes flat. */
export const lineAxis = (turn: number): 0 | 2 => (turn % 2 ? 2 : 0);

/** How far his body reaches from its middle along each axis: 1 or 0. */
export function reach(dim: Dim, turn: number, thin: boolean): Point {
  if (dim === 4) return [1, 1, 1, thin ? 0 : 1];
  if (dim === 3) return [1, 1, 1, 0];
  const tall = dim === 2 ? 1 : 0;
  return turn % 2 ? [0, tall, 1, 0] : [1, tall, 0, 0];
}

export function bodyBox({ at, dim, turn, thin }: Body): Box {
  const r = reach(dim, turn, thin);
  return {
    from: [at[0] - r[0], at[1] - r[1], at[2] - r[2], at[3] - r[3]],
    to: [at[0] + r[0], at[1] + r[1], at[2] + r[2], at[3] + r[3]],
  };
}

export function touches(a: Box, b: Box) {
  for (let i = 0; i < 4; i++) if (a.from[i] > b.to[i] || b.from[i] > a.to[i]) return false;
  return true;
}

export const holds = (box: Box, p: Point) => touches(box, { from: p, to: p });

export const gateShut = (gate: { beat: string }, beat: number) =>
  gate.beat[beat % gate.beat.length] === "#";

export interface Glow {
  /** The cells it covers along the line. */
  from: number;
  to: number;
  lit: boolean;
  /** Beats since it set off. */
  age: number;
}

/** Every light in the air at this beat, as if they had always been coming. */
export function glows(light: Light, beat: number): Glow[] {
  const out: Glow[] = [];
  const { speed, every, length, glow, reach: far } = light;
  for (let age = beat % every; ; age += every) {
    const gone = Math.abs(speed) * age;
    if (gone > far || (speed === 0 && age >= every)) break;
    const front = light.at + speed * age;
    const back = front - (speed < 0 ? -1 : 1) * (length - 1);
    out.push({
      from: Math.min(front, back),
      to: Math.max(front, back),
      lit: glow[age % glow.length] === "#",
      age,
    });
  }
  return out;
}

export const ballLayer = (ball: Ball, beat: number) => ball.drift[beat % ball.drift.length];

/** How big a ball shows in one layer: its true cross-section, or nothing. */
export function ballSize(ball: Ball, beat: number, layer: number) {
  const off = layer - ballLayer(ball, beat);
  const left = ball.r * ball.r - off * off;
  return left > 0 ? Math.sqrt(left) : 0;
}

function ballTouches(ball: Ball, beat: number, body: Box) {
  const c = [...ball.at, ballLayer(ball, beat)];
  let d = 0;
  for (let i = 0; i < 4; i++) {
    const near = Math.min(Math.max(c[i], body.from[i]), body.to[i]);
    d += (near - c[i]) ** 2;
  }
  // Half a cell of room, so a ball that only brushes a corner is not in the way.
  return d < ball.r * ball.r;
}

export const keyAt = (key: Key, beat: number): Point =>
  key.path[Math.floor(beat / key.stay) % key.path.length];

const shifted = (box: Box, by: Point): Box => ({
  from: box.from.map((v, i) => v + by[i]) as unknown as Point,
  to: box.to.map((v, i) => v + by[i]) as unknown as Point,
});

export const moverOff = (mover: Mover, beat: number): Point =>
  mover.path[Math.floor(beat / mover.stay) % mover.path.length];

export const moverBox = (mover: Mover, beat: number) => shifted(mover, moverOff(mover, beat));

/** The echo of him, once it has started. */
export const echoOf = (stage: Stage, state: State): Body | null =>
  stage.echo && state.trail.length === stage.echo ? state.trail[0] : null;

/** Is somebody standing on this plate? A plate only counts where he is, not where he goes. */
export function pressed(stage: Stage, state: State, plate: Point) {
  if (holds(bodyBox(state), plate)) return true;
  const echo = echoOf(stage, state);
  return !!echo && holds(bodyBox(echo), plate);
}

/** The world axis and direction a beam points in at this moment. */
export function beamWay(beam: Beam, turn: number, beat: number) {
  const { right } = bearings(
    (beam.fixed ? 0 : turn) + beam.way + beam.sweep[beat % beam.sweep.length],
  );
  return right;
}

/** Can the beam's light get to this cell? Walls, shut gates and shut doors stop it. */
export function litBy(room: Room, state: State, beam: Beam, cell: Point) {
  const [axis, by] = beamWay(beam, state.turn, state.beat);
  for (let i = 0; i < 4; i++)
    if (i !== axis && (cell[i] < beam.from[i] || cell[i] > beam.to[i])) return false;
  const edge = by > 0 ? beam.to[axis] : beam.from[axis];
  if ((cell[axis] - edge) * by <= 0) return false;
  const line = (v: number): Point => cell.map((c, i) => (i === axis ? v : c)) as unknown as Point;
  const path: Box =
    by > 0 ? { from: line(edge + 1), to: cell } : { from: cell, to: line(edge - 1) };
  const stage = room.stages[state.stage];
  return !(
    stage.walls.some((w) => touches(w, path)) ||
    stage.gates.some((g) => gateShut(g, state.beat) && touches(g, path)) ||
    stage.doors.some((d) => !(state.keys & (1 << d.key)) && touches(d, path)) ||
    stage.movers.some((m) => touches(moverBox(m, state.beat), path)) ||
    stage.balls.some((b) => !b.moving && ballTouches(b, state.beat, path))
  );
}

function seenBy(room: Room, state: State, beam: Beam) {
  const { from, to } = bodyBox(state);
  for (let x = from[0]; x <= to[0]; x++)
    for (let y = from[1]; y <= to[1]; y++)
      for (let z = from[2]; z <= to[2]; z++)
        for (let w = from[3]; w <= to[3]; w++)
          if (litBy(room, state, beam, [x, y, z, w])) return true;
  return false;
}

/** Can this body be here at this beat? `was` is where he is now: a gate never shuts on him. */
export function fits(room: Room, state: State, body: Body, was: Body = state) {
  const box = bodyBox(body);
  for (let i = 0; i < 4; i++) {
    // Thin or not, he keeps the width of a body from the edge, or he could never grow back.
    const edge = room.size[i] > 2 ? 1 : 0;
    if (body.at[i] < edge || body.at[i] >= room.size[i] - edge) return false;
  }
  const stage = room.stages[state.stage];
  for (const wall of stage.walls) if (touches(wall, box)) return false;
  for (const door of stage.doors)
    if (!(state.keys & (1 << door.key)) && touches(door, box)) return false;
  for (const ball of stage.balls)
    if (!ball.moving && ballTouches(ball, state.beat, box)) return false;
  for (const mover of stage.movers) if (touches(moverBox(mover, state.beat), box)) return false;
  for (const beam of stage.beams) if (touches(beam, box)) return false;
  if (state.foe >= 0 && box.from[0] <= state.foe && box.to[0] >= state.foe) return false;
  for (const hatch of stage.hatches)
    if (touches(hatch, box) && !touches(hatch, bodyBox(was)) && !pressed(stage, state, hatch.plate))
      return false;
  for (const gate of stage.gates)
    if (gateShut(gate, state.beat) && touches(gate, box) && !touches(gate, bodyBox(was)))
      return false;
  return true;
}

function caught(room: Room, state: State) {
  const stage = room.stages[state.stage];
  const box = bodyBox(state);
  return (
    stage.beams.some((b) => seenBy(room, state, b)) ||
    stage.lights.some((l) =>
      glows(l, state.beat).some((g) => g.lit && g.from <= box.to[0] && g.to >= box.from[0]),
    ) ||
    stage.balls.some((b) => b.moving && ballTouches(b, state.beat, box))
  );
}

const moved = (at: Point, axis: number, by: number): Point =>
  at.map((v, i) => (i === axis ? v + by : v)) as unknown as Point;

/** Where he lands from here, or null if there is nothing below. A line has no down. */
function land(room: Room, state: State, body: Body, was: Body): Point | null {
  if (body.dim === 1) return body.at;
  let { at } = body;
  for (;;) {
    if (standsOn(room, state, body, at)) return at;
    const next = moved(at, 1, state.fall);
    if (next[1] < 1 || next[1] > room.size[1] - 2) return null;
    if (!fits(room, state, { ...body, at: next }, was)) return at;
    at = next;
  }
}

/** Is anything solid right under his feet? */
function standsOn(room: Room, state: State, body: Body, at: Point) {
  const box = bodyBox({ ...body, at });
  const row = state.fall < 0 ? box.from[1] - 1 : box.to[1] + 1;
  if (row < 0 || row >= room.size[1]) return false;
  const under: Box = {
    from: [box.from[0], row, box.from[2], box.from[3]],
    to: [box.to[0], row, box.to[2], box.to[3]],
  };
  const stage = room.stages[state.stage];
  return (
    stage.walls.some((w) => touches(w, under)) ||
    stage.doors.some((d) => !(state.keys & (1 << d.key)) && touches(d, under)) ||
    stage.gates.some((g) => gateShut(g, state.beat) && touches(g, under)) ||
    stage.balls.some((b) => !b.moving && ballTouches(b, state.beat, under)) ||
    stage.movers.some((m) => touches(moverBox(m, state.beat), under)) ||
    stage.beams.some((b) => touches(b, under)) ||
    stage.hatches.some((h) => touches(h, under) && !pressed(stage, state, h.plate))
  );
}

function fresh(room: Room, index: number): State {
  const stage = room.stages[index];
  return {
    stage: index,
    at: stage.start.at,
    dim: stage.start.dim,
    turn: 0,
    fall: -1,
    thin: false,
    beat: 0,
    held: 0,
    keys: 0,
    foe: stage.follower,
    trail: [],
    shifts: stage.shifts,
    powers: stage.powers,
    moves: 0,
    usedShifts: 0,
    usedPowers: 0,
    won: false,
  };
}

export const begin = (room: Room, stage = 0): State => fresh(room, stage);

/** Keys, the goal, and the next stage. */
function settle(room: Room, state: State, events: Event[]): Outcome {
  const stage = room.stages[state.stage];
  const box = bodyBox(state);
  let { keys } = state;
  stage.keys.forEach((key, i) => {
    if (keys & (1 << i) || !holds(box, keyAt(key, state.beat))) return;
    keys |= 1 << i;
    events.push({ kind: "key", key: i });
  });
  let next: State = keys === state.keys ? state : { ...state, keys };
  if (holds(box, stage.goal)) {
    if (state.stage + 1 < room.stages.length) {
      const { moves, usedShifts, usedPowers } = next;
      next = { ...fresh(room, state.stage + 1), moves, usedShifts, usedPowers };
      events.push({ kind: "stage", stage: next.stage });
    } else {
      next = { ...next, won: true };
      events.push({ kind: "won" });
    }
  }
  return { ok: true, state: next, events };
}

/** Shoved by every block that has just moved into him. Null when there is no room for it. */
function shove(room: Room, state: State, before: number): Point | null {
  const stage = room.stages[state.stage];
  let { at } = state;
  for (const mover of stage.movers) {
    if (!touches(moverBox(mover, state.beat), bodyBox({ ...state, at }))) continue;
    const now = moverOff(mover, state.beat);
    const old = moverOff(mover, before);
    at = at.map((v, i) => v + now[i] - old[i]) as unknown as Point;
  }
  if (at === state.at) return at;
  return fits(room, state, { ...state, at }) ? at : null;
}

/** The Follower takes its step, and a gate may shut on it. */
function follow(stage: Stage, state: State, stepped: boolean, events: Event[]): State {
  const next = !stepped ? state.foe : state.foe + Math.sign(state.at[0] - state.foe);
  const cell = (x: number): Box => ({ from: [x, 0, 0, 0], to: [x, 99, 99, 99] });
  const shut = (x: number) =>
    stage.gates.some((g) => gateShut(g, state.beat) && touches(g, cell(x)));
  const stopped = shut(next) || stage.walls.some((w) => touches(w, cell(next)));
  const foe = stopped ? state.foe : next;
  if (!shut(foe)) return { ...state, foe };
  events.push({ kind: "gone", at: [foe, state.at[1], state.at[2], state.at[3]] });
  return { ...state, foe: -1 };
}

/** A beat passes, and whatever moves, moves. `from` is where he was before it. */
function tick(room: Room, before: State, events: Event[], from: Body, stepped = true): Outcome {
  const stage = room.stages[before.stage];
  let state: State = before.held
    ? { ...before, held: before.held - 1 }
    : { ...before, beat: (before.beat + 1) % stage.cycle };
  if (stage.echo) {
    const { at, dim, turn, thin } = from;
    state.trail = [...before.trail, { at, dim, turn, thin }].slice(-stage.echo);
  }
  if (!before.held) {
    if (stage.tide[state.beat % stage.tide.length] === "#") {
      state.fall = state.fall < 0 ? 1 : -1;
      events.push({ kind: "tide" });
    }
    if (state.foe >= 0) state = follow(stage, state, stepped, events);
  }
  const at = shove(room, state, before.beat);
  if (at && at !== state.at) {
    events.push({ kind: "shoved" });
    state = { ...state, at };
  }
  // Right behind him it doesn't wait for a step any more.
  const near = stepped || before.held ? 1 : 2;
  const run = state.foe >= 0 && Math.abs(state.foe - state.at[0]) <= near;
  const landed = at && !run ? land(room, state, state, state) : null;
  if (!landed || caught(room, { ...state, at: landed })) {
    events.push({ kind: "hit", at: state.at });
    const { moves, usedShifts, usedPowers, keys } = state;
    state = { ...fresh(room, state.stage), moves, usedShifts, usedPowers, keys };
    return { ok: true, state, events };
  }
  if (landed[1] !== state.at[1]) {
    events.push({ kind: "fell", cells: Math.abs(landed[1] - state.at[1]) });
    state = { ...state, at: landed };
  }
  return settle(room, state, events);
}

function step(room: Room, state: State, way: Way): Outcome {
  const events: Event[] = [];
  const counted = { ...state, moves: state.moves + 1 };
  if (way === "wait") return tick(room, counted, events, state, false);
  const { right, far } = bearings(state.turn);
  const [axis, by] =
    way === "right" || way === "left"
      ? [right[0], way === "right" ? right[1] : -right[1]]
      : way === "far" || way === "near"
        ? [far[0], way === "far" ? far[1] : -far[1]]
        : [3, way === "ana" ? 1 : -1];
  if ((way === "far" || way === "near") && state.dim < 3) return no("never");
  if (axis === 3 && state.dim < 4) return no("never");
  let at = moved(state.at, axis, by);
  if (!fits(room, state, { ...state, at })) {
    // One cell up is a stair, and he climbs it by himself.
    const up = moved(state.at, 1, -state.fall);
    at = moved(up, axis, by);
    if (
      state.dim === 1 ||
      axis === 3 ||
      !fits(room, state, { ...state, at: up }) ||
      !fits(room, state, { ...state, at })
    )
      return no("wall");
  }
  const landed = land(room, state, { ...state, at }, state);
  if (!landed) return no("drop");
  const cells = Math.abs(landed[1] - at[1]);
  if (cells > 1) events.push({ kind: "fell", cells });
  return tick(room, { ...counted, at: landed }, events, state);
}

function shift(room: Room, state: State, dim: Dim): Outcome {
  const { dims, free } = room.stages[state.stage];
  if (dim === state.dim || !dims.includes(dim)) return no("never");
  if (!state.shifts) return no("spent");
  const body: Body = { at: state.at, dim, turn: state.turn, thin: false };
  if (!fits(room, state, body)) return no("tight");
  const landed = land(room, state, body, state);
  if (!landed) return no("drop");
  const next: State = {
    ...state,
    ...body,
    at: landed,
    shifts: free ? state.shifts : state.shifts - 1,
    usedShifts: state.usedShifts + 1,
  };
  if (caught(room, next)) return no("seen");
  const cells = Math.abs(landed[1] - state.at[1]);
  return settle(room, next, cells ? [{ kind: "fell", cells }] : []);
}

function power(room: Room, state: State): Outcome {
  const name = POWER_OF[state.dim];
  if (!room.stages[state.stage].powers[name]) return no("never");
  if (!state.powers[name]) return no("spent");
  const next: State = {
    ...state,
    powers: room.stages[state.stage].free
      ? state.powers
      : { ...state.powers, [name]: state.powers[name] - 1 },
    usedPowers: state.usedPowers + 1,
  };
  if (name === "pause") {
    if (state.held === PAUSE_BEATS) return no("never");
    return { ok: true, state: { ...next, held: PAUSE_BEATS }, events: [] };
  }
  if (name === "turn") {
    const turned = { ...next, turn: (state.turn + 1) % 4 };
    // A beam comes round with the room, and he won't turn it onto himself.
    return caught(room, turned) ? no("seen") : { ok: true, state: turned, events: [] };
  }
  if (name === "phase") {
    if (state.thin) return no("never");
    return { ok: true, state: { ...next, thin: true }, events: [] };
  }
  const over: State = { ...next, fall: state.fall < 0 ? 1 : -1 };
  const landed = land(room, over, over, over);
  if (!landed) return no("drop");
  if (caught(room, { ...over, at: landed })) return no("seen");
  const cells = Math.abs(landed[1] - state.at[1]);
  return settle(room, { ...over, at: landed }, cells ? [{ kind: "fell", cells }] : []);
}

export function act(room: Room, state: State, what: Act): Outcome {
  if (state.won) return no("never");
  if (what.kind === "step") return step(room, state, what.way);
  if (what.kind === "shift") return shift(room, state, what.dim);
  return power(room, state);
}

/** Does anything in this stage move by itself? Only then is waiting worth a button. */
export const hasTime = (stage: Stage) => stage.cycle > 1;

/** Everything he could try from here. */
export function choices(room: Room, state: State): Act[] {
  const out: Act[] = [];
  // First, so that a hint says to wait rather than to pace up and down.
  if (hasTime(room.stages[state.stage])) out.push({ kind: "step", way: "wait" });
  out.push({ kind: "step", way: "right" }, { kind: "step", way: "left" });
  if (state.dim >= 3) out.push({ kind: "step", way: "far" }, { kind: "step", way: "near" });
  if (state.dim === 4) out.push({ kind: "step", way: "ana" }, { kind: "step", way: "kata" });
  if (state.shifts)
    for (const dim of room.stages[state.stage].dims)
      if (dim !== state.dim) out.push({ kind: "shift", dim });
  if (state.powers[POWER_OF[state.dim]]) out.push({ kind: "power" });
  return out;
}
