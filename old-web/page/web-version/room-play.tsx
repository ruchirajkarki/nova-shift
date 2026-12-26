"use client";

/** One room being played: the rules, the history for undo, the picture and the buttons over it. */

import {
  type Act,
  act,
  begin,
  buildRoom,
  type Dim,
  type Done,
  fits,
  gateShut,
  hasTime,
  hint,
  movesForStar,
  POWER_OF,
  type Result,
  resultOf,
  type State,
  starsFor,
  type Way,
} from "@khelghar/nova-shift";
import dynamic from "next/dynamic";
import {
  type PointerEvent as Press,
  type ReactNode,
  useCallback,
  useEffect,
  useMemo,
  useRef,
  useState,
} from "react";
import { countVisit } from "@/lib/count-play";
import { useKeys } from "./controls";
import type { Quality } from "./look";
import { FoldMark, StarMark } from "./marks";
import { DimLadder, PowerButton, Slider, Stick } from "./pad";
import { type Page, PauseMenu } from "./pause-menu";
import { LEVELS } from "./rooms";
import { Show } from "./show";
import type { Sound } from "./sound";
import { HOW, NO_WEBGL, sayHint, sayNo } from "./words";

const RoomScene = dynamic(() => import("./room-scene").then((m) => m.RoomScene), { ssr: false });

/** A minute without getting closer, and the hint button lights up. */
const STUCK_AFTER = 60;
const LOOK_EVERY = 5;
/** Pixels of swipe for each dimension. */
const SWIPE = 64;

const quiet =
  "pointer-events-auto min-h-11 rounded-md px-2.5 text-sm font-medium text-[#e9e6da]/85 [text-shadow:0_1px_4px_rgb(0_0_0/0.8)] transition-colors hover:bg-[#e9e6da]/10 hover:text-[#e9e6da] disabled:opacity-35 disabled:hover:bg-transparent focus-visible:outline-2 focus-visible:outline-[#ffb46b]";

const plural = (n: number, word: string) => `${n} ${word}${n === 1 ? "" : "s"}`;

