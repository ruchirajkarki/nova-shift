import { describe, expect, it } from "vitest";
import {
  type Act,
  act,
  ballSize,
  bearings,
  begin,
  bodyBox,
  buildRoom,
  choices,
  type Event,
  gateShut,
  glows,
  keyAt,
  LEVELS,
  lineAxis,
  PAUSE_BEATS,
  type Refusal,
  type Room,
  type RoomText,
  reach,
  type State,
  type Way,
} from "./index";

const step = (way: Way): Act => ({ kind: "step", way });
const POWER: Act = { kind: "power" };
const shift = (dim: 1 | 2 | 3 | 4): Act => ({ kind: "shift", dim });

function play(room: Room, state: State, ...acts: Act[]): { state: State; events: Event[] } {
  const events: Event[] = [];
  let now = state;
  for (const what of acts) {
    const result = act(room, now, what);
    if (!result.ok) throw new Error(`${JSON.stringify(what)} refused: ${result.why}`);
    now = result.state;
    events.push(...result.events);
  }
  return { state: now, events };
}

function refusal(room: Room, state: State, what: Act): Refusal | null {
  const result = act(room, state, what);
  return result.ok ? null : result.why;
}

const times = (n: number, what: Act) => Array.from({ length: n }, () => what);

const flat = (over: Partial<RoomText> & { stage?: object } = {}): Room =>
  buildRoom({
    size: [15, 9],
    dims: [1, 2],
    walls: [{ from: [0, 0], to: [14, 0] }],
    ...over,
    stages: [{ start: { at: [2, 2], dim: 2 }, goal: [13, 7], shifts: 3, ...over.stage }],
  });

describe("a room", () => {
  it("fills in what a room leaves out", () => {
    const room = buildRoom({
      size: [9, 5, 5],
      dims: [3],
      walls: [{ from: [4, 1, 3], to: [4, 4] }],
      stages: [{ start: { at: [1, 2], dim: 3 }, goal: [7, 2, 3], shifts: 0 }],
    });
    expect(room.size).toEqual([9, 5, 5, 1]);
    expect(room.stages[0].walls[0]).toEqual({
      from: [4, 1, 3, 0],
      to: [4, 4, 4, 0],
      look: "stone",
    });
    expect(room.stages[0].start.at).toEqual([1, 2, 2, 0]);
    expect(room.stages[0].powers).toEqual({ pause: 0, flip: 0, turn: 0, phase: 0 });
  });

  it("comes back to where it was after its cycle", () => {
    const room = flat({
      stage: {
        gates: [
          { from: [9, 1], to: [9, 1], beat: "#..#" },
          { from: [9, 2], to: [9, 2], beat: "#....." },
        ],
        keys: [
          {
            path: [
              [5, 2],
              [7, 2],
            ],
            stay: 5,
          },
        ],
      },
    });
    expect(room.stages[0].cycle).toBe(60);
  });
});

describe("his body", () => {
  it("is three cells wide along every axis he has and one along the rest", () => {
    expect(reach(1, 0, false)).toEqual([1, 0, 0, 0]);
    expect(reach(2, 0, false)).toEqual([1, 1, 0, 0]);
    expect(reach(3, 0, false)).toEqual([1, 1, 1, 0]);
    expect(reach(4, 0, false)).toEqual([1, 1, 1, 1]);
    expect(reach(4, 0, true)).toEqual([1, 1, 1, 0]);
  });

  it("lies along the other way when the room has turned", () => {
    expect(reach(1, 1, false)).toEqual([0, 0, 1, 0]);
    expect(reach(2, 3, false)).toEqual([0, 1, 1, 0]);
    expect(reach(2, 2, false)).toEqual([1, 1, 0, 0]);
    expect(lineAxis(0)).toBe(0);
    expect(lineAxis(1)).toBe(2);
  });

  it("sits around the cell he is in", () => {
    expect(bodyBox({ at: [4, 2, 3, 5], dim: 2, turn: 0, thin: false })).toEqual({
      from: [3, 1, 3, 5],
      to: [5, 3, 3, 5],
    });
  });

  it("turns right into far, a quarter at a time, and comes round after four", () => {
    for (let turn = 0; turn < 4; turn++) {
      const a = bearings(turn);
      expect(bearings(turn + 1).right).toEqual(a.far);
      expect(bearings(turn + 4)).toEqual(a);
    }
  });
});

