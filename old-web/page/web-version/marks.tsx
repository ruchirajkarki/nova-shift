/** Small line drawings used as symbols. Our own, drawn here. */

import type { Dim, PowerName } from "@khelghar/nova-shift";

const line = {
  fill: "none",
  stroke: "currentColor",
  strokeWidth: 1.8,
  strokeLinecap: "round",
  strokeLinejoin: "round",
} as const;

/** A line, a square, a cube, and a cube within a cube. */
export function DimMark({ dim, className }: { dim: Dim; className?: string }) {
  return (
    <svg viewBox="0 0 24 24" className={className} aria-hidden="true" {...line}>
      {dim === 1 && <path d="M3 12h18M3 9.5v5M21 9.5v5" />}
      {dim === 2 && <path d="M5 5h14v14H5z" />}
      {dim === 3 && <path d="M12 3l8 4.5v9L12 21l-8-4.5v-9zM12 12l8-4.5M12 12v9M12 12L4 7.5" />}
      {dim === 4 && (
        <path d="M3 3h18v18H3zM8.5 8.5h7v7h-7zM3 3l5.5 5.5M21 3l-5.5 5.5M3 21l5.5-5.5M21 21l-5.5-5.5" />
      )}
    </svg>
  );
}

export function PowerMark({ name, className }: { name: PowerName; className?: string }) {
  return (
    <svg viewBox="0 0 24 24" className={className} aria-hidden="true" {...line}>
      {name === "pause" && (
        <>
          <path d="M9.2 8v8M14.8 8v8" strokeWidth={2.6} />
          <circle cx="12" cy="12" r="9" strokeDasharray="3 3.3" />
        </>
      )}
      {name === "flip" && (
        <path d="M3 12h18M8 9V3.5M5.5 6L8 3.5 10.5 6M16 15v5.5M13.5 18l2.5 2.5 2.5-2.5" />
      )}
      {name === "turn" && (
        <path d="M12 8.5l5 2.8v5.6l-5 2.8-5-2.8v-5.6zM12 14.1l5-2.8M12 14.1v5.6M12 14.1l-5-2.8M4 7.5C6 4 11 2.5 15.5 4l3 1.5M18.9 2.2l-.4 3.3-3.3.2" />
      )}
      {name === "phase" && (
        <>
          <path d="M12 3v18" strokeDasharray="2 2.6" />
          <path d="M9 7.5a4.5 4.5 0 100 9M15 7.5a4.5 4.5 0 110 9" />
        </>
      )}
    </svg>
  );
}

/** One shift: a small folded sheet, open once it has been used. */
export function FoldMark({ used, className }: { used: boolean; className?: string }) {
  return (
    <svg viewBox="0 0 20 20" className={className} aria-hidden="true" {...line} strokeWidth={1.6}>
      {used ? (
        <path d="M3 5h14v10H3zM10 5v10" opacity="0.35" />
      ) : (
        <path
          d="M4 6l6-2.5v11L4 17zM10 3.5L16 6v11l-6-2.5"
          fill="currentColor"
          fillOpacity="0.25"
        />
      )}
    </svg>
  );
}

export function StarMark({ on, className }: { on: boolean; className?: string }) {
  // Four points of light, not a sticker star.
  return (
    <svg viewBox="0 0 20 20" className={className} aria-hidden="true">
      <path
        d="M10 1.5c.9 5.2 3.3 7.6 8.5 8.5-5.2.9-7.6 3.3-8.5 8.5-.9-5.2-3.3-7.6-8.5-8.5 5.2-.9 7.6-3.3 8.5-8.5z"
        fill={on ? "#ffcf8a" : "none"}
        stroke={on ? "#ffcf8a" : "#e9e6da"}
        strokeOpacity={on ? 1 : 0.4}
        strokeWidth="1.3"
      />
    </svg>
  );
}

/** Nova's outline, from the same marks as the 3D one: two horns of flame, a glow and two eyes. */
export const NOVA_PATH =
  "M0-46C-6-50-10-62-17-78c-2 14-2 22-6 30C-35-40-40-28-39-16-38-2-30 6-24 10c-9 6-16 12-19 18 7 2 13 0 18-3C-24 36-14 44 0 44s24-8 25-19c5 3 11 5 18 3-3-6-10-12-19-18C30 6 38-2 39-16 40-28 35-40 23-48c-3-7-3-14-1-24C15-62 7-52 0-46z";

export function NovaCut({ blink = false, eye = "#fff1d6" }: { blink?: boolean; eye?: string }) {
  return (
    <g>
      <path d={NOVA_PATH} fill="#b8431a" />
      <ellipse cx="0" cy="20" rx="19" ry="17" fill="#ffb46b" opacity="0.9" />
      <ellipse cx="0" cy="21" rx="10" ry="9" fill="#ffe7bd" />
      {[-13, 13].map((x) => (
        <ellipse key={x} cx={x} cy="-17" rx="5.5" ry={blink ? 1 : 8.5} fill={eye} />
      ))}
    </g>
  );
}
