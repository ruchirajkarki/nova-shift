"use client";

/** What the main menu and the pause menu share: the rows, the settings and how to play. */

import { type KeyboardEvent, type ReactNode, useState } from "react";
import type { Level } from "./look";
import { DimMark, PowerMark } from "./marks";
import { canBuzz, type Settings } from "./settings";

export const RING =
  "focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#ffb46b]";
/** The one main button on a screen. */
export const MAIN = `min-h-12 rounded-md bg-[#ffb46b] px-6 text-lg font-semibold text-[#2a1406] hover:bg-[#ffc589] ${RING}`;
/** A row in a menu: only words, until you are on it. */
export const ROW = `flex min-h-11 w-full items-center rounded-md px-3 text-left text-lg text-[#e9e6da]/85 transition-colors hover:bg-[#e9e6da]/10 hover:text-[#e9e6da] disabled:pointer-events-none disabled:opacity-40 ${RING}`;

/** Up and down go from button to button, as in any game's menu. */
export function walkRows(e: KeyboardEvent<HTMLElement>) {
  if (e.key !== "ArrowDown" && e.key !== "ArrowUp") return;
  if (e.target instanceof HTMLInputElement) return;
  const all = [...e.currentTarget.querySelectorAll<HTMLElement>("button:not(:disabled)")];
  if (!all.length) return;
  e.preventDefault();
  const at = all.indexOf(document.activeElement as HTMLElement);
  all[(at + (e.key === "ArrowDown" ? 1 : -1) + all.length) % all.length].focus();
}

/** A screen over the menu, with its own way back. */
export function Panel({
  title,
  onBack,
  children,
}: {
  title: string;
  onBack: () => void;
  children: ReactNode;
}) {
  return (
    <div className="ns-rise">
      <div className="flex items-center justify-between gap-3">
        <h2 className="font-heading text-2xl">{title}</h2>
        <button
          type="button"
          onClick={onBack}
          className={`min-h-11 rounded-md px-3 font-medium text-[#ffdcae] hover:bg-[#e9e6da]/10 ${RING}`}
        >
          Back
        </button>
      </div>
      <div className="mt-3">{children}</div>
    </div>
  );
}

const PICTURE: Record<Settings["picture"], string> = {
  auto: "Automatic",
  low: "Low",
  medium: "Medium",
  high: "High",
};

function Volume({
  label,
  value,
  onChange,
  onEnd,
}: {
  label: string;
  value: number;
  onChange: (value: number) => void;
  onEnd?: () => void;
}) {
  return (
    <label className="grid min-h-12 grid-cols-[6.5rem_1fr_2.5rem] items-center gap-3">
      <span>{label}</span>
      <input
        type="range"
        min={0}
        max={100}
        step={5}
        value={Math.round(value * 100)}
        onChange={(e) => onChange(Number(e.target.value) / 100)}
        onPointerUp={onEnd}
        onKeyUp={onEnd}
        className="h-11 w-full accent-[#ffb46b]"
      />
      <span className="text-right text-[#e9e6da]/70 tabular-nums">
        {value ? Math.round(value * 100) : "Off"}
      </span>
    </label>
  );
}

function Switch({
  label,
  on,
  onChange,
}: {
  label: string;
  on: boolean;
  onChange: (on: boolean) => void;
}) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={on}
      onClick={() => onChange(!on)}
      className={`flex min-h-12 w-full items-center justify-between gap-3 rounded-md text-left ${RING}`}
    >
      <span>{label}</span>
      <span
        className={`relative h-7 w-12 rounded-md border transition-colors ${on ? "border-[#ffb46b] bg-[#ff7a2f]/45" : "border-[#e9e6da]/35 bg-transparent"}`}
      >
        <span
          className={`absolute top-1 left-1 size-[1.125rem] rounded-[3px] transition-transform ${on ? "translate-x-5 bg-[#ffdcae]" : "bg-[#e9e6da]/60"}`}
        />
      </span>
    </button>
  );
}

