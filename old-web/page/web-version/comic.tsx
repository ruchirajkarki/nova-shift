"use client";

/**
 * The scenes between worlds. Each comic obeys the world it leads into: a strip for the
 * Line, a page for the Flat, panels with depth for the Deep, and in the Open someone in
 * one panel reaches into another. All drawn here.
 */

import type { ReactNode } from "react";
import { useEffect, useId, useRef, useState } from "react";
import { NovaCut } from "./marks";

export type SceneId = "flat" | "deep" | "open" | "end";

interface Panel {
  text: string;
  /** Where it sits on the page, on a grid of six by six. */
  place: string;
  box: string;
  draw: (id: string) => ReactNode;
}

/** The flat ones: cut from paper, one eye each, always in profile. */
function FlatOne({
  x,
  y,
  shape,
  tone,
  look = 1,
  laugh = false,
}: {
  x: number;
  y: number;
  shape: "tall" | "wide" | "wedge";
  tone: string;
  look?: number;
  laugh?: boolean;
}) {
  const path = {
    tall: "M-16 0L-19-74L4-88L19-70L15 0z",
    wide: "M-36 0L-40-34L-14-52L30-47L41-18L36 0z",
    wedge: "M-30 0L6-78L32 0z",
  }[shape];
  const eye = { tall: [5, -58], wide: [21, -30], wedge: [7, -40] }[shape];
  return (
    <g transform={`translate(${x} ${y}) scale(${look} 1)`}>
      <path d={path} transform="translate(5 4)" fill="#000" opacity="0.35" />
      <path d={path} fill={tone} />
      <circle cx={eye[0]} cy={eye[1]} r="6" fill="#11130f" />
      <circle cx={eye[0] + 2} cy={eye[1] - 1.5} r="2" fill="#e9e6da" />
      {laugh ? (
        <path d={`M${eye[0] - 4} ${eye[1] + 14}l15 -4l-3 12z`} fill="#11130f" />
      ) : (
        <path d={`M${eye[0] - 1} ${eye[1] + 15}h10`} stroke="#11130f" strokeWidth="2.5" />
      )}
    </g>
  );
}

const Haze = ({ id, low, high }: { id: string; low: string; high: string }) => (
  <defs>
    <radialGradient id={id} cx="50%" cy="38%" r="75%">
      <stop offset="0" stopColor={high} />
      <stop offset="1" stopColor={low} />
    </radialGradient>
    <radialGradient id={`${id}-ember`}>
      <stop offset="0" stopColor="#ffd9a0" />
      <stop offset="0.25" stopColor="#ff8a3c" stopOpacity="0.75" />
      <stop offset="1" stopColor="#ff7a2f" stopOpacity="0" />
    </radialGradient>
    <linearGradient id={`${id}-seam`} x1="0" x2="1">
      <stop offset="0" stopColor="#fff1d6" stopOpacity="0" />
      <stop offset="0.5" stopColor="#fff1d6" />
      <stop offset="1" stopColor="#fff1d6" stopOpacity="0" />
    </linearGradient>
  </defs>
);

/** A solid block in the comic's own perspective. */
function Block({
  x,
  y,
  w,
  h,
  d,
  tone,
}: {
  x: number;
  y: number;
  w: number;
  h: number;
  d: number;
  tone: [string, string, string];
}) {
  const k = d * 0.5;
  return (
    <g transform={`translate(${x} ${y})`}>
      <path d={`M0 0h${w}v${h}h${-w}z`} fill={tone[1]} />
      <path d={`M0 0l${d} ${-k}h${w}l${-d} ${k}z`} fill={tone[0]} />
      <path d={`M${w} 0l${d} ${-k}v${h}l${-d} ${k}z`} fill={tone[2]} />
    </g>
  );
}

const STONE: [string, string, string] = ["#d9d2c1", "#8d877a", "#57534a"];
const DARK: [string, string, string] = ["#5a6156", "#343a33", "#22261f"];

