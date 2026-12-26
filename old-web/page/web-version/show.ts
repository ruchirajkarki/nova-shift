/**
 * What is on screen right now, easing towards what the rules say. The rules jump from step
 * to step; everything drawn reads from here instead, so it moves.
 */

import {
  type Box,
  bearings,
  bodyBox,
  type Dim,
  type Event,
  type LevelText,
  lineAxis,
  type Point,
  type Room,
  type Stage,
  type State,
} from "@khelghar/nova-shift";
import * as THREE from "three";

/** Half the thickness of a cut-out in the Flat. */
export const PAPER = 0.36;

export const ease = (now: number, goal: number, speed: number, dt: number) =>
  goal + (now - goal) * Math.exp(-speed * dt);

const nearest = (from: number, to: number) => {
  const d = (to - from) % (Math.PI * 2);
  return from + (d > Math.PI ? d - Math.PI * 2 : d < -Math.PI ? d + Math.PI * 2 : d);
};

export interface Extent {
  low: [number, number, number];
  high: [number, number, number];
  /** 1 it crosses this slice, 0 it doesn't. */
  here: number;
  /** In 4D: it is in the next layer and he would touch it. */
  near: boolean;
}

export type Moment = "hit" | "key" | "goal" | "shift" | "refuse" | "power" | "stage" | "land";

export class Show {
  room: Room;
  level: LevelText;
  state: State;
  /** Looking at another dimension without going there. */
  peek: Dim | null = null;
  /** Where he is drawn. */
  readonly at = new THREE.Vector3();
  layer = 0;
  /** 1 right after a beat, falling to 0: how far moving things still have to go. */
  lag = 0;
  /** 1 a spark, 0 a body. */
  spark = 1;
  /** 1 a paper cut-out, 0 solid. */
  flat = 0;
  /** 1 in two places at once. */
  twin = 0;
  /** -1 feet up, 1 feet down. */
  upright = 1;
  /** Which way he faces, round the up axis. */
  yaw = 0;
  /** Quarter turns, eased. */
  turn = 0;
  hush = 0;
  shake = 0;
  hop = 1;
  hopLeft = false;
  sinceMove = 0;
  time = 0;
  won = 0;
  /** Set by a drag: how far the player has leaned the camera. */
  readonly lean = new THREE.Vector2();
  still = false;
  private face = 0;
  private readonly watchers = new Set<(what: Moment, at: THREE.Vector3) => void>();

  constructor(level: LevelText, room: Room, state: State) {
    this.level = level;
    this.room = room;
    this.state = state;
    this.jump();
  }

  get stage(): Stage {
    return this.room.stages[this.state.stage];
  }

  get dim(): Dim {
    return this.peek ?? this.state.dim;
  }

  on(watcher: (what: Moment, at: THREE.Vector3) => void) {
    this.watchers.add(watcher);
    return () => {
      this.watchers.delete(watcher);
    };
  }

  say(what: Moment, at: THREE.Vector3 = this.at) {
    for (const watcher of this.watchers) watcher(what, at);
  }

  /** Everything at once where it belongs, for a new room or an undo. */
  jump(state = this.state) {
    this.state = state;
    this.at.set(state.at[0], state.at[1], state.at[2]);
    this.layer = state.at[3];
    this.lag = 0;
    this.turn = state.turn;
    this.upright = -state.fall;
    this.won = 0;
    this.face = this.yaw = this.aim(1);
    this.settleForm(1);
  }

  /** Back to an earlier moment, for undo and restart. He glides there and faces the same way. */
  jumpTo(state: State) {
    this.state = state;
    this.lag = 0;
    this.won = 0;
    this.peek = null;
  }

  /** The way he looks: along the line, turned a little to us while he is flat. */
  private aim(sign: number) {
    const [axis, by] = bearings(this.state.turn).right;
    const way = sign * by;
    return axis === 0 ? (way > 0 ? Math.PI / 2 : -Math.PI / 2) : way > 0 ? 0 : Math.PI;
  }