export function SettingsPanel({
  settings,
  soundOn,
  picture,
  onChange,
  onSoundOn,
  onTry,
  onForget,
  onBack,
}: {
  settings: Settings;
  soundOn: boolean;
  /** What automatic has come to. */
  picture: Level;
  onChange: (change: Partial<Settings>) => void;
  onSoundOn: (on: boolean) => void;
  /** Lets the player hear how loud the effects are. */
  onTry: () => void;
  /** Start over. Left out where there is nothing to forget. */
  onForget?: () => void;
  onBack: () => void;
}) {
  const [asking, setAsking] = useState(false);
  const [buzz] = useState(canBuzz);
  return (
    <Panel title="Settings" onBack={onBack}>
      <div className="divide-y divide-[#e9e6da]/12">
        <div className="pb-1">
          <Switch label="Sound" on={soundOn} onChange={onSoundOn} />
          <div className={soundOn ? "" : "pointer-events-none opacity-40"}>
            <Volume
              label="Music"
              value={settings.music}
              onChange={(music) => onChange({ music })}
            />
            <Volume
              label="Effects"
              value={settings.effects}
              onChange={(effects) => onChange({ effects })}
              onEnd={onTry}
            />
          </div>
          {buzz && (
            <Switch
              label="Vibration"
              on={settings.buzz}
              onChange={(on) => onChange({ buzz: on })}
            />
          )}
        </div>
        <fieldset className="py-3">
          <legend className="float-left mb-2 w-full">Picture</legend>
          <div className="clear-both grid grid-cols-4 gap-1.5">
            {(Object.keys(PICTURE) as Settings["picture"][]).map((p) => (
              <button
                key={p}
                type="button"
                aria-pressed={p === settings.picture}
                onClick={() => onChange({ picture: p })}
                className={`min-h-11 rounded-md border px-1 text-sm font-medium ${RING} ${
                  p === settings.picture
                    ? "border-[#e9e6da] bg-[#e9e6da] text-[#141512]"
                    : "border-[#e9e6da]/30 hover:border-[#e9e6da]/70"
                }`}
              >
                {PICTURE[p]}
              </button>
            ))}
          </div>
          <p className="mt-2 text-sm text-[#e9e6da]/65">
            {settings.picture === "auto"
              ? `Automatic follows your device. Right now it is ${PICTURE[picture].toLowerCase()}.`
              : "A lower picture runs smoother and saves battery."}
          </p>
        </fieldset>
        {onForget && (
          <div className="pt-3">
            {asking ? (
              <div>
                <p>Forget every room, star and scene?</p>
                <div className="mt-2 flex flex-wrap gap-2">
                  <button
                    type="button"
                    onClick={onForget}
                    className={`min-h-11 rounded-md border border-[#f0647c] px-4 font-medium text-[#ffb3bf] hover:bg-[#f0647c]/15 ${RING}`}
                  >
                    Yes, start over
                  </button>
                  <button
                    type="button"
                    onClick={() => setAsking(false)}
                    className={`min-h-11 rounded-md px-4 font-medium hover:bg-[#e9e6da]/10 ${RING}`}
                  >
                    Keep them
                  </button>
                </div>
              </div>
            ) : (
              <button
                type="button"
                onClick={() => setAsking(true)}
                className={`min-h-11 text-[#e9e6da]/75 underline underline-offset-4 hover:text-[#e9e6da] ${RING}`}
              >
                Start the game over
              </button>
            )}
          </div>
        )}
      </div>
    </Panel>
  );
}

/** What you do, with keys, with a thumb. */
const HANDS: readonly (readonly [string, string, string])[] = [
  ["Move", "Arrows", "The stick"],
  ["Change dimension", "1, 2, 3, 4", "Swipe up or down"],
  ["Look before you change", "Hold the number", "Swipe slowly"],
  ["Use the power", "Space", "The round button"],
  ["Go through 4D's layers", "Q and E", "The stack on the right"],
  ["Wait a beat", "Down arrow", "Pull the stick down"],
  ["Undo", "Z", "Undo, at the top"],
  ["Start the room again", "R", "Restart, at the top"],
  ["Get a hint", "H", "Hint, at the top"],
];

const DIMS = [
  [1, "pause", "In 1D you are thin enough for any gap. Pause holds time for four steps."],
  [2, "flip", "In 2D you can climb. Flip turns up and down over."],
  [3, "turn", "In 3D you can walk around things. Turn swings the room by a quarter."],
  [4, "phase", "In 4D you can slip past walls. Phase makes you one layer thin."],
] as const;

export function HowPanel({ touch, onBack }: { touch: boolean; onBack: () => void }) {
  return (
    <Panel title="How to play" onBack={onBack}>
      <p className="text-[#e9e6da]/85">
        Reach the green light. When there is no way through, change dimension: the same room has
        another way out.
      </p>
      <ul className="mt-3 divide-y divide-[#e9e6da]/12 border-y border-[#e9e6da]/12">
        {DIMS.map(([dim, power, words]) => (
          <li key={dim} className="flex items-center gap-3 py-2 text-[0.95rem] leading-snug">
            <DimMark dim={dim} className="size-7 shrink-0 text-[#e9e6da]" />
            <span className="flex-1">{words}</span>
            <PowerMark name={power} className="size-7 shrink-0 text-[#ffb46b]" />
          </li>
        ))}
      </ul>
      <dl className="mt-3 grid grid-cols-[1fr_auto] gap-x-4 gap-y-1.5 text-[0.95rem]">
        {HANDS.map(([what, keys, thumb]) => (
          <div key={what} className="contents">
            <dt className="text-[#e9e6da]/70">{what}</dt>
            <dd className="text-right">{touch ? thumb : keys}</dd>
          </div>
        ))}
      </dl>
    </Panel>
  );
}