describe("walking", () => {
  it("goes one cell and counts one move", () => {
    const room = flat();
    const { state } = play(room, begin(room), step("right"), step("right"), step("left"));
    expect(state.at).toEqual([3, 2, 0, 0]);
    expect(state.moves).toBe(3);
  });

  it("is stopped by a wall as soon as his side meets it, and no move is counted", () => {
    const room = flat({
      walls: [
        { from: [0, 0], to: [14, 0] },
        { from: [6, 1], to: [6, 5] },
      ],
    });
    const { state } = play(room, begin(room), step("right"), step("right"));
    expect(state.at[0]).toBe(4);
    expect(refusal(room, state, step("right"))).toBe("wall");
  });

  it("stops at the edge of the room", () => {
    const room = flat();
    const { state } = play(room, begin(room), step("left"));
    expect(refusal(room, state, step("left"))).toBe("wall");
  });

  it("climbs one cell by himself, and not two", () => {
    const stairs = flat({
      walls: [
        { from: [0, 0], to: [14, 0] },
        { from: [4, 1], to: [14, 1] },
        { from: [7, 2], to: [14, 3] },
      ],
    });
    const { state } = play(stairs, begin(stairs), step("right"));
    expect(state.at).toEqual([3, 3, 0, 0]);
    const up = play(stairs, state, step("right"), step("right")).state;
    expect(refusal(stairs, up, step("right"))).toBe("wall");
  });

  it("falls onto whatever is below, all in the same step", () => {
    const room = flat({
      walls: [
        { from: [0, 0], to: [14, 0] },
        { from: [0, 1], to: [4, 4] },
      ],
      stage: { start: { at: [4, 6], dim: 2 } },
    });
    const { state, events } = play(room, begin(room), step("right"), step("right"));
    expect(state.at).toEqual([6, 2, 0, 0]);
    expect(state.moves).toBe(2);
    expect(events).toEqual([{ kind: "fell", cells: 4 }]);
  });

  it("won't step out over nothing", () => {
    const room = flat({ walls: [{ from: [0, 0], to: [4, 0] }] });
    const { state } = play(room, begin(room), step("right"), step("right"), step("right"));
    expect(state.at[0]).toBe(5);
    expect(refusal(room, state, step("right"))).toBe("drop");
  });

  it("has no far or near before 3D, and no hidden way before 4D", () => {
    const room = flat();
    for (const way of ["far", "near", "ana", "kata"] as const)
      expect(refusal(room, begin(room), step(way))).toBe("never");
  });
});

describe("shifting", () => {
  it("lets a line float where a flat body would fall", () => {
    const room = flat({ walls: [{ from: [0, 0], to: [4, 0] }] });
    const { state } = play(room, begin(room), shift(1), ...times(8, step("right")));
    expect(state.at).toEqual([10, 2, 0, 0]);
    expect(refusal(room, state, shift(2))).toBe("drop");
  });

  it("costs one shift and no move", () => {
    const room = flat();
    const { state } = play(room, begin(room), shift(1));
    expect(state).toMatchObject({ dim: 1, shifts: 2, usedShifts: 1, moves: 0, beat: 0 });
  });

  it("is refused for free where the wider body has no room", () => {
    const room = flat({
      walls: [
        { from: [0, 0], to: [14, 0] },
        { from: [6, 3], to: [10, 8] },
      ],
      stage: { start: { at: [8, 2], dim: 1 } },
    });
    expect(refusal(room, begin(room), shift(2))).toBe("tight");
  });

  it("runs out", () => {
    const room = flat({ stage: { shifts: 1 } });
    const { state } = play(room, begin(room), shift(1));
    expect(refusal(room, state, shift(2))).toBe("spent");
  });

  it("only goes to dimensions the room has", () => {
    const room = flat();
    expect(refusal(room, begin(room), shift(3))).toBe("never");
    expect(refusal(room, begin(room), shift(2))).toBe("never");
  });
});

