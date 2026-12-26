/**
 * What a room is made of. A room has four axes: 0 is left and right, 1 is up and
 * down, 2 is near and far (bigger is nearer), 3 is the hidden one. Everything sits
 * on whole numbers.
 *
 * Rooms are written with only the axes they care about: whatever is left out runs
 * through the whole room (for a box) or sits in the middle (for a point).
 */

export type Dim = 1 | 2 | 3 | 4;
export type Point = readonly [number, number, number, number];
export type Short = readonly number[];

export type PowerName = "pause" | "flip" | "turn" | "phase";
/** The one power each dimension has. */
export const POWER_OF: Record<Dim, PowerName> = { 1: "pause", 2: "flip", 3: "turn", 4: "phase" };

/** How long Pause holds everything but Nova, in steps. */
export const PAUSE_BEATS = 4;

export type Look = "stone" | "glass" | "guardian";

export interface WallText {
  from: Short;
  to: Short;
  look?: Look;
}

/** Shut on `#`, open on `.`, one mark for each beat, round and round. Never shuts on Nova. */
export interface GateText {
  from: Short;
  to: Short;
  beat: string;
}

/**
 * A light on the line. It burns on `#` and is dark on `.`, one mark for each beat since it
 * set off. While it burns, touching it throws Nova back to where the stage began.
 */
export interface LightText {
  /** The cell its front starts in. */
  at: number;
  length: number;
  /** Cells a beat. Below zero it comes from the right. 0 stays where it is. */
  speed: number;
  /** A new one sets off every so many beats. */
  every: number;
  glow: string;
  /** How far it flies before it is gone. */
  reach?: number;
}

/** A ball in four dimensions. What shows in three is the part that crosses Nova's layer. */
export interface BallText {
  at: readonly [number, number, number];
  r: number;
  /** Its place along the hidden axis, one for each beat. More than one and it is on the move. */
  drift: readonly number[];
}

/**
 * A block that goes from place to place. It shoves Nova along if there is room behind him,
 * and throws him back to where the stage began if there isn't.
 */
export interface MoverText {
  from: Short;
  to: Short;
  /** How far it is from there, for each beat. A place outside the room is out of the way. */
  path: readonly Short[];
  /** Beats it stays in each place. */
  stay?: number;
  look?: Look;
}

/** The ways a beam can point, as seen from here: they turn when the room does. */
export const SIDES = ["right", "far", "left", "near"] as const;
export type Side = (typeof SIDES)[number];

/**
 * A straight light from one side of a box, as wide as the box, stopped by walls. It always
 * points the same way as seen from here, whichever way the room is turned.
 */
export interface BeamText {
  from: Short;
  to: Short;
  way: Side;
  /** Quarter turns it makes by itself, one mark for each beat, round and round. */
  sweep?: readonly number[];
  /** Points one way in the room instead, and turns with it. */
  fixed?: boolean;
}

/** Solid, except while somebody stands on its plate. */
export interface HatchText {
  from: Short;
  to: Short;
  plate: Short;
}

export interface KeyText {
  /** Where it is. More than one and it goes from place to place. */
  path: readonly Short[];
  /** Beats it stays in each place. */
  stay?: number;
}

export interface DoorText {
  from: Short;
  to: Short;
  /** Which key opens it, by its place in `keys`. */
  key: number;
}

export type Powers = Partial<Record<PowerName, number>>;

/** A room has one stage, a guardian may have more. Each has its own shifts and powers. */
export interface StageText {
  start: { at: Short; dim: Dim };
  /** Left out where there is nothing to reach, only to find. */
  goal?: Short;
  /** Only these, if the stage has fewer than the room. */
  dims?: readonly Dim[];
  /** Nothing is counted and nothing runs out. */
  free?: boolean;
  shifts: number;
  powers?: Powers;
  walls?: readonly WallText[];
  gates?: readonly GateText[];
  lights?: readonly LightText[];
  balls?: readonly BallText[];
  keys?: readonly KeyText[];
  doors?: readonly DoorText[];
  movers?: readonly MoverText[];
  beams?: readonly BeamText[];
  hatches?: readonly HatchText[];
  /** Down turns over by itself on `#`, one mark for each beat, round and round. */
  tide?: string;
  /** Where the Follower sits: it takes a step towards Nova whenever he takes one. */
  follower?: number;
  /** A second Nova does what he did, so many beats late. */
  echo?: number;
  /** All that is shown of it in 4D, where the rest is solid. */
  part?: { from: Short; to: Short };
}

export interface RoomText {
  size: Short;
  /** The dimensions this room has. */
  dims: readonly Dim[];
  /** Walls that every stage shares. */
  walls?: readonly WallText[];
  stages: readonly StageText[];
}

