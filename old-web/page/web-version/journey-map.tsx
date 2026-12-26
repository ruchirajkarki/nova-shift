"use client";

/**
 * The way so far: one long path that starts at the bottom and climbs. In each world the
 * path obeys that world. Built from the list of rooms, so it grows when rooms are added.
 */

import type { Save, World } from "@khelghar/nova-shift";
import { type ReactNode, useEffect, useRef } from "react";
import { NovaCut, StarMark } from "./marks";
import { RING } from "./panels";
import { isOpen, LEVELS, reached } from "./rooms";
import { shardPoints } from "./shard";
import { WORLDS } from "./words";

const WIDE = 340;
const GAP = 112;
const HEAD = 190;

interface Spot {
  index: number;
  x: number;
  y: number;
}
interface Stretch {
  world: World;
  /** Lowest and highest point, counted up from the bottom. */
  from: number;
  to: number;
  spots: Spot[];
}

/** How far to the side the path swings, in each world's own way. */
const SWAY: Record<World, (n: number) => number> = {
  1: () => 0,
  2: (n) => (n % 2 ? 72 : -72),
  3: (n) => Math.sin(n * 1.9 + 0.6) * 96,
  4: (n) => Math.sin(n * 2.6) * 80,
};

const STRETCHES: Stretch[] = (() => {
  const out: Stretch[] = [];
  let y = 90;
  for (const world of [1, 2, 3, 4] as const) {
    const from = y;
    y += HEAD - 60;
    const spots: Spot[] = [];
    LEVELS.forEach((level, index) => {
      if (level.world !== world) return;
      spots.push({ index, x: WIDE / 2 + SWAY[world](spots.length), y });
      y += GAP;
    });
    out.push({ world, from, to: y, spots });
    y += 40;
  }
  return out;
})();
const TALL = STRETCHES[STRETCHES.length - 1].to + 150;
const up = (y: number) => TALL - y;

function pathOf({ world, spots, from, to }: Stretch) {
  const points = [{ x: WIDE / 2, y: from - 20 }, ...spots, { x: WIDE / 2, y: to }];
  return points
    .map((p, i) => {
      if (!i) return `M${p.x} ${up(p.y)}`;
      const q = points[i - 1];
      if (world === 1) return `L${p.x} ${up(p.y)}`;
      if (world === 2)
        return `L${q.x} ${up((q.y + p.y) / 2)}L${p.x} ${up((q.y + p.y) / 2)}L${p.x} ${up(p.y)}`;
      const mid = up((q.y + p.y) / 2);
      return `C${q.x} ${mid} ${p.x} ${mid} ${p.x} ${up(p.y)}`;
    })
    .join("");
}

/** What stands beside the path in each world. */
function Scenery({ world, from, to }: Stretch): ReactNode {
  const tall = to - from;
  if (world === 1) return null;
  if (world === 2)
    return (
      <g>
        {[0.12, 0.34, 0.55, 0.8].map((k, i) => {
          const y = up(from + tall * k);
          const side = i % 2 ? 1 : -1;
          const x = WIDE / 2 + side * 210;
          return (
            <g key={k} transform={`translate(${x} ${y}) scale(${side} 1)`} opacity="0.8">
              <path d="M-90 40h220v-14h-46v-40l-34-28l-34 28v40z" fill="#333d2b" />
              <path d="M4 26v-22h16v22z" fill="#c9a35a" opacity="0.55" />
              <path d="M-66 26l10-46l16 8l6 38z" fill="#4b583f" />
            </g>
          );
        })}
      </g>
    );
  if (world === 3)
    return (
      <g>
        {[0.1, 0.3, 0.5, 0.72, 0.9].map((k, i) => {
          const y = up(from + tall * k);
          const x = WIDE / 2 + (i % 2 ? 128 : -196) + (i % 3) * 14;
          const s = 0.8 + (i % 3) * 0.35;
          return (
            <g key={k} transform={`translate(${x} ${y}) scale(${s})`}>
              <path d="M0 0l44-22l44 22l-44 22z" fill="#5f7268" />
              <path d="M0 0l44 22v56l-44-22z" fill="#2d3b35" />
              <path d="M88 0l-44 22v56l44-22z" fill="#1d2723" />
            </g>
          );
        })}
      </g>
    );
  return (
    <g>
      {[0.14, 0.38, 0.6, 0.86].map((k, i) => {
        const y = up(from + tall * k);
        const x = WIDE / 2 + (i % 2 ? 176 : -170);
        return (
          <g key={k} fill="none" stroke="#e9e6da">
            {[34, 24, 12].map((r, j) => (
              <circle
                key={r}
                cx={x + j * 7}
                cy={y - j * 5}
                r={r + i * 4}
                strokeDasharray={j ? "4 6" : undefined}
                strokeOpacity={0.42 - j * 0.1}
              />
            ))}
          </g>
        );
      })}
    </g>
  );
}