describe("gates", () => {
  const room = buildRoom({
    size: [15],
    dims: [1],
    stages: [
      {
        start: { at: [3], dim: 1 },
        goal: [14],
        shifts: 0,
        powers: { pause: 1 },
        gates: [{ from: [6], to: [6], beat: "..##" }],
      },
    ],
  });

  it("follow their beat round and round", () => {
    expect([0, 1, 2, 3, 4, 7].map((b) => gateShut({ beat: "..##" }, b))).toEqual([
      false,
      false,
      true,
      true,
      false,
      true,
    ]);
  });

  it("stop him while shut, and waiting is a move that lets them open", () => {
    const { state } = play(room, begin(room), step("right"), step("wait"));
    expect(refusal(room, state, step("right"))).toBe("wall");
    const later = play(room, state, step("wait"), step("wait"), step("right")).state;
    expect(later.at[0]).toBe(5);
    expect(later.moves).toBe(5);
  });

  it("never shut on him", () => {
    let { state } = play(room, begin(room), step("right"), step("right"));
    expect(state.beat).toBe(2);
    state = play(room, state, step("right"), step("right"), step("right")).state;
    expect(state.at[0]).toBe(8);
  });

  it("stay as they are while time is held", () => {
    const { state } = play(room, begin(room), POWER, ...times(PAUSE_BEATS, step("wait")));
    expect(state).toMatchObject({ beat: 0, held: 0, moves: PAUSE_BEATS, usedPowers: 1 });
    expect(play(room, state, step("wait")).state.beat).toBe(1);
  });
});

describe("lights", () => {
  const light = { at: 12, length: 2, speed: -1, every: 10, glow: "##.", reach: 12 };
  const room = buildRoom({
    size: [16],
    dims: [1],
    stages: [
      {
        start: { at: [1], dim: 1 },
        goal: [14],
        shifts: 0,
        powers: { pause: 2 },
        keys: [{ path: [[3]] }],
        lights: [light],
      },
    ],
  });

  it("fly, blink, and are gone past their reach", () => {
    expect(glows(light, 0)).toEqual([
      { from: 12, to: 13, lit: true, age: 0 },
      { from: 2, to: 3, lit: true, age: 10 },
    ]);
    expect(glows(light, 5)).toEqual([{ from: 7, to: 8, lit: false, age: 5 }]);
  });

  it("that stand still have only one glow", () => {
    expect(glows({ at: 4, length: 1, speed: 0, every: 3, glow: "#..", reach: 20 }, 1)).toEqual([
      { from: 4, to: 4, lit: false, age: 1 },
    ]);
  });

  it("throw him back to the start with his shifts and powers, but keep his keys and moves", () => {
    const start = { ...begin(room), at: [5, 0, 0, 0] as const, keys: 1, beat: 5 };
    const used = { ...start, powers: { ...start.powers, pause: 0 } };
    const { state, events } = play(room, used, step("right"));
    expect(events).toEqual([{ kind: "hit", at: [6, 0, 0, 0] }]);
    expect(state.at[0]).toBe(1);
    expect(state.powers.pause).toBe(2);
    expect(state.keys).toBe(1);
    expect(state.moves).toBe(1);
    expect(state.beat).toBe(0);
  });

  it("can be walked through while held dark", () => {
    const start: State = { ...begin(room), at: [5, 0, 0, 0], beat: 5 };
    const { state, events } = play(room, start, POWER, ...times(5, step("right")));
    expect(events).toEqual([]);
    expect(state.at[0]).toBe(10);
  });
});

