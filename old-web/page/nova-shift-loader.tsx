"use client";

import dynamic from "next/dynamic";

/** Reads saved progress and the kind of pointer, so it only renders in the browser. */
export const NovaShiftLoader = dynamic(
  () => import("./nova-shift-frame").then((m) => m.NovaShiftFrame),
  {
    ssr: false,
    loading: () => <div className="h-[min(80dvh,50rem)] min-h-[30rem] rounded-md bg-[#0b0c0a]" />,
  },
);
