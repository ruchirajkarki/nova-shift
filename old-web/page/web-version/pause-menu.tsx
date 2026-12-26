"use client";

/** Over a room: go on, start again, or leave it. Nothing moves meanwhile, since time goes by steps. */

import { type ReactNode, useEffect, useRef, useState } from "react";
import type { Page } from "./main-menu";
import { MAIN, ROW, walkRows } from "./panels";

export type { Page };

export function PauseMenu({
  name,
  full,
  moved,
  panel,
  onResume,
  onRestart,
  onRooms,
  onMenu,
  onFull,
}: {
  name: string;
  full: boolean;
  /** There is something to start again. */
  moved: boolean;
  panel: (page: Exclude<Page, "menu">, back: () => void) => ReactNode;
  onResume: () => void;
  onRestart: () => void;
  onRooms: () => void;
  onMenu: () => void;
  onFull: () => void;
}) {
  const [page, setPage] = useState<Page>("menu");
  const first = useRef<HTMLButtonElement>(null);
  useEffect(() => {
    if (page === "menu") first.current?.focus({ preventScroll: true });
  }, [page]);
  useEffect(() => {
    const key = (e: KeyboardEvent) => {
      if (e.key !== "Escape") return;
      e.preventDefault();
      if (page === "menu") onResume();
      else setPage("menu");
    };
    window.addEventListener("keydown", key);
    return () => window.removeEventListener("keydown", key);
  }, [page, onResume]);
  return (
    <div
      role="dialog"
      aria-label="Paused"
      className="absolute inset-0 z-20 overflow-y-auto overscroll-contain bg-[#0b0c0a]/88"
    >
      <div className="mx-auto flex min-h-full max-w-sm flex-col justify-center px-5 py-[max(1.25rem,env(safe-area-inset-bottom))]">
        {page === "menu" ? (
          <nav aria-label="Paused" className="ns-rise" onKeyDown={walkRows}>
            <h2 className="font-heading text-3xl">{name}</h2>
            <button
              ref={first}
              type="button"
              className={`${MAIN} mt-5 w-full [@media(max-height:480px)]:mt-3`}
              onClick={onResume}
            >
              Go on
            </button>
            <div className="mt-2 [@media(max-height:480px)]:grid [@media(max-height:480px)]:grid-cols-2">
              <button type="button" className={ROW} onClick={onRestart} disabled={!moved}>
                Start this room again
              </button>
              <button type="button" className={ROW} onClick={() => setPage("how")}>
                How to play
              </button>
              <button type="button" className={ROW} onClick={() => setPage("settings")}>
                Settings
              </button>
              <button type="button" className={ROW} onClick={onRooms}>
                Rooms
              </button>
              <button type="button" className={ROW} onClick={onMenu}>
                Main menu
              </button>
              <button type="button" className={ROW} onClick={onFull}>
                {full ? "Leave full screen" : "Full screen"}
              </button>
            </div>
          </nav>
        ) : (
          panel(page, () => setPage("menu"))
        )}
      </div>
    </div>
  );
}