export function RoomPlay({
  index,
  quality,
  sound,
  best,
  buzz,
  full,
  panel,
  onSlow,
  onSolved,
  onNext,
  onMap,
  onMenu,
  onFull,
}: {
  index: number;
  quality: Quality;
  sound: Sound;
  best: Done | null;
  /** Shake the phone at the big moments. */
  buzz: boolean;
  full: boolean;
  /** Settings and how to play, to open over the room. */
  panel: (page: Exclude<Page, "menu">, back: () => void) => ReactNode;
  onSlow?: () => void;
  onSolved: (index: number, result: Result) => void;
  onNext: (index: number) => void;
  onMap: () => void;
  onMenu: () => void;
  onFull: () => void;
}) {
  const level = LEVELS[index];
  const room = useMemo(() => buildRoom(level), [level]);
  const [state, setState] = useState<State>(() => begin(room));
  const [past, setPast] = useState<State[]>([]);
  const [peek, setPeek] = useState<Dim | null>(null);
  const [note, setNote] = useState<string | null>(null);
  const [asked, setAsked] = useState(0);
  const [lit, setLit] = useState(false);
  const [ready, setReady] = useState(false);
  const [card, setCard] = useState(false);
  const [paused, setPaused] = useState(false);
  const [touch] = useState(() => matchMedia("(pointer: coarse)").matches);
  const [broken] = useState(() => {
    try {
      return !document.createElement("canvas").getContext("webgl2");
    } catch {
      return true;
    }
  });
  const show = useMemo(() => {
    const made = new Show(level, room, begin(room));
    made.still = matchMedia("(prefers-reduced-motion: reduce)").matches;
    return made;
  }, [level, room]);

  const now = useRef({
    state,
    past,
    asked,
    restarts: 0,
    stuck: 0,
    closest: Number.POSITIVE_INFINITY,
  });
  now.current.asked = asked;
  const stage = room.stages[state.stage];
  const waits = hasTime(stage);
  const moved = past.length > 0;

  const mood = useCallback(
    (s: State, dim: Dim) =>
      sound.feel({
        dim,
        held: s.held > 0,
        flipped: s.fall > 0,
        turn: s.turn,
        thin: s.thin,
        boss: level.boss === "big",
        soft: false,
      }),
    [sound, level],
  );
  useEffect(() => mood(state, peek ?? state.dim), [mood, state, peek]);
  useEffect(() => sound.restart(), [sound]);

  const shake = useCallback(
    (pattern: number | number[]) => {
      if (buzz && touch) navigator.vibrate?.(pattern);
    },
    [buzz, touch],
  );

  const put = useCallback((s: State, history: State[]) => {
    now.current.state = s;
    now.current.past = history;
    setState(s);
    setPast(history);
  }, []);

  const doIt = useCallback(
    (what: Act) => {
      const { state: old, past: history } = now.current;
      if (old.won) return;
      const result = act(room, old, what);
      if (!result.ok) {
        const words = sayNo(result.why, what, old);
        if (words) setNote(words);
        if (what.kind !== "shift" || what.dim !== old.dim) {
          show.say("refuse");
          sound.play("refuse", { volume: 0.7 });
        }
        return;
      }
      const { state: next, events } = result;
      countVisit("nova-shift");
      put(next, [...history, old]);
      setNote(null);
      show.step(next, events);

      const falls = events.some((e) => e.kind === "fell" && e.cells > 1);
      if (events.some((e) => e.kind === "hit")) {
        sound.play("hit");
        shake([25, 40, 25]);
        setNote("It caught you. Back to where this stage began, with everything you had.");
      } else if (what.kind === "shift") {
        sound.play(what.dim > old.dim ? "up" : "down");
        shake(14);
      } else if (what.kind === "power") {
        sound.play(POWER_OF[old.dim]);
        show.say("power");
        shake(20);
      } else if (what.way === "wait") sound.play("wait");
      else if (what.way === "ana" || what.way === "kata")
        sound.play("slide", { rate: what.way === "ana" ? 1.12 : 0.9 });
      else
        sound.play(
          ({ right: "step1", left: "step2", far: "step3", near: "step4" } as const)[what.way],
          {
            volume: 0.6,
            rate: 0.98 + Math.random() * 0.04,
          },
        );
      if (falls) sound.play("land", { delay: 130 });
      if (old.held && !next.held) sound.play("resume");
      if (events.some((e) => e.kind === "key")) {
        sound.play("key");
        shake(20);
        sound.play("door", { delay: 380 });
      }
      if (events.some((e) => e.kind === "stage")) {
        sound.play("crack");
        shake([40, 50, 60]);
        setNote(next.stage === 1 ? "It cracked. Twice more." : "Once more.");
      }
      // Gates count out loud: the next tick is higher when one is about to change.
      if (what.kind === "step" && next.beat !== old.beat && !next.won) {
        const gates = room.stages[next.stage].gates;
        if (gates.some((g) => gateShut(g, old.beat) !== gateShut(g, next.beat)))
          sound.play("gate", { volume: 0.55 });
        else if (gates.some((g) => gateShut(g, next.beat) !== gateShut(g, next.beat + 1)))
          sound.play("tick", { volume: 0.7, rate: 1.2 });
      }
      if (next.won) {
        setPeek(null);
        show.peek = null;
        sound.play(level.boss === "big" ? "crack" : "solve");
        if (level.boss === "big") sound.play("solve", { delay: 700 });
        shake([20, 60, 30]);
        onSolved(index, resultOf(next));
      }
    },
    [room, show, sound, shake, put, onSolved, index, level],
  );

  const undo = useCallback(() => {
    const { past: history, state: old } = now.current;
    const last = history[history.length - 1];
    if (!last || old.won) return;
    put(last, history.slice(0, -1));
    setNote(null);
    show.jumpTo(last);
    sound.play("tap");
  }, [put, show, sound]);

  const restart = useCallback(() => {
    const { state: old, past: history } = now.current;
    if (!history.length) return;
    if (!old.won) now.current.restarts++;
    now.current.closest = Number.POSITIVE_INFINITY;
    now.current.stuck = 0;
    if (now.current.restarts >= 2) setLit(true);
    const first = begin(room);
    put(first, []);
    setNote(null);
    setCard(false);
    show.jumpTo(first);
    sound.play("page");
  }, [put, room, show, sound]);

  const help = useCallback(() => {
    const { state: s, asked: n } = now.current;
    if (s.won) return;
    setLit(false);
    now.current.stuck = 0;
    now.current.restarts = 0;
    sound.play("tap");
    setAsked(n + 1);
    // First the idea, and after that the next step from exactly here.
    setNote(n ? sayHint(hint(room, s), s) : level.nudge);
  }, [room, level, sound]);

  const look = useCallback(
    (dim: Dim | null) => {
      const s = now.current.state;
      const can = dim !== null && dim !== s.dim && room.dims.includes(dim) && !s.won ? dim : null;
      show.peek = can;
      setPeek(can);
    },
    [room, show],
  );

  useKeys(
    {
      step: (way) => doIt({ kind: "step", way }),
      shift: (dim) => doIt({ kind: "shift", dim }),
      peek: look,
      power: () => doIt({ kind: "power" }),
      undo,
      restart,
      hint: help,
      deep: () => now.current.state.dim >= 3,
      waits: () => hasTime(room.stages[now.current.state.stage]),
    },
    ready && !state.won && !paused,
  );

  const pause = useCallback(() => {
    sound.play("tap");
    setPeek(null);
    show.peek = null;
    setPaused(true);
  }, [sound, show]);
  useEffect(() => {
    if (paused || card) return;
    const key = (e: KeyboardEvent) => {
      if (e.key !== "Escape" && e.key !== "p") return;
      e.preventDefault();
      pause();
    };
    window.addEventListener("keydown", key);
    return () => window.removeEventListener("keydown", key);
  }, [paused, card, pause]);

  // Is he getting anywhere? Only looked at while the page is being played.
  useEffect(() => {
    if (state.won) return;
    const timer = setInterval(() => {
      if (document.hidden || !now.current.past.length) return;
      const plan = hint(room, now.current.state);
      const left =
        plan.kind === "act"
          ? plan.left + 100 * (room.stages.length - now.current.state.stage)
          : Number.POSITIVE_INFINITY;
      if (left < now.current.closest) {
        now.current.closest = left;
        now.current.stuck = 0;
      } else now.current.stuck += LOOK_EVERY;
      if (now.current.stuck >= STUCK_AFTER) {
        now.current.stuck = 0;
        setLit(true);
      }
    }, LOOK_EVERY * 1000);
    return () => clearInterval(timer);
  }, [room, state.won]);
  useEffect(() => {
    if (lit) sound.play("lit");
  }, [lit, sound]);

  useEffect(() => {
    if (!state.won) return;
    const timer = setTimeout(() => setCard(true), level.boss === "big" ? 1900 : 1100);
    return () => clearTimeout(timer);
  }, [state.won, level]);

  // The open middle of the picture: swipe for the dimension, or lean the view with a mouse.
  const drag = useRef<{
    id: number;
    x: number;
    y: number;
    kind: "none" | "swipe" | "lean";
    lean: [number, number];
    to: Dim | null;
  } | null>(null);
  const onDown = (e: Press<HTMLDivElement>) => {
    if (drag.current || state.won) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    drag.current = {
      id: e.pointerId,
      x: e.clientX,
      y: e.clientY,
      kind: e.pointerType === "mouse" ? "lean" : "none",
      lean: [show.lean.x, show.lean.y],
      to: null,
    };
  };
  const onMove = (e: Press<HTMLDivElement>) => {
    const d = drag.current;
    if (d?.id !== e.pointerId) return;
    const dx = e.clientX - d.x;
    const dy = e.clientY - d.y;
    if (d.kind === "none" && Math.hypot(dx, dy) > 14)
      d.kind = Math.abs(dy) > Math.abs(dx) ? "swipe" : "lean";
    if (d.kind === "lean") {
      show.lean.x = Math.max(-0.7, Math.min(1, d.lean[0] - dx * 0.006));
      show.lean.y = Math.max(-0.35, Math.min(0.6, d.lean[1] + dy * 0.005));
    } else if (d.kind === "swipe") {
      const { dims } = room;
      const from = dims.indexOf(now.current.state.dim);
      const by = Math.round((-dy / SWIPE) * 0.98);
      const to = dims[Math.max(0, Math.min(dims.length - 1, from + by))];
      const goal = to === now.current.state.dim ? null : to;
      if (goal !== d.to) {
        d.to = goal;
        look(goal);
      }
    }
  };
  const onUp = (e: Press<HTMLDivElement>) => {
    const d = drag.current;
    if (d?.id !== e.pointerId) return;
    drag.current = null;
    if (d.kind !== "swipe") return;
    look(null);
    if (d.to) doIt({ kind: "shift", dim: d.to });
    else if (Math.abs(e.clientY - d.y) > 30 && e.type === "pointerup") {
      const { dims } = room;
      const to = dims[dims.indexOf(now.current.state.dim) + (e.clientY < d.y ? 1 : -1)];
      if (to) doIt({ kind: "shift", dim: to });
    }
  };

  const step = useCallback((way: Way) => doIt({ kind: "step", way }), [doIt]);
  const power = POWER_OF[state.dim];
  const four = state.dim === 4;
  const open = useMemo(
    () =>
      four
        ? Array.from({ length: room.size[3] }, (_, w) =>
            fits(room, state, { ...state, at: [state.at[0], state.at[1], state.at[2], w] }),
          )
        : [],
    [four, room, state],
  );
  const how = HOW[level.id]?.[touch ? 1 : 0];
  const margin = useMemo(
    () =>
      touch
        ? { top: 0.2, bottom: 0.27, side: 0.03, right: four ? -0.13 : 0 }
        : { top: 0.12, bottom: 0.2, side: 0.07 },
    [touch, four],
  );
  const total = stage.shifts;

  if (broken)
    return (
      <div className="absolute inset-0 grid place-items-center gap-4 p-8 text-center">
        <div className="max-w-md">
          <p>{NO_WEBGL}</p>
          <button type="button" className={`${quiet} mt-3 underline`} onClick={onMenu}>
            Menu
          </button>
        </div>
      </div>
    );

  return (
    <div className="absolute inset-0">
      <div
        className={`absolute inset-0 transition-opacity duration-700 ${ready ? "" : "opacity-0"}`}
      >
        <RoomScene
          show={show}
          world={level.world}
          index={index}
          stage={state.stage}
          quality={quality}
          margin={margin}
          onReady={() => setReady(true)}
          onSlow={onSlow}
        />
      </div>
      {!ready && (
        <p className="absolute inset-0 grid place-items-center text-sm text-[#e9e6da]/70">
          Lighting the room…
        </p>
      )}
      <div
        className="absolute inset-0 touch-none"
        onPointerDown={onDown}
        onPointerMove={onMove}
        onPointerUp={onUp}
        onPointerCancel={onUp}
      />

      <header className="pointer-events-none absolute inset-x-0 top-0 flex items-start justify-between gap-2 pt-[max(0.5rem,env(safe-area-inset-top))] pr-[max(0.5rem,env(safe-area-inset-right))] pl-[max(0.625rem,env(safe-area-inset-left))] sm:pt-[max(1rem,env(safe-area-inset-top))] sm:pr-[max(1rem,env(safe-area-inset-right))] sm:pl-[max(1rem,env(safe-area-inset-left))]">
        <div className="min-w-0 pl-1.5">
          <h2 className="truncate font-heading text-lg leading-tight [text-shadow:0_1px_6px_rgb(0_0_0/0.9)] sm:text-2xl">
            {level.name}
          </h2>
          <p className="mt-1 flex items-center gap-2.5 text-sm text-[#e9e6da]/80 tabular-nums [text-shadow:0_1px_4px_rgb(0_0_0/0.9)]">
            <span className="whitespace-nowrap">{plural(state.moves, "move")}</span>
            {total > 0 && (
              <span
                role="img"
                className="flex items-center gap-0.5 text-[#ffcf9a]"
                aria-label={`${plural(state.shifts, "shift")} left`}
              >
                {Array.from({ length: total }, (_, i) => (
                  // biome-ignore lint/suspicious/noArrayIndexKey: they are all alike and never move
                  <FoldMark key={`fold-${i + 1}`} used={i >= state.shifts} className="size-5" />
                ))}
              </span>
            )}
            {state.held > 0 && <span>Held for {plural(state.held, "step")}</span>}
          </p>
        </div>
        <div className="flex shrink-0 flex-wrap justify-end">
          <button type="button" className={quiet} onClick={undo} disabled={!moved || state.won}>
            Undo
          </button>
          <button type="button" className={quiet} onClick={restart} disabled={!moved || state.won}>
            Restart
          </button>
          <button
            type="button"
            onClick={help}
            disabled={state.won}
            className={`${quiet} ${lit ? "ns-pulse bg-[#ffb46b]/90 text-[#2a1406] hover:bg-[#ffb46b] hover:text-[#2a1406] [text-shadow:none]" : ""}`}
          >
            Hint
          </button>
          <button type="button" className={quiet} onClick={pause}>
            Menu
          </button>
        </div>
      </header>

      {!state.won && room.dims.length > 1 && (
        <div
          className={`pointer-events-none absolute left-3 ${touch ? "top-16" : "top-[42%] -translate-y-1/2 sm:left-4"}`}
        >
          <DimLadder
            dims={room.dims}
            dim={state.dim}
            peek={peek}
            left={state.shifts}
            row={touch}
            onShift={(dim) => doIt({ kind: "shift", dim })}
          />
        </div>
      )}
      {!state.won && four && (
        <div className="pointer-events-none absolute top-[42%] right-1.5 -translate-y-1/2 sm:right-4 [@media(max-height:480px)]:top-[58%] [@media(max-height:480px)]:right-32">
          <Slider
            layers={room.size[3]}
            at={state.at[3]}
            open={open}
            thin={state.thin}
            onStep={step}
          />
        </div>
      )}

      <div className="pointer-events-none absolute inset-x-0 bottom-0 flex items-end justify-between gap-2 p-3 pr-[max(0.75rem,env(safe-area-inset-right))] pb-[max(0.75rem,env(safe-area-inset-bottom))] pl-[max(0.75rem,env(safe-area-inset-left))] sm:p-5">
        <div className="flex w-28 shrink-0 sm:w-36">
          {touch && !state.won && <Stick onStep={step} deep={state.dim >= 3} waits={waits} />}
        </div>
        <div
          aria-live="polite"
          className={`min-w-0 flex-1 text-center ${touch ? "max-sm:absolute max-sm:inset-x-3 max-sm:bottom-40" : ""}`}
        >
          {!card && !paused && (note || !moved || state.moves < 4) && !state.won && (
            <div className="ns-rise mx-auto max-w-xl [@media(max-height:480px)]:max-w-sm [text-shadow:0_1px_6px_rgb(0_0_0/0.95),0_0_14px_rgb(0_0_0/0.8)]">
              {note ? (
                <p className="mx-auto w-fit rounded-md bg-[#141512]/85 px-3.5 py-2 text-[0.95rem] leading-snug">
                  {note}
                </p>
              ) : (
                <>
                  <p className="font-heading text-lg leading-snug sm:text-xl [@media(max-height:480px)]:text-base">
                    {level.story}
                  </p>
                  {how && <p className="mt-1.5 text-sm text-[#e9e6da]/80">{how}</p>}
                </>
              )}
            </div>
          )}
        </div>
        <div className="flex w-28 shrink-0 flex-col items-end gap-2 sm:w-36">
          {!state.won && waits && !touch && (
            <button
              type="button"
              className={`${quiet} border border-[#e9e6da]/30`}
              onClick={() => step("wait")}
            >
              Wait a beat
            </button>
          )}
          {!state.won && (
            <PowerButton
              dim={state.dim}
              left={state.powers[power]}
              most={stage.powers[power]}
              onPress={() => doIt({ kind: "power" })}
            />
          )}
        </div>
      </div>

      {paused && (
        <PauseMenu
          name={level.name}
          full={full}
          moved={moved && !state.won}
          panel={panel}
          onResume={() => {
            sound.play("tap");
            setPaused(false);
          }}
          onRestart={() => {
            restart();
            setPaused(false);
          }}
          onRooms={onMap}
          onMenu={onMenu}
          onFull={onFull}
        />
      )}
      {card && !paused && (
        <SolvedCard
          index={index}
          result={resultOf(state)}
          best={best}
          sound={sound}
          onAgain={restart}
          onNext={() => onNext(index)}
          onMap={onMap}
        />
      )}
    </div>
  );
}

