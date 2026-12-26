"use client";

import dynamic from "next/dynamic";

/** Draws with WebGL and reads saved progress, so it only renders in the browser. */
export const NovaShiftLoader = dynamic(
  () => import("./nova-shift-game").then((m) => m.NovaShiftGame),
  {
    ssr: false,
    loading: () => <div className="h-[min(80dvh,50rem)] min-h-[30rem] rounded-md bg-[#0b0c0a]" />,
  },
);