const TINT: Record<World, [string, string]> = {
  1: ["#0b0b0a", "#11110d"],
  2: ["#12160f", "#222a1b"],
  3: ["#0d1411", "#1b2d26"],
  4: ["#14120e", "#332b1f"],
};

const GUARD: Partial<Record<World, string>> = {
  2: "The Folded King belongs here. He is still being made.",
  3: "The Watcher belongs here. It is still being made.",
  4: "More of the Open, and the Builder at its end, are still being made.",
};

export function JourneyMap({
  save,
  onOpen,
  onScene,
  onMenu,
  scenes,
}: {
  save: Save;
  onOpen: (index: number) => void;
  onScene: (scene: "flat" | "deep" | "open" | "end") => void;
  onMenu: () => void;
  scenes: readonly string[];
}) {
  const box = useRef<HTMLDivElement>(null);
  const at = Math.min(reached(save), LEVELS.length - 1);
  const mine = STRETCHES.flatMap((s) => s.spots).find((s) => s.index === at);
  useEffect(() => {
    const el = box.current;
    if (!el || !mine) return;
    el.scrollTop = up(mine.y) - el.clientHeight * 0.55;
  }, [mine]);
  const done = Object.keys(save.done).length;
  const stars = Object.values(save.done).reduce((n, d) => n + d.stars.filter(Boolean).length, 0);
  const replay = { 2: "flat", 3: "deep", 4: "open" } as const;

  return (
    <div className="absolute inset-0 z-10 flex flex-col bg-[#0b0c0a] text-[#e9e6da]">
      <p className="z-10 flex shrink-0 items-center justify-between gap-3 border-b border-[#e9e6da]/15 pt-[env(safe-area-inset-top)] pr-[max(1rem,env(safe-area-inset-right))] pl-[max(0.5rem,env(safe-area-inset-left))] text-sm">
        <button
          type="button"
          onClick={onMenu}
          className={`min-h-11 rounded-md px-2.5 text-base font-medium text-[#ffdcae] hover:bg-[#e9e6da]/10 ${RING}`}
        >
          Menu
        </button>
        <span>
          {done} of {LEVELS.length} map pieces
        </span>
        <span className="text-[#e9e6da]/70">
          {stars} of {LEVELS.length * 3} stars
        </span>
      </p>
      <div
        ref={box}
        className="relative min-h-0 flex-1 overflow-x-hidden overflow-y-auto overscroll-contain"
      >
        <div className="relative mx-auto" style={{ width: WIDE, height: TALL }}>
          <svg
            width={WIDE}
            height={TALL}
            viewBox={`0 0 ${WIDE} ${TALL}`}
            className="absolute inset-0 overflow-visible"
            aria-hidden="true"
          >
            <defs>
              <radialGradient id="ns-map-ember">
                <stop offset="0" stopColor="#ffb46b" stopOpacity="0.8" />
                <stop offset="1" stopColor="#ff7a2f" stopOpacity="0" />
              </radialGradient>
              {STRETCHES.map(({ world }) => (
                <linearGradient key={world} id={`ns-map-${world}`} x1="0" x2="0" y1="1" y2="0">
                  <stop offset="0" stopColor={TINT[world][0]} />
                  <stop offset="1" stopColor={TINT[world][1]} />
                </linearGradient>
              ))}
            </defs>
            {STRETCHES.map((s, i) => {
              const low = i ? s.from : -40;
              const high = i < 3 ? STRETCHES[i + 1].from : TALL;
              const last = s.spots[s.spots.length - 1].index;
              const lit = !!save.done[LEVELS[last].id];
              const some = s.spots.some((p) => isOpen(save, p.index));
              return (
                <g key={s.world}>
                  <rect
                    x={-1200}
                    y={up(high)}
                    width={2740}
                    height={high - low}
                    fill={`url(#ns-map-${s.world})`}
                  />
                  <g opacity={some ? 1 : 0.35}>
                    <Scenery {...s} />
                    <path
                      d={pathOf(s)}
                      fill="none"
                      stroke={lit ? "#ffb46b" : some ? "#c9b08c" : "#e9e6da"}
                      strokeOpacity={lit ? 0.9 : some ? 0.55 : 0.25}
                      strokeWidth={s.world === 1 ? 2 : 3}
                      strokeDasharray={s.world === 4 ? "34 16" : undefined}
                    />
                  </g>
                  {i < 3 && (
                    <g transform={`translate(0 ${up(high)})`}>
                      <path d="M-1200 0H1540" stroke="#0b0c0a" strokeWidth="16" />
                      <path
                        d="M-1200 0H1540"
                        stroke="#e9e6da"
                        strokeOpacity="0.22"
                        strokeWidth="1.5"
                      />
                      {lit && (
                        <>
                          <circle cx={WIDE / 2} cy="0" r="60" fill="url(#ns-map-ember)" />
                          <path
                            d={`M${WIDE / 2 - 5}-16l8 12l-7 8l8 14`}
                            stroke="#fff1d6"
                            strokeWidth="4"
                            fill="none"
                          />
                        </>
                      )}
                    </g>
                  )}
                </g>
              );
            })}
            {mine && (
              <g
                transform={`translate(${mine.x + (mine.x > WIDE / 2 ? -62 : 62)} ${up(mine.y) + 4})`}
              >
                <circle r="46" fill="url(#ns-map-ember)" />
                <g transform="scale(0.36)">
                  <NovaCut />
                </g>
              </g>
            )}
          </svg>
          {STRETCHES.map((s) => {
            const open = s.spots.some((p) => isOpen(save, p.index));
            const scene = s.world > 1 ? replay[s.world as 2 | 3 | 4] : null;
            return (
              <div key={s.world}>
                <div
                  className={`absolute left-1/2 w-72 -translate-x-1/2 bg-[radial-gradient(closest-side,rgb(11_12_10/0.85)_45%,transparent)] py-2 text-center ${open ? "" : "opacity-45"}`}
                  style={{ top: up(s.from + (HEAD - 60) / 2) - 14 }}
                >
                  <h3 className="inline-block bg-transparent font-heading text-2xl [text-shadow:0_0_12px_#0b0c0a,0_0_6px_#0b0c0a]">
                    {WORLDS[s.world].name}
                  </h3>
                  <p className="text-sm text-[#e9e6da]/75 [text-shadow:0_0_8px_#0b0c0a]">
                    {WORLDS[s.world].line}
                    {scene && scenes.includes(scene) && (
                      <>
                        {". "}
                        <button
                          type="button"
                          className="underline underline-offset-2 hover:text-[#ffdcae]"
                          onClick={() => onScene(scene)}
                        >
                          See how he got here
                        </button>
                      </>
                    )}
                  </p>
                </div>
                {GUARD[s.world] && (
                  <p
                    className="absolute left-1/2 w-60 -translate-x-1/2 text-center text-xs text-[#e9e6da]/60 [text-shadow:0_0_6px_#0b0c0a]"
                    style={{ top: up(s.to) - (s.world === 4 ? 40 : 6) }}
                  >
                    {GUARD[s.world]}
                    {s.world === 4 && scenes.includes("end") && (
                      <button
                        type="button"
                        className="mt-1 block w-full underline underline-offset-2 hover:text-[#ffdcae]"
                        onClick={() => onScene("end")}
                      >
                        See the last scene again
                      </button>
                    )}
                  </p>
                )}
                {s.spots.map((spot) => (
                  <Place
                    key={spot.index}
                    spot={spot}
                    save={save}
                    next={spot.index === at && !save.done[LEVELS[spot.index].id]}
                    onOpen={onOpen}
                  />
                ))}
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
}

function Place({
  spot,
  save,
  next,
  onOpen,
}: {
  spot: Spot;
  save: Save;
  next: boolean;
  onOpen: (index: number) => void;
}) {
  const level = LEVELS[spot.index];
  const best = save.done[level.id];
  const open = isOpen(save, spot.index);
  const size = level.boss === "big" ? 76 : level.boss ? 66 : 54;
  const points = shardPoints(spot.index)
    .map(([x, y]) => `${(x * 46).toFixed(1)},${(-y * 46).toFixed(1)}`)
    .join(" ");
  const count = best ? best.stars.filter(Boolean).length : 0;
  return (
    <button
      type="button"
      disabled={!open}
      onClick={() => onOpen(spot.index)}
      aria-label={`Room ${spot.index + 1}, ${level.name}${
        best ? `, ${count} of 3 stars` : open ? ", not solved yet" : ", not open yet"
      }`}
      className="group absolute grid -translate-x-1/2 -translate-y-1/2 place-items-center rounded-full focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-[#ffb46b]"
      style={{ left: spot.x, top: up(spot.y), width: size, height: size }}
    >
      <svg
        viewBox="-32 -32 64 64"
        className="size-full transition-transform group-enabled:group-hover:scale-105"
        aria-hidden="true"
      >
        <circle
          r="29"
          fill="#141512"
          stroke={best ? "#a9ecc9" : next ? "#ffb46b" : "#e9e6da"}
          strokeOpacity={best || next ? 1 : open ? 0.6 : 0.25}
          strokeWidth={level.boss ? 3 : 2}
        />
        {level.boss && (
          <circle
            r="24.5"
            fill="none"
            stroke="#f0647c"
            strokeOpacity={open ? 0.7 : 0.25}
            strokeWidth="1.5"
            strokeDasharray="5 4"
          />
        )}
        <polygon
          points={points}
          fill={best ? "#a9ecc9" : "none"}
          stroke={best ? "#a9ecc9" : "#e9e6da"}
          strokeOpacity={best ? 1 : open ? 0.7 : 0.25}
          strokeDasharray={best ? undefined : "3 3"}
          strokeLinejoin="round"
          className={next ? "ns-pulse" : undefined}
        />
      </svg>
      <span
        className={`pointer-events-none absolute top-full mt-1 w-40 text-center text-sm leading-tight [text-shadow:0_0_6px_#0b0c0a,0_0_3px_#0b0c0a] ${open ? "" : "text-[#e9e6da]/40"}`}
      >
        {open ? level.name : ""}
        {best && (
          <span className="mt-0.5 flex justify-center gap-0.5">
            {best.stars.map((on, i) => (
              // biome-ignore lint/suspicious/noArrayIndexKey: always the same three
              <StarMark key={`star-${i + 1}`} on={on} className="size-3.5" />
            ))}
          </span>
        )}
      </span>
    </button>
  );
}