const SCENES: Record<SceneId, { title: string; panels: Panel[] }> = {
  flat: {
    title: "The line splits",
    panels: [
      {
        text: "The Keeper broke in three places, and behind it there was no more line.",
        place: "1 / 1 / 3 / 7",
        box: "0 0 600 150",
        draw: (id) => (
          <>
            <Haze id={id} low="#090a08" high="#1d1714" />
            <rect width="600" height="150" fill={`url(#${id})`} />
            <path d="M0 75H352" stroke="#ff9a52" strokeWidth="3" />
            <circle cx="150" cy="75" r="70" fill={`url(#${id}-ember)`} />
            <rect x="122" y="71" width="56" height="8" rx="4" fill="#ff8a3c" />
            <circle cx="150" cy="75" r="9" fill="#ffe7bd" />
            {[
              "M360 40l74 -6l-9 40l14 44l-76 -4z",
              "M452 32l58 4l-14 42l10 36l-60 6l12 -46z",
              "M524 38l76 -2v78l-88 -2l14 -38z",
            ].map((d) => (
              <path key={d} d={d} fill="#3b2427" stroke="#f0647c" strokeWidth="2" />
            ))}
            <path
              d="M437 28l-10 46l14 48M512 28l-14 48l12 44"
              fill="none"
              stroke="#fff1d6"
              strokeWidth="5"
            />
          </>
        ),
      },
      {
        text: "There was something else instead. It went sideways, and it went up.",
        place: "3 / 1 / 7 / 3",
        box: "0 0 200 330",
        draw: (id) => (
          <>
            <Haze id={id} low="#090a08" high="#2b2418" />
            <rect width="200" height="330" fill={`url(#${id})`} />
            <rect x="60" y="0" width="80" height="330" fill={`url(#${id}-seam)`} opacity="0.35" />
            <path
              d="M100 0l-7 70l12 60l-9 74l8 60l-5 66"
              fill="none"
              stroke="#fff1d6"
              strokeWidth="5"
            />
            <path d="M0 262H92" stroke="#ff9a52" strokeWidth="3" />
            <circle cx="58" cy="262" r="46" fill={`url(#${id}-ember)`} />
            <circle cx="58" cy="262" r="8" fill="#ffe7bd" />
          </>
        ),
      },
      {
        text: "“You came out of the floor,” said the flat ones. “What is that on your head?” “I think,” said Nova, “it is an up.”",
        place: "3 / 3 / 7 / 7",
        box: "0 0 400 330",
        draw: (id) => (
          <>
            <Haze id={id} low="#12160f" high="#4a5438" />
            <rect width="400" height="330" fill={`url(#${id})`} />
            <path d="M0 330V212l70-30l66 24l84-50l94 34l86-46v186z" fill="#2c3424" />
            <path d="M0 330V262h140v-22h70v-22h190v112z" fill="#cfc8b8" />
            <path d="M0 266h138M142 244h66M212 222h188" stroke="#8d877a" strokeWidth="2" />
            <circle cx="92" cy="206" r="96" fill={`url(#${id}-ember)`} />
            <g transform="translate(92 213) scale(1.08)">
              <NovaCut />
            </g>
            <FlatOne x={262} y={216} shape="wide" tone="#6f7c5b" look={-1} />
            <FlatOne x={322} y={216} shape="tall" tone="#94855f" look={-1} />
            <FlatOne x={368} y={216} shape="wedge" tone="#58674f" look={-1} />
          </>
        ),
      },
    ],
  },
  deep: {
    title: "The edge of the page",
    panels: [
      {
        text: "“Behind the wall?” The flat ones laughed until they folded. “There is no behind.”",
        place: "1 / 1 / 4 / 5",
        box: "0 0 400 250",
        draw: (id) => (
          <>
            <Haze id={id} low="#12160f" high="#4a5438" />
            <rect width="400" height="250" fill={`url(#${id})`} />
            <path d="M0 250V206h400v44z" fill="#cfc8b8" />
            <FlatOne x={70} y={204} shape="wedge" tone="#58674f" laugh />
            <FlatOne x={150} y={204} shape="tall" tone="#94855f" laugh />
            <FlatOne x={232} y={204} shape="wide" tone="#6f7c5b" look={-1} laugh />
            <rect x="330" y="0" width="22" height="206" fill="#23281f" />
          </>
        ),
      },
      {
        text: "So he leaned, a way he had never leaned before.",
        place: "1 / 5 / 4 / 7",
        box: "0 0 200 250",
        draw: (id) => (
          <>
            <Haze id={id} low="#0b100e" high="#1f332c" />
            <rect width="200" height="250" fill={`url(#${id})`} />
            <path d="M22 24L132 52V210L22 238z" fill="#dcd5c4" />
            <path d="M132 52l5 3V207l-5 3z" fill="#8d877a" />
            <path d="M34 200L128 184V206L34 226z" fill="#a9a290" />
            <circle cx="122" cy="132" r="72" fill={`url(#${id}-ember)`} />
            <g transform="translate(122 140) rotate(24) scale(0.82)">
              <NovaCut />
            </g>
          </>
        ),
      },
      {
        text: "The page had an edge. Behind it was so much room that he forgot, for a moment, to glow.",
        place: "4 / 1 / 7 / 7",
        box: "0 0 600 250",
        draw: (id) => (
          <>
            <Haze id={id} low="#0b100e" high="#2a463b" />
            <rect width="600" height="250" fill={`url(#${id})`} />
            <g opacity="0.55">
              <Block x={420} y={60} w={70} h={26} d={40} tone={DARK} />
              <Block x={300} y={34} w={36} h={60} d={22} tone={DARK} />
              <Block x={520} y={128} w={60} h={80} d={30} tone={DARK} />
            </g>
            <Block x={330} y={160} w={90} h={26} d={56} tone={STONE} />
            <Block x={40} y={196} w={210} h={60} d={90} tone={STONE} />
            <circle cx="176" cy="150" r="84" fill={`url(#${id}-ember)`} opacity="0.7" />
            <ellipse cx="182" cy="182" rx="34" ry="8" fill="#000" opacity="0.35" />
            <g transform="translate(180 146) scale(0.72)">
              <NovaCut />
            </g>
            <path d="M22 40L64 52V170L22 180z" fill="#dcd5c4" opacity="0.8" />
          </>
        ),
      },
    ],
  },
  open: {
    title: "Next to himself",
    panels: [
      {
        text: "“Nothing can hide in the Deep,” they told him. Then a dot came out of nowhere, and grew, and was gone.",
        place: "1 / 1 / 4 / 5",
        box: "0 0 400 250",
        draw: (id) => (
          <>
            <Haze id={id} low="#0b100e" high="#24392f" />
            <rect width="400" height="250" fill={`url(#${id})`} />
            {[
              [46, 7],
              [104, 25],
              [200, 48],
              [298, 25],
              [354, 7],
            ].map(([x, r]) => (
              <g key={x}>
                <circle cx={x} cy="112" r={r} fill="#8d877a" />
                <circle
                  cx={x - r * 0.25}
                  cy={112 - r * 0.3}
                  r={r * 0.62}
                  fill="#d9d2c1"
                  opacity="0.8"
                />
              </g>
            ))}
            <Block x={-10} y={214} w={400} h={50} d={30} tone={STONE} />
          </>
        ),
      },
      {
        text: "He reached for it, not left, not up, not away,",
        place: "1 / 5 / 4 / 7",
        box: "0 0 200 250",
        draw: (id) => (
          <>
            <Haze id={id} low="#11100d" high="#3a3226" />
            <rect width="200" height="250" fill={`url(#${id})`} />
            <circle cx="112" cy="140" r="86" fill={`url(#${id}-ember)`} />
            <g transform="translate(116 142) scale(1.05)">
              <NovaCut />
            </g>
            <path
              d="M80 150C52 152 26 146 0 132"
              fill="none"
              stroke="#b8431a"
              strokeWidth="15"
              strokeLinecap="round"
            />
          </>
        ),
      },
      {
        text: "and found that he had been standing next to himself all along.",
        place: "4 / 1 / 7 / 7",
        box: "0 0 600 250",
        draw: (id) => (
          <>
            <Haze id={id} low="#11100d" high="#4a3d2a" />
            <rect width="600" height="250" fill={`url(#${id})`} />
            {[-3, -2, -1, 1, 2, 3].map((i) => (
              <g
                key={i}
                opacity={0.62 - Math.abs(i) * 0.16}
                transform={`translate(${300 + i * 78} ${136 + i * 9})`}
              >
                <path
                  d="M-46-92h92v176h-92z"
                  fill="none"
                  stroke="#e9e6da"
                  strokeDasharray="6 7"
                  strokeWidth="1.5"
                />
                <NovaCut />
              </g>
            ))}
            <circle cx="300" cy="140" r="120" fill={`url(#${id}-ember)`} />
            <g transform="translate(300 136) scale(1.25)">
              <NovaCut />
            </g>
          </>
        ),
      },
    ],
  },
  end: {
    title: "Someone is still building",
    panels: [
      {
        text: "From out here the old worlds were as thin as pages.",
        place: "1 / 1 / 4 / 4",
        box: "0 0 300 250",
        draw: (id) => (
          <>
            <Haze id={id} low="#11100d" high="#3a3226" />
            <rect width="300" height="250" fill={`url(#${id})`} />
            {["#cfc8b8", "#6f7c5b", "#345346", "#8a7a5a"].map((c, i) => (
              <g key={c} transform={`translate(${52 + i * 46} ${60 + i * 12})`}>
                <path d="M0 0l58 18v112l-58-18z" fill={c} />
                <path d="M0 0l58 18v112l-58-18z" fill="none" stroke="#11130f" strokeWidth="2" />
              </g>
            ))}
            <path d="M62 116l40 12" stroke="#ff9a52" strokeWidth="3" />
          </>
        ),
      },
      {
        text: "And far off, very carefully, someone was putting up another wall.",
        place: "1 / 4 / 4 / 7",
        box: "0 0 300 250",
        draw: (id) => (
          <>
            <Haze id={id} low="#0b0c0a" high="#4a3d2a" />
            <rect width="300" height="250" fill={`url(#${id})`} />
            <path
              d="M176 250C168 176 150 150 158 96c5-32 26-52 52-52s50 22 53 54c4 50-15 82-22 152z"
              fill="#0d0e0b"
            />
            <path d="M190 88h16M222 88h16" stroke="#e9e6da" strokeWidth="4" strokeLinecap="round" />
            <path
              d="M170 150C138 146 120 138 98 122"
              fill="none"
              stroke="#0d0e0b"
              strokeWidth="24"
              strokeLinecap="round"
            />
            {[0, 1, 2, 3].map((i) => (
              <Block
                key={i}
                x={34 + (i % 2) * 8}
                y={218 - i * 30}
                w={52}
                h={26}
                d={18}
                tone={STONE}
              />
            ))}
          </>
        ),
      },
      {
        text: "“Hello?” said Nova. The rooms between here and the Builder are still being made. He will wait.",
        place: "4 / 1 / 7 / 7",
        box: "0 0 600 250",
        draw: (id) => (
          <>
            <Haze id={id} low="#0b0c0a" high="#2e271c" />
            <rect width="600" height="250" fill={`url(#${id})`} />
            <path d="M0 214H600" stroke="#cfc8b8" strokeWidth="2" strokeDasharray="2 12" />
            <circle cx="150" cy="160" r="110" fill={`url(#${id}-ember)`} />
            <g transform="translate(150 166) scale(0.98)">
              <NovaCut />
            </g>
            <rect x="470" y="30" width="26" height="184" fill={`url(#${id}-seam)`} opacity="0.8" />
          </>
        ),
      },
    ],
  },
};

