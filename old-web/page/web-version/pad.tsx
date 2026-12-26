"use client";

/** The parts of the screen that thumbs live on: the stick, the power, and the slider through the layers. */

import { type Dim, POWER_OF, type PowerName, type Way } from "@khelghar/nova-shift";
import { type PointerEvent as Press, useEffect, useMemo, useRef, useState } from "react";
import { repeater } from "./controls";
import { DimMark, PowerMark } from "./marks";

export const POWER_WORD: Record<PowerName, string> = {
  pause: "Pause",
  flip: "Flip",
  turn: "Turn",
  phase: "Phase",
};

export function Stick({
  onStep,
  deep,
  waits,
}: {
  onStep: (way: Way) => void;
  deep: boolean;
  waits: boolean;
}) {
  const latest = useRef(onStep);
  latest.current = onStep;
  const steps = useMemo(() => repeater((way) => latest.current(way)), []);
  useEffect(() => () => steps.stop(), [steps]);
  const [lean, setLean] = useState<{ x: number; y: number } | null>(null);

  const follow = (e: Press<HTMLDivElement>) => {
    const box = e.currentTarget.getBoundingClientRect();
    const x = e.clientX - box.left - box.width / 2;
    const y = e.clientY - box.top - box.height / 2;
    const far = Math.hypot(x, y);
    const most = box.width * 0.32;
    const k = far > most ? most / far : 1;
    setLean({ x: x * k, y: y * k });
    if (far < box.width * 0.13) return steps.hold(null);
    if (Math.abs(x) >= Math.abs(y)) steps.hold(x > 0 ? "right" : "left");
    else if (deep) steps.hold(y < 0 ? "far" : "near");
    else steps.hold(y > 0 && waits ? "wait" : null);
  };
  const end = () => {
    steps.hold(null);
    setLean(null);
  };
  return (
    <div
      className="ns-stick pointer-events-auto relative size-32 touch-none rounded-full select-none"
      onPointerDown={(e) => {
        e.currentTarget.setPointerCapture(e.pointerId);
        follow(e);
      }}
      onPointerMove={(e) => lean && follow(e)}
      onPointerUp={end}
      onPointerCancel={end}
      aria-hidden="true"
    >
      <svg viewBox="0 0 128 128" className="absolute inset-0" aria-hidden="true">
        <circle
          cx="64"
          cy="64"
          r="62"
          fill="rgb(20 21 18 / 0.45)"
          stroke="#e9e6da"
          strokeOpacity="0.28"
        />
        {[0, 90, 180, 270].map((a) => {
          const off = !deep && (a === 270 || (a === 90 && !waits));
          return (
            <path
              key={a}
              d="M110 57 l8 7 l-8 7"
              fill="none"
              stroke="#e9e6da"
              strokeWidth="2.5"
              strokeLinecap="round"
              strokeLinejoin="round"
              strokeOpacity={off ? 0.12 : 0.7}
              transform={`rotate(${a} 64 64)`}
            />
          );
        })}
      </svg>
      <span
        className="absolute top-1/2 left-1/2 size-14 rounded-full border border-[#ffb46b]/60 bg-[#2a1c12]/80 shadow-[inset_0_0_14px_rgb(255_122_47/0.45)]"
        style={{
          transform: `translate(calc(-50% + ${lean?.x ?? 0}px), calc(-50% + ${lean?.y ?? 0}px))`,
        }}
      />
    </div>
  );
}

export function PowerButton({
  dim,
  left,
  most,
  onPress,
}: {
  dim: Dim;
  left: number;
  most: number;
  onPress: () => void;
}) {
  const name = POWER_OF[dim];
  if (!most) return null;
  return (
    <button
      type="button"
      // A second finger never sends a click while the first one steers.
      onPointerDown={(e) => {
        e.preventDefault();
        onPress();
      }}
      onClick={(e) => {
        if (e.detail === 0) onPress();
      }}
      disabled={!left}
      aria-label={`${POWER_WORD[name]}, ${left} left`}
      className="ns-power pointer-events-auto relative grid size-24 touch-none place-items-center rounded-full border border-[#ffb46b]/70 bg-[#23170f]/85 text-[#ffdcae] transition-[transform,opacity] select-none active:scale-95 disabled:border-[#e9e6da]/25 disabled:text-[#e9e6da]/45"
    >
      <PowerMark name={name} className="size-9" />
      <span className="absolute bottom-3 text-xs font-medium">{POWER_WORD[name]}</span>
      <svg viewBox="0 0 96 96" className="absolute inset-0" aria-hidden="true">
        {Array.from({ length: most }, (_, i) => {
          const a = ((i - (most - 1) / 2) * 15 - 90) * (Math.PI / 180);
          const x = 48 + Math.cos(a) * 40;
          const y = 48 + Math.sin(a) * 40;
          return (
            <circle
              key={a}
              cx={x}
              cy={y}
              r="3"
              fill={i < left ? "#ffb46b" : "none"}
              stroke="#ffb46b"
              strokeOpacity={i < left ? 1 : 0.4}
            />
          );
        })}
      </svg>
    </button>
  );
}

