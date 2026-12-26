"use client";

import { isSave, type Save } from "@khelghar/nova-shift";
import { useCallback, useEffect, useRef, useState } from "react";
import { useGameStage, useImmersiveStage } from "@/components/game-stage";
import { useTheme } from "@/components/theme/theme-provider";
import { createSaver, loadSave } from "@/lib/game-save";

const GAME = "nova-shift";
/** The browser build of apps/nova-shift. docs/nova-shift.md says how to renew it. */
const BUILD = "/godot/nova-shift/index.html";

/** What the game and this page say to each other. src/page.gd is the other side. */
type FromGame =
  | { say: "ready" }
  | { say: "save"; data: unknown }
  | { say: "sound"; data: boolean }
  | { say: "fill" };
type ToGame =
  | { say: "load"; data: Save | null }
  | { say: "sound"; data: boolean }
  | { say: "full"; data: boolean }
  | { say: "hidden"; data: boolean };

/** Nova Shift, made in Godot, in a frame. This page keeps its save, sound switch and full screen. */
export function NovaShiftFrame() {
  const { full, enter, exit } = useGameStage();
  const { soundOn, setSoundOn } = useTheme();
  const frame = useRef<HTMLIFrameElement>(null);
  const [ready, setReady] = useState(false);
  const [touch] = useState(() => matchMedia("(pointer: coarse)").matches);
  // On a phone the game takes every pixel. Its own menus have the way out.
  useImmersiveStage(touch);

  const tell = useCallback((message: ToGame) => {
    frame.current?.contentWindow?.postMessage(JSON.stringify(message), location.origin);
  }, []);

  useEffect(() => {
    if (!ready) return;
    let saver: ReturnType<typeof createSaver<Save>> | null = null;
    let gone = false;
    void loadSave(GAME, isSave).then(({ save, signedIn }) => {
      if (gone) return;
      saver = createSaver<Save>(GAME, { signedIn });
      tell({ say: "load", data: save?.data ?? null });
    });
    const hear = (e: MessageEvent) => {
      const message = read(e, frame.current);
      if (message?.say === "save" && isSave(message.data)) saver?.save(message.data);
    };
    const hide = () => tell({ say: "hidden", data: document.hidden });
    addEventListener("message", hear);
    document.addEventListener("visibilitychange", hide);
    return () => {
      gone = true;
      removeEventListener("message", hear);
      document.removeEventListener("visibilitychange", hide);
      saver?.dispose();
    };
  }, [ready, tell]);

  useEffect(() => {
    const hear = (e: MessageEvent) => {
      const message = read(e, frame.current);
      if (message?.say === "ready") setReady(true);
      else if (message?.say === "sound") setSoundOn(message.data);
      else if (message?.say === "fill") (full ? exit : enter)();
    };
    addEventListener("message", hear);
    return () => removeEventListener("message", hear);
  }, [full, enter, exit, setSoundOn]);

  useEffect(() => {
    if (ready) tell({ say: "sound", data: soundOn });
  }, [ready, soundOn, tell]);
  useEffect(() => {
    if (ready) tell({ say: "full", data: full });
  }, [ready, full, tell]);

  return (
    <div className={full ? "flex min-h-0 flex-1 flex-col" : "space-y-4"}>
      <iframe
        ref={frame}
        src={BUILD}
        title="Nova Shift"
        aria-describedby="nova-shift-keys"
        allow="autoplay; fullscreen; gamepad"
        onLoad={(e) => e.currentTarget.contentWindow?.focus()}
        className={`block w-full bg-[#0b0c0a] ${
          full ? "min-h-0 flex-1" : "h-[min(80dvh,50rem)] min-h-[min(34rem,94dvh)] rounded-md"
        }`}
      />
      {!full && (
        <p id="nova-shift-keys" className="hidden text-sm text-muted sm:block">
          Keys: arrows move, 1 to 4 change dimension (hold to look first), Space uses the power, Q
          and E go through the layers in 4D, the down arrow waits, Z undoes, R starts the room
          again, H gives a hint, P opens the menu.
        </p>
      )}
    </div>
  );
}

/** A message, if it really comes from the game in this frame. */
function read(e: MessageEvent, frame: HTMLIFrameElement | null): FromGame | null {
  if (e.origin !== location.origin || !frame || e.source !== frame.contentWindow) return null;
  try {
    return JSON.parse(e.data) as FromGame;
  } catch {
    return null;
  }
}