export function Comic({
  scene,
  onPage,
  onDone,
}: {
  scene: SceneId;
  onPage: () => void;
  onDone: () => void;
}) {
  const { title, panels } = SCENES[scene];
  const [shown, setShown] = useState(1);
  const id = useId().replace(/[^a-zA-Z0-9]/g, "");
  const all = shown >= panels.length;
  const next = () => {
    if (all) return onDone();
    onPage();
    setShown((n) => n + 1);
  };
  const page = useRef<HTMLDivElement>(null);
  useEffect(() => {
    // On a phone the page is longer than the screen: bring the new panel into view.
    if (shown > 1)
      page.current?.children[shown - 1]?.scrollIntoView({ block: "nearest", behavior: "smooth" });
  }, [shown]);
  useEffect(() => {
    const key = (e: KeyboardEvent) => {
      if (e.target instanceof HTMLButtonElement) return;
      if (e.key === " " || e.key === "Enter" || e.key === "ArrowRight") {
        e.preventDefault();
        next();
      } else if (e.key === "Escape") onDone();
    };
    window.addEventListener("keydown", key);
    return () => window.removeEventListener("keydown", key);
  });
  return (
    <div className="absolute inset-0 z-20 overflow-y-auto bg-[#0b0c0a] text-[#e9e6da]">
      <div className="mx-auto flex min-h-full max-w-3xl sm:h-full flex-col gap-4 p-4 sm:p-6">
        <h2 className="font-heading text-2xl">{title}</h2>
        <div
          ref={page}
          className="grid flex-1 gap-3 sm:min-h-0 sm:auto-rows-[minmax(0,1fr)] sm:grid-cols-6"
        >
          {panels.map((p, i) => (
            <figure
              key={p.text}
              className={`ns-panel flex min-h-0 flex-col ${i < shown ? "ns-panel-in" : "invisible max-sm:hidden"}`}
              style={{ "--place": p.place } as React.CSSProperties}
              aria-hidden={i >= shown}
            >
              <svg
                viewBox={p.box}
                preserveAspectRatio="xMidYMid slice"
                className="min-h-28 w-full flex-1 sm:min-h-0 rounded-[2px]"
                aria-hidden="true"
              >
                {p.draw(`${id}${i}`)}
              </svg>
              <figcaption className="pt-1.5 text-[0.95rem] leading-snug text-[#e9e6da]/90">
                {p.text}
              </figcaption>
            </figure>
          ))}
        </div>
        <div className="flex items-center gap-3 pb-1">
          <button
            type="button"
            onClick={next}
            className="min-h-11 rounded-md bg-[#ffb46b] px-5 font-semibold text-[#2a1406] hover:bg-[#ffc589]"
          >
            {all ? "Go on" : "Next"}
          </button>
          {!all && (
            <button
              type="button"
              onClick={onDone}
              className="min-h-11 rounded-md px-3 text-sm text-[#e9e6da]/75 hover:text-[#e9e6da]"
            >
              Skip
            </button>
          )}
        </div>
      </div>
    </div>
  );
}

export const sceneBefore = (from: number, to: number): SceneId | null =>
  to === 2 && from === 1
    ? "flat"
    : to === 3 && from === 2
      ? "deep"
      : to === 4 && from === 3
        ? "open"
        : null;