describe("flipping", () => {
  const room = buildRoom({
    size: [15, 11],
    dims: [2],
    walls: [
      { from: [0, 0], to: [14, 0] },
      { from: [0, 10], to: [9, 10] },
    ],
    stages: [{ start: { at: [2, 2], dim: 2 }, goal: [14, 9], shifts: 0, powers: { flip: 2 } }],
  });

  it("drops him onto the ceiling and back", () => {
    const { state } = play(room, begin(room), POWER);
    expect(state.at).toEqual([2, 8, 0, 0]);
    expect(play(room, state, POWER).state.at).toEqual([2, 2, 0, 0]);
  });

  it("is refused for free where there is no ceiling", () => {
    const { state } = play(room, begin(room), ...times(9, step("right")));
    expect(refusal(room, state, POWER)).toBe("drop");
  });

  it("runs out", () => {
    const { state } = play(room, begin(room), POWER, POWER);
    expect(refusal(room, state, POWER)).toBe("spent");
  });
});

describe("turning", () => {
  const room = buildRoom({
    size: [11, 6, 11],
    dims: [2, 3],
    walls: [{ from: [0, 0], to: [10, 0] }],
    stages: [
      { start: { at: [5, 2, 5], dim: 3 }, goal: [10, 5, 10], shifts: 3, powers: { turn: 4 } },
    ],
  });

  it("changes which way right is, and leaves him where he stood", () => {
    const turned = play(room, begin(room), POWER).state;
    expect(turned.at).toEqual([5, 2, 5, 0]);
    expect(play(room, turned, step("right")).state.at).toEqual([5, 2, 4, 0]);
    expect(play(room, turned, step("far")).state.at).toEqual([4, 2, 5, 0]);
  });

  it("keeps the other slice when he goes flat", () => {
    const { state } = play(room, begin(room), POWER, shift(2), step("right"));
    expect(state.at).toEqual([5, 2, 4, 0]);
    expect(refusal(room, state, step("far"))).toBe("never");
  });
});

describe("4D", () => {
  const room = buildRoom({
    size: [15, 6, 5, 7],
    dims: [3, 4],
    walls: [
      { from: [0, 0], to: [14, 0] },
      { from: [6, 1, 0, 0], to: [6, 5, 4, 2] },
      { from: [6, 1, 0, 4], to: [6, 5, 4, 6] },
    ],
    stages: [
      { start: { at: [2, 2, 2, 3], dim: 4 }, goal: [13, 2, 2, 6], shifts: 3, powers: { phase: 1 } },
    ],
  });

  it("fills three layers, so a gap of one is too tight until he phases", () => {
    const { state } = play(room, begin(room), step("right"), step("right"));
    expect(refusal(room, state, step("right"))).toBe("wall");
    const thin = play(room, state, POWER).state;
    expect(play(room, thin, step("right")).state.at[0]).toBe(5);
    expect(refusal(room, thin, POWER)).toBe("spent");
  });

  it("moves along the hidden axis", () => {
    const { state } = play(room, begin(room), step("ana"));
    expect(state.at).toEqual([2, 2, 2, 4]);
    expect(play(room, state, step("kata")).state.at[3]).toBe(3);
  });

  it("loses phase when he leaves 4D", () => {
    const { state } = play(room, begin(room), POWER, shift(3));
    expect(state.thin).toBe(false);
  });

  it("shows a ball by its true cross-section", () => {
    const ball = { at: [7, 4, 3] as const, r: 5, drift: [2, 3], moving: true };
    expect(ballSize(ball, 0, 2)).toBe(5);
    expect(ballSize(ball, 0, 5)).toBe(4);
    expect(ballSize(ball, 1, 6)).toBe(4);
    expect(ballSize(ball, 0, 7)).toBe(0);
  });
});

describe("balls", () => {
  const at = (drift: number[]) =>
    buildRoom({
      size: [15, 9, 7, 9],
      dims: [3, 4],
      walls: [{ from: [0, 0], to: [14, 0] }],
      stages: [
        {
          start: { at: [2, 2, 3, 1], dim: 3 },
          goal: [13, 2, 3, 1],
          shifts: 2,
          balls: [{ at: [8, 3, 3], r: 3, drift }],
        },
      ],
    });

  it("that hang still are solid", () => {
    const room = at([1]);
    const { state } = play(room, begin(room), step("right"), step("right"));
    expect(refusal(room, state, step("right"))).toBe("wall");
  });

  it("are not there in a layer they don't reach", () => {
    const room = at([5]);
    const { state } = play(room, begin(room), ...times(8, step("right")));
    expect(state.at[0]).toBe(10);
  });

  it("that move throw him back when they touch him", () => {
    const room = at([8, 1]);
    const { events, state } = play(room, begin(room), ...times(3, step("right")));
    expect(events).toEqual([{ kind: "hit", at: [5, 2, 3, 1] }]);
    expect(state.at[0]).toBe(2);
  });
});