/** The room as a stack of layers, with his marked. Drag, or press an end. */
export function Slider({
  layers,
  at,
  open,
  thin,
  onStep,
}: {
  layers: number;
  at: number;
  /** Which layers he could stand in right where he is. */
  open: readonly boolean[];
  thin: boolean;
  onStep: (way: Way) => void;
}) {
  const latest = useRef(onStep);
  latest.current = onStep;
  const steps = useMemo(() => repeater((way) => latest.current(way)), []);
  useEffect(() => () => steps.stop(), [steps]);
  const here = useRef(at);
  here.current = at;
  const [held, setHeld] = useState(false);

  const follow = (e: Press<HTMLDivElement>) => {
    const box = e.currentTarget.getBoundingClientRect();
    const goal = Math.round((1 - (e.clientY - box.top) / box.height) * layers - 0.5);
    steps.hold(goal > here.current ? "ana" : goal < here.current ? "kata" : null);
  };
  const end = () => {
    setHeld(false);
    steps.hold(null);
  };
  return (
    <div
      role="slider"
      tabIndex={0}
      aria-label="Layer along the hidden direction"
      aria-orientation="vertical"
      aria-valuemin={1}
      aria-valuemax={layers}
      aria-valuenow={at + 1}
      onKeyDown={(e) => {
        if (e.key !== "PageUp" && e.key !== "PageDown") return;
        e.preventDefault();
        onStep(e.key === "PageUp" ? "ana" : "kata");
      }}
      onPointerDown={(e) => {
        e.currentTarget.setPointerCapture(e.pointerId);
        setHeld(true);
        follow(e);
      }}
      onPointerMove={(e) => held && follow(e)}
      onPointerUp={end}
      onPointerCancel={end}
      className="ns-slider pointer-events-auto flex w-16 touch-none flex-col-reverse gap-1 rounded-md px-2 py-2 select-none focus-visible:outline-2 focus-visible:outline-[#ffb46b]"
    >
      {Array.from({ length: layers }, (_, i) => {
        const mine = Math.abs(i - at) <= (thin ? 0 : 1);
        return (
          <span
            // biome-ignore lint/suspicious/noArrayIndexKey: a layer is its number
            key={`layer-${i + 1}`}
            className="relative block h-5 w-full [@media(max-height:480px)]:h-4"
            style={{ transform: "perspective(120px) rotateX(38deg)" }}
          >
            <span
              className={`absolute inset-0 rounded-[2px] border ${
                i === at
                  ? "border-[#ffb46b] bg-[#ff7a2f]/70"
                  : mine
                    ? "border-[#ffb46b]/70 bg-[#ff7a2f]/25"
                    : open[i]
                      ? "border-[#e9e6da]/45 bg-[#e9e6da]/10"
                      : "border-dashed border-[#e9e6da]/30"
              }`}
            />
            {!open[i] && i !== at && (
              <span className="absolute inset-x-3 top-1/2 h-px bg-[#e9e6da]/45" />
            )}
          </span>
        );
      })}
    </div>
  );
}

/** Where he is, low to high. Each one is also a button, for a mouse. */
export function DimLadder({
  dims,
  dim,
  peek,
  left,
  row = false,
  onShift,
}: {
  dims: readonly Dim[];
  dim: Dim;
  peek: Dim | null;
  left: number;
  /** Side by side, on a phone, so it stays clear of the room. */
  row?: boolean;
  onShift: (dim: Dim) => void;
}) {
  return (
    <div className={`flex gap-1.5 ${row ? "flex-row" : "flex-col-reverse"}`}>
      {([1, 2, 3, 4] as const).map((d) => {
        const has = dims.includes(d);
        const now = d === dim;
        return (
          <button
            key={d}
            type="button"
            disabled={!has || (!now && !left)}
            aria-current={now ? "true" : undefined}
            aria-label={now ? `You are in ${d}D` : `Shift to ${d}D`}
            onPointerDown={(e) => {
              e.preventDefault();
              if (!now) onShift(d);
            }}
            onClick={(e) => {
              if (e.detail === 0 && !now) onShift(d);
            }}
            className={`pointer-events-auto grid size-11 touch-none place-items-center rounded-md border transition-colors select-none focus-visible:outline-2 focus-visible:outline-[#ffb46b] ${
              now
                ? "border-[#ffb46b] bg-[#ff7a2f]/25 text-[#ffdcae]"
                : d === peek
                  ? "border-[#e9e6da] bg-[#e9e6da]/20 text-[#e9e6da]"
                  : has
                    ? "border-[#e9e6da]/40 bg-[#141512]/60 text-[#e9e6da] hover:border-[#e9e6da]/80 disabled:opacity-45"
                    : "border-transparent text-[#e9e6da]/20"
            }`}
          >
            <DimMark dim={d} className="size-6" />
          </button>
        );
      })}
    </div>
  );
}