export interface Box {
  from: Point;
  to: Point;
}
export interface Wall extends Box {
  look: Look;
}
export interface Gate extends Box {
  beat: string;
}
export interface Light {
  at: number;
  length: number;
  speed: number;
  every: number;
  glow: string;
  reach: number;
}
export interface Ball {
  at: readonly [number, number, number];
  r: number;
  drift: readonly number[];
  moving: boolean;
}
export interface Key {
  path: readonly Point[];
  stay: number;
}
export interface Door extends Box {
  key: number;
}
export interface Mover extends Box {
  path: readonly Point[];
  stay: number;
  look: Look;
}
export interface Beam extends Box {
  /** Its place in SIDES. */
  way: number;
  sweep: readonly number[];
  fixed: boolean;
}
export interface Hatch extends Box {
  plate: Point;
}

export interface Stage {
  start: { at: Point; dim: Dim };
  goal: Point;
  dims: readonly Dim[];
  free: boolean;
  shifts: number;
  powers: Record<PowerName, number>;
  walls: readonly Wall[];
  gates: readonly Gate[];
  lights: readonly Light[];
  balls: readonly Ball[];
  keys: readonly Key[];
  doors: readonly Door[];
  movers: readonly Mover[];
  beams: readonly Beam[];
  hatches: readonly Hatch[];
  tide: string;
  /** -1 where there is none. */
  follower: number;
  /** 0 where there is none. */
  echo: number;
  part: Box | null;
  /** After this many beats everything is back where it was. */
  cycle: number;
}

export interface Room {
  size: Point;
  dims: readonly Dim[];
  stages: readonly Stage[];
}

/** Where the goal is when there is none. */
const NOWHERE: Point = [-9, -9, -9, -9];

const gcd = (a: number, b: number): number => (b ? gcd(b, a % b) : a);
const lcm = (a: number, b: number) => (a / gcd(a, b)) * b;

export function buildRoom(text: RoomText): Room {
  const size = [0, 1, 2, 3].map((i) => text.size[i] ?? 1) as unknown as Point;
  const whole = (short: Short, rest: (axis: number) => number) =>
    [0, 1, 2, 3].map((i) => short[i] ?? rest(i)) as unknown as Point;
  const point = (short: Short) => whole(short, (i) => Math.floor(size[i] / 2));
  const box = (b: { from: Short; to: Short }): Box => ({
    from: whole(b.from, () => 0),
    to: whole(b.to, (i) => size[i] - 1).map((v, i) => Math.min(v, size[i] - 1)) as unknown as Point,
  });
  const shared = text.walls ?? [];
  return {
    size,
    dims: text.dims,
    stages: text.stages.map((s) => {
      const gates = (s.gates ?? []).map((g) => ({ ...box(g), beat: g.beat }));
      const lights = (s.lights ?? []).map((l) => ({ ...l, reach: l.reach ?? size[0] }));
      const balls = (s.balls ?? []).map((b) => ({ ...b, moving: b.drift.length > 1 }));
      const keys = (s.keys ?? []).map((k) => ({ path: k.path.map(point), stay: k.stay ?? 1 }));
      const movers = (s.movers ?? []).map((m) => ({
        ...box(m),
        path: m.path.map((p) => whole(p, () => 0)),
        stay: m.stay ?? 1,
        look: m.look ?? "stone",
      }));
      const beams = (s.beams ?? []).map((b) => ({
        ...box(b),
        way: SIDES.indexOf(b.way),
        sweep: b.sweep ?? [0],
        fixed: b.fixed ?? false,
      }));
      const tide = s.tide ?? "";
      const cycle = [
        ...movers.map((m) => m.path.length * m.stay),
        ...beams.map((b) => b.sweep.length),
        tide.length || 1,
        ...gates.map((g) => g.beat.length),
        ...lights.map((l) => l.every),
        ...balls.map((b) => b.drift.length),
        ...keys.map((k) => (k.path.length > 1 ? k.path.length * k.stay : 1)),
      ].reduce(lcm, 1);
      return {
        start: { at: point(s.start.at), dim: s.start.dim },
        goal: s.goal ? point(s.goal) : NOWHERE,
        dims: s.dims ?? text.dims,
        free: s.free ?? false,
        shifts: s.shifts,
        powers: { pause: 0, flip: 0, turn: 0, phase: 0, ...s.powers },
        walls: [...shared, ...(s.walls ?? [])].map((w) => ({
          ...box(w),
          look: w.look ?? "stone",
        })),
        gates,
        lights,
        balls,
        keys,
        doors: (s.doors ?? []).map((d) => ({ ...box(d), key: d.key })),
        movers,
        beams,
        hatches: (s.hatches ?? []).map((h) => ({ ...box(h), plate: point(h.plate) })),
        tide,
        follower: s.follower ?? -1,
        echo: s.echo ?? 0,
        part: s.part ? box(s.part) : null,
        cycle,
      };
    }),
  };
}