describe("keys, doors and stages", () => {
  const room = buildRoom({
    size: [12],
    dims: [1],
    stages: [
      {
        start: { at: [4], dim: 1 },
        goal: [10],
        shifts: 0,
        keys: [{ path: [[1]] }],
        doors: [{ from: [7], to: [7], key: 0 }],
      },
      { start: { at: [1], dim: 1 }, goal: [3], shifts: 0 },
    ],
  });

  it("a door is a wall until he has its key", () => {
    const { state } = play(room, begin(room), step("right"));
    expect(refusal(room, state, step("right"))).toBe("wall");
    const { state: got, events } = play(room, state, ...times(3, step("left")));
    expect(events).toEqual([{ kind: "key", key: 0 }]);
    expect(play(room, got, ...times(4, step("right"))).state.at[0]).toBe(6);
  });

  it("the goal of one stage starts the next, and the last one wins", () => {
    const near: State = { ...begin(room), at: [8, 0, 0, 0], keys: 1, moves: 9 };
    const { state, events } = play(room, near, step("right"));
    expect(events).toEqual([{ kind: "stage", stage: 1 }]);
    expect(state).toMatchObject({ stage: 1, moves: 10, keys: 0, won: false });
    expect(state.at[0]).toBe(1);
    const end = play(room, state, step("right"));
    expect(end.events).toEqual([{ kind: "won" }]);
    expect(end.state.won).toBe(true);
    expect(refusal(room, end.state, step("left"))).toBe("never");
  });

  it("a key on a round stays a while in each place", () => {
    const key = {
      path: [
        [1, 0, 0, 0],
        [5, 0, 0, 0],
      ] as const,
      stay: 3,
    };
    expect([0, 2, 3, 5, 6].map((b) => keyAt(key, b)[0])).toEqual([1, 1, 5, 5, 1]);
  });
});

describe("choices", () => {
  it("offer only what could work: waiting needs something that moves", () => {
    const room = flat();
    expect(choices(room, begin(room))).toEqual([step("right"), step("left"), shift(1)]);
  });

  it("offer the hidden way and the power in 4D", () => {
    const room = buildRoom({
      size: [9, 6, 5, 5],
      dims: [4],
      walls: [{ from: [0, 0], to: [8, 0] }],
      stages: [{ start: { at: [2, 2], dim: 4 }, goal: [7, 2], shifts: 1, powers: { phase: 1 } }],
    });
    const kinds = choices(room, begin(room)).map((a) => (a.kind === "step" ? a.way : a.kind));
    expect(kinds).toEqual(["right", "left", "far", "near", "ana", "kata", "power"]);
  });
});

describe("the Folded King", () => {
  const king = LEVELS.find((level) => level.id === "king");
  if (!king) throw new Error("no king");
  const room = buildRoom(king);
  const step = (state: State, what: Act) => {
    const result = act(room, state, what);
    if (!result.ok) throw new Error(result.why);
    return result.state;
  };

  it("fits a phone held upright", () => {
    expect(room.size[0]).toBeLessThanOrEqual(17);
  });

  it("can't turn a line over", () => {
    let state: State = { ...begin(room, 2), at: [7, 7, 0, 0] };
    state = step(state, { kind: "shift", dim: 1 });
    for (let i = 0; i < 6; i++) state = step(state, { kind: "step", way: "right" });
    // Down has turned over on the way, over nothing at all, and he is still level.
    expect(state.fall).toBe(1);
    expect(state.at).toEqual([13, 7, 0, 0]);
  });
});
