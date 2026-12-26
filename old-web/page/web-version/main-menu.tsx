"use client";

/** The way in: the title, over a room where Nova goes through all four dimensions and back. */

import { act, begin, buildRoom, MENU_ROOM, MENU_WALK, type Save } from "@khelghar/nova-shift";
import dynamic from "next/dynamic";
import { type ReactNode, useEffect, useMemo, useRef, useState } from "react";
import type { Quality } from "./look";
import { MAIN, ROW, walkRows } from "./panels";
import { LEVELS } from "./rooms";
import { Show } from "./show";
import { NO_WEBGL } from "./words";

const RoomScene = dynamic(() => import("./room-scene").then((m) => m.RoomScene), { ssr: false });

const STEP = 330;
/** After a change of dimension he stays a while, so you can see what it did. */
const REST = 1900;

/** Nova's walk. It only moves the picture: nothing here is played or saved. */
function useWalk() {
  const show = useMemo(() => {
    const room = buildRoom(MENU_ROOM);
    const made = new Show(MENU_ROOM, room, begin(room));
    made.still = matchMedia("(prefers-reduced-motion: reduce)").matches;
    if (made.still) made.jump({ ...made.state, dim: 3 });
    return made;
  }, []);
  useEffect(() => {
    if (show.still) return;
    let at = 0;
    let timer: ReturnType<typeof setTimeout>;
    const next = () => {
      const what = MENU_WALK[at];
      const done = act(show.room, show.state, what);
      if (done.ok) show.step(done.state, done.events);
      at = (at + 1) % MENU_WALK.length;
      const after = MENU_WALK[at];
      timer = setTimeout(next, what.kind === "shift" || after.kind === "shift" ? REST : STEP);
    };
    timer = setTimeout(next, REST);
    return () => clearTimeout(timer);
  }, [show]);
  return show;
}

export type Page = "menu" | "settings" | "how";

export function MainMenu({
  save,
  quality,
  room,
  soundOn,
  full,
  onSlow,
  onSound,
  onPlay,
  onRooms,
  onFull,
  panel,
  page,
  onPage,
}: {
  save: Save;
  quality: Quality;
  /** The room that Play goes to, or null when every room is done. */
  room: number | null;
  soundOn: boolean;
  full: boolean;
  onSlow?: () => void;
  onSound: () => void;
  onPlay: () => void;
  onRooms: () => void;
  onFull: () => void;
  /** Settings or how to play, when one is open. */
  panel: ReactNode;
  page: Page;
  onPage: (page: Page) => void;
}) {
  const show = useWalk();
  const [ready, setReady] = useState(false);
  const [wide] = useState(() => matchMedia("(min-width: 760px)"));
  const [side, setSide] = useState(wide.matches);
  useEffect(() => {
    const change = () => setSide(wide.matches);
    wide.addEventListener("change", change);
    return () => wide.removeEventListener("change", change);
  }, [wide]);
  const [draws] = useState(() => {
    try {
      return !!document.createElement("canvas").getContext("webgl2");
    } catch {
      return false;
    }
  });
  const margin = useMemo(
    () =>
      side
        ? { top: 0.1, bottom: 0.1, side: 0.02, right: innerWidth < 960 ? 0.47 : 0.36 }
        : { top: 0.24, bottom: 0.46, side: 0.03 },
    [side],
  );
  const main = useRef<HTMLButtonElement>(null);
  useEffect(() => {
    // For the keyboard: Enter plays at once. A finger needs no ring to look at.
    if (page === "menu" && !matchMedia("(pointer: coarse)").matches)
      main.current?.focus({ preventScroll: true });
  }, [page]);

  const done = Object.keys(save.done).length;
  const stars = Object.values(save.done).reduce((n, d) => n + d.stars.filter(Boolean).length, 0);
  return (
    <div className="absolute inset-0">
      {draws && (
        <div
          className={`absolute inset-0 transition-opacity duration-1000 ${ready ? "" : "opacity-0"}`}
        >
          <RoomScene
            show={show}
            world={3}
            index={LEVELS.length - 1}
            stage={0}
            quality={quality}
            margin={margin}
            onReady={() => setReady(true)}
            onSlow={onSlow}
          />
        </div>
      )}
      <div
        className="ns-shade absolute inset-0 overflow-y-auto"
        data-side={side}
        data-open={page !== "menu"}
      >
        <div
          className={`flex min-h-full flex-col pt-[max(1.25rem,env(safe-area-inset-top))] pr-[max(1.25rem,env(safe-area-inset-right))] pb-[max(1.25rem,env(safe-area-inset-bottom))] pl-[max(1.25rem,env(safe-area-inset-left))] ${
            side
              ? "max-w-[27rem] justify-center sm:pl-12"
              : page === "menu"
                ? "justify-between"
                : ""
          }`}
        >
          {page === "menu" ? (
            <>
              <div>
                <h2 className="font-heading text-[clamp(2.25rem,min(13vw,14svh),4.75rem)] leading-[0.95] [text-shadow:0_2px_24px_rgb(0_0_0/0.8)]">
                  Nova Shift
                </h2>
                <p className="mt-3 max-w-[19rem] text-lg leading-snug text-[#e9e6da]/85 [text-shadow:0_1px_8px_rgb(0_0_0/0.9)]">
                  {done
                    ? `${done} of ${LEVELS.length} rooms, ${stars} of ${LEVELS.length * 3} stars`
                    : "A small light finds one more direction."}
                </p>
              </div>
              {!draws && (
                <p className="mt-6 rounded-md border border-[#f0b545]/60 p-3">{NO_WEBGL}</p>
              )}
              <nav
                aria-label="Nova Shift menu"
                className="mt-8 [@media(max-height:480px)]:mt-4"
                onKeyDown={walkRows}
              >
                <button ref={main} type="button" className={`${MAIN} w-full`} onClick={onPlay}>
                  {done === 0
                    ? "Play"
                    : room === null
                      ? "Choose a room"
                      : `Continue: ${LEVELS[room].name}`}
                </button>
                <div
                  className={`mt-2 ${side ? "[@media(max-height:480px)]:grid [@media(max-height:480px)]:grid-cols-2" : "grid grid-cols-2"}`}
                >
                  {room !== null && done > 0 && (
                    <button type="button" className={ROW} onClick={onRooms}>
                      Rooms
                    </button>
                  )}
                  <button type="button" className={ROW} onClick={() => onPage("how")}>
                    How to play
                  </button>
                  <button type="button" className={ROW} onClick={() => onPage("settings")}>
                    Settings
                  </button>
                  <button type="button" className={ROW} onClick={onSound} aria-pressed={soundOn}>
                    Sound {soundOn ? "on" : "off"}
                  </button>
                  <button type="button" className={ROW} onClick={onFull}>
                    {full ? "Leave full screen" : "Full screen"}
                  </button>
                </div>
              </nav>
            </>
          ) : (
            panel
          )}
        </div>
      </div>
    </div>
  );
}