function SolvedCard({
  index,
  result,
  best,
  sound,
  onAgain,
  onNext,
  onMap,
}: {
  index: number;
  result: Result;
  best: Done | null;
  sound: Sound;
  onAgain: () => void;
  onNext: () => void;
  onMap: () => void;
}) {
  const level = LEVELS[index];
  const stars = starsFor(level, result);
  const used = result.shifts + result.powers;
  const fewest = level.par.shifts + level.par.powers;
  const go = useRef<HTMLButtonElement>(null);
  // biome-ignore lint/correctness/useExhaustiveDependencies: played once, when the card first shows
  useEffect(() => {
    go.current?.focus({ preventScroll: true });
    stars.forEach((on, i) => {
      if (on) sound.play("star", { delay: 150 + i * 170, rate: 1 + i * 0.122 });
    });
  }, []);
  const rows: [boolean, string][] = [
    [stars[0], level.boss === "big" ? "It broke open" : "Map piece found"],
    [
      stars[1],
      stars[1]
        ? `${plural(result.moves, "move")}`
        : `${plural(result.moves, "move")}. The star is for ${movesForStar(level)} or fewer`,
    ],
    [
      stars[2],
      stars[2]
        ? used
          ? `Shifts and powers used: ${used}, the fewest there is`
          : "No shifts or powers needed"
        : `Shifts and powers used: ${used}. It can be done with ${fewest}`,
    ],
  ];
  const last = index === LEVELS.length - 1;
  return (
    <div className="pointer-events-none absolute inset-0 grid place-items-end justify-center p-4 pb-8 sm:place-items-center">
      <div
        role="status"
        className="ns-rise pointer-events-auto w-full max-w-sm rounded-lg border border-[#e9e6da]/20 bg-[#141512]/92 p-5 shadow-[0_18px_50px_rgb(0_0_0/0.6)]"
      >
        <h3 className="font-heading text-2xl">{level.name}</h3>
        <ul className="mt-3 space-y-2">
          {rows.map(([on, words]) => (
            <li key={words} className="flex items-center gap-2.5 text-[0.95rem]">
              <StarMark on={on} className="size-5 shrink-0" />
              <span className={on ? "" : "text-[#e9e6da]/65"}>{words}</span>
            </li>
          ))}
        </ul>
        {best && best.moves < result.moves && (
          <p className="mt-3 text-sm text-[#e9e6da]/65">
            Your best here is {plural(best.moves, "move")}.
          </p>
        )}
        <div className="mt-5 flex flex-wrap items-center gap-2">
          <button
            ref={go}
            type="button"
            onClick={onNext}
            className="min-h-11 rounded-md bg-[#ffb46b] px-5 font-semibold text-[#2a1406] hover:bg-[#ffc589] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#ffb46b]"
          >
            {last ? "Go on" : "Next room"}
          </button>
          <button type="button" className={quiet} onClick={onAgain}>
            Again
          </button>
          <button type="button" className={quiet} onClick={onMap}>
            Map
          </button>
        </div>
      </div>
    </div>
  );
}
