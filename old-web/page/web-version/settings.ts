/** What the player has set in the menu. Kept in this browser, apart from the save. */

import type { Level } from "./look";

export interface Settings {
  /** 0 to 1. The site's own sound switch still silences both. */
  music: number;
  effects: number;
  picture: Level | "auto";
  /** What automatic came down to on this device last time. */
  found: Level | null;
  buzz: boolean;
}

const KEY = "khelghar-nova-shift-settings";
const LEVELS = ["low", "medium", "high"];
const START: Settings = { music: 0.8, effects: 0.8, picture: "auto", found: null, buzz: true };

const share = (x: unknown, or: number) =>
  typeof x === "number" && x >= 0 && x <= 1 ? Math.round(x * 100) / 100 : or;
const level = (x: unknown) =>
  typeof x === "string" && LEVELS.includes(x) ? (x as Level) : undefined;

export function readSettings(): Settings {
  try {
    const x = JSON.parse(localStorage.getItem(KEY) ?? "null") as Record<string, unknown> | null;
    if (!x) return START;
    return {
      music: share(x.music, START.music),
      effects: share(x.effects, START.effects),
      picture: level(x.picture) ?? "auto",
      found: level(x.found) ?? null,
      buzz: x.buzz !== false,
    };
  } catch {
    return START;
  }
}

export function writeSettings(settings: Settings) {
  try {
    localStorage.setItem(KEY, JSON.stringify(settings));
  } catch {
    // Storage blocked: they last until the page closes.
  }
}

/** Can this device shake at all? iPhones can't, from a page. */
export const canBuzz = () =>
  typeof navigator.vibrate === "function" && matchMedia("(pointer: coarse)").matches;