  step(next: State, events: readonly Event[]) {
    const old = this.state;
    const beat = next.beat !== old.beat && next.stage === old.stage;
    this.state = next;
    const hit = events.find((e) => e.kind === "hit");
    if (hit?.kind === "hit") {
      this.say("hit", new THREE.Vector3(hit.at[0], hit.at[1], hit.at[2]));
      if (!this.still) this.shake = 1;
      this.lag = 0;
    } else if (beat) this.lag = 1;
    const dx = next.at[0] - old.at[0];
    const dz = next.at[2] - old.at[2];
    if ((dx || dz) && !hit && next.stage === old.stage) {
      if (next.dim >= 3)
        this.face = dx ? (dx > 0 ? Math.PI / 2 : -Math.PI / 2) : dz > 0 ? 0 : Math.PI;
      else {
        const [axis, by] = bearings(next.turn).right;
        this.face = this.aim(Math.sign((axis === 0 ? dx : dz) * by));
      }
    }
    if (next.moves !== old.moves) {
      this.hop = 0;
      this.hopLeft = !this.hopLeft;
      this.sinceMove = 0;
    }
    if (next.turn !== old.turn) this.face -= Math.PI / 2;
    if (next.dim !== old.dim && next.stage === old.stage) this.say("shift");
    if (events.some((e) => e.kind === "key")) this.say("key");
    if (events.some((e) => e.kind === "fell" && e.cells > 1)) this.say("land");
    if (events.some((e) => e.kind === "stage")) {
      this.say("stage");
      if (!this.still) this.shake = 1.4;
      this.lag = 0;
    }
    if (next.won && !old.won) this.say("goal");
  }

  private settleForm(k: number) {
    const { dim } = this;
    const mix = (a: number, b: number) => a + (b - a) * k;
    this.spark = mix(this.spark, dim === 1 ? 1 : 0);
    this.flat = mix(this.flat, dim === 2 ? 1 : 0);
    this.twin = mix(this.twin, dim === 4 ? 1 : 0);
  }

  tick(dt: number) {
    const { state } = this;
    this.time += dt;
    this.sinceMove += dt;
    const quick = this.still ? 60 : 13;
    const [x, y, z, w] = state.at;
    const far = Math.abs(x - this.at.x) + Math.abs(z - this.at.z) > 5;
    this.at.x = ease(this.at.x, x, far ? 7 : quick, dt);
    this.at.z = ease(this.at.z, z, far ? 7 : quick, dt);
    // Climbing is quick, falling gathers speed.
    const drop = y - this.at.y;
    this.at.y = ease(this.at.y, y, Math.abs(drop) > 1.2 ? 8 : 15, dt);
    this.layer = ease(this.layer, w, 9, dt);
    this.lag = this.still ? 0 : Math.max(0, this.lag - dt * 6.5);
    this.settleForm(1 - Math.exp(-(this.still ? 40 : 8) * dt));
    this.upright = ease(this.upright, -state.fall, 9, dt);
    this.turn = ease(
      this.turn,
      this.turn + shortTurn(this.turn, state.turn),
      this.still ? 60 : 5.5,
      dt,
    );
    this.yaw = ease(this.yaw, nearest(this.yaw, this.face), 12, dt);
    this.hush = ease(this.hush, state.held ? 1 : 0, 7, dt);
    this.hop = Math.min(1, this.hop + dt * 6.5);
    this.shake = Math.max(0, this.shake - dt * 2.4);
    this.won = state.won ? this.won + dt : 0;
  }

  /** Which way the drawn world has turned, in radians. */
  get angle() {
    return (this.turn * Math.PI) / 2;
  }

  /** Where a box shows in the slice being looked at. */
  extent(box: Box): Extent {
    const { dim, state } = this;
    const { at } = state;
    const depth = lineAxis(state.turn) === 0 ? 2 : 0;
    const crosses = (axis: number) => box.from[axis] <= at[axis] && box.to[axis] >= at[axis];
    const low: [number, number, number] = [0, 0, 0];
    const high: [number, number, number] = [0, 0, 0];
    for (let i = 0; i < 3; i++) {
      low[i] = box.from[i] - 0.5;
      high[i] = box.to[i] + 0.5;
    }
    let here = crosses(3);
    if (dim === 1) {
      here = here && crosses(1);
      if (crosses(1)) {
        low[1] = at[1] - 0.62;
        high[1] = at[1] + 0.62;
      }
    }
    if (dim <= 2) {
      here = here && crosses(depth);
      if (crosses(depth)) {
        low[depth] = at[depth] - PAPER;
        high[depth] = at[depth] + PAPER;
      }
    }
    const body = bodyBox(state);
    const near = dim === 4 && !here && box.from[3] <= body.to[3] && box.to[3] >= body.from[3];
    return { low, high, here: here ? 1 : 0, near };
  }

  /** Is this single place in the slice being looked at? */
  inSlice(p: Point) {
    const { at, turn } = this.state;
    if (this.dim < 4 && p[3] !== at[3]) return false;
    if (this.dim === 4 && Math.abs(p[3] - at[3]) > 1) return false;
    const depth = lineAxis(turn) === 0 ? 2 : 0;
    if (this.dim <= 2 && p[depth] !== at[depth]) return false;
    return this.dim > 1 || p[1] === at[1];
  }
}

function shortTurn(from: number, to: number) {
  const d = (((to - from) % 4) + 4) % 4;
  return d > 2 ? d - 4 : d;
}
