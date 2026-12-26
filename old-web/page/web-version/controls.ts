/**
 * Hands to steps. Keys, a stick under the left thumb, swipes in the middle for the
 * dimension. A press is always exactly one step; holding repeats it.
 */

import type { Dim, Way } from "@khelghar/nova-shift";
import { useEffect, useRef } from "react";

export interface Orders {
  step: (way: Way) => void;
  shift: (dim: Dim) => void;
  peek: (dim: Dim | null) => void;
  power: () => void;
  undo: () => void;
  restart: () => void;
  hint: () => void;
  /** What up and down on the stick or the arrows mean right now. */
  deep: () => boolean;
  waits: () => boolean;
}

export const REPEAT_FIRST = 240;
export const REPEAT_NEXT = 125;
/** Hold a number this long to look without going. */
const PEEK_AFTER = 240;

/** Repeats a step while something is held. */
export function repeater(go: (way: Way) => void) {
  let timer: ReturnType<typeof setTimeout> | null = null;
  let now: Way | null = null;
  const stop = () => {
    if (timer) clearTimeout(timer);
    timer = null;
    now = null;
  };
  const again = () => {
    if (!now) return;
    go(now);
    timer = setTimeout(again, REPEAT_NEXT);
  };
  return {
    stop,
    hold(way: Way | null) {
      if (way === now) return;
      const moving = now !== null;
      stop();
      if (!way) return;
      now = way;
      go(way);
      timer = setTimeout(again, moving ? REPEAT_NEXT : REPEAT_FIRST);
    },
  };
}

const KEYS: Record<string, string> = {
  ArrowRight: "right",
  ArrowLeft: "left",
  ArrowUp: "up",
  ArrowDown: "down",
  d: "right",
  a: "left",
  w: "up",
  s: "down",
  q: "kata",
  e: "ana",
};

/** Keyboard play, for as long as a room is on screen. */
export function useKeys(orders: Orders, active: boolean) {
  const latest = useRef(orders);
  latest.current = orders;
  useEffect(() => {
    if (!active) return;
    const held: string[] = [];
    const steps = repeater((way) => latest.current.step(way));
    let digit: { dim: Dim; timer: ReturnType<typeof setTimeout>; peeking: boolean } | null = null;

    const wayOf = (name: string): Way | null => {
      const o = latest.current;
      if (name === "up") return o.deep() ? "far" : null;
      if (name === "down") return o.deep() ? "near" : o.waits() ? "wait" : null;
      return name as Way;
    };
    const follow = () => steps.hold(held.length ? wayOf(held[held.length - 1]) : null);

    const down = (e: KeyboardEvent) => {
      if (e.ctrlKey || e.metaKey || e.altKey) return;
      const on = e.target;
      if (on instanceof HTMLInputElement || on instanceof HTMLTextAreaElement) return;
      const key = e.key.length === 1 ? e.key.toLowerCase() : e.key;
      const o = latest.current;
      if (KEYS[key]) {
        e.preventDefault();
        if (e.repeat || held.includes(KEYS[key])) return;
        held.push(KEYS[key]);
        follow();
        return;
      }
      if (/^[1-4]$/.test(key)) {
        e.preventDefault();
        if (e.repeat || digit) return;
        const dim = Number(key) as Dim;
        digit = {
          dim,
          peeking: false,
          timer: setTimeout(() => {
            if (!digit) return;
            digit.peeking = true;
            latest.current.peek(dim);
          }, PEEK_AFTER),
        };
        return;
      }
      if (e.repeat) return;
      // Space and Enter still press a button that has the focus.
      const onButton = on instanceof HTMLButtonElement || on instanceof HTMLAnchorElement;
      if (key === " " && !onButton) {
        e.preventDefault();
        o.power();
      } else if (key === "z" || key === "Backspace") {
        e.preventDefault();
        o.undo();
      } else if (key === "r") o.restart();
      else if (key === "h") o.hint();
      else if (key === "x" || key === ".") {
        if (o.waits()) o.step("wait");
      }
    };
    const up = (e: KeyboardEvent) => {
      const key = e.key.length === 1 ? e.key.toLowerCase() : e.key;
      const i = held.indexOf(KEYS[key]);
      if (i >= 0) {
        held.splice(i, 1);
        follow();
      }
      if (digit && key === String(digit.dim)) {
        clearTimeout(digit.timer);
        const { dim, peeking } = digit;
        digit = null;
        if (peeking) latest.current.peek(null);
        else latest.current.shift(dim);
      }
    };
    const drop = () => {
      held.length = 0;
      steps.stop();
      if (digit) {
        clearTimeout(digit.timer);
        if (digit.peeking) latest.current.peek(null);
        digit = null;
      }
    };
    window.addEventListener("keydown", down);
    window.addEventListener("keyup", up);
    window.addEventListener("blur", drop);
    return () => {
      window.removeEventListener("keydown", down);
      window.removeEventListener("keyup", up);
      window.removeEventListener("blur", drop);
      drop();
    };
  }, [active]);
}
