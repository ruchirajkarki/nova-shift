/**
 * Music and effects on one audio context, so one switch mutes both. Tone.js plays the
 * score, Howler.js the short effects made by scripts/art/nova-shift/sounds.py. Browsers
 * allow sound only from a press, so it starts with the first one, wherever on the page.
 */

import type { Howl } from "howler";
import { CALM, type Mood, Score } from "./score";

const EFFECTS = [
  "step1",
  "step2",
  "step3",
  "step4",
  "wait",
  "land",
  "refuse",
  "up",
  "down",
  "pause",
  "resume",
  "flip",
  "turn",
  "phase",
  "slide",
  "tick",
  "gate",
  "key",
  "door",
  "hit",
  "crack",
  "solve",
  "star",
  "tap",
  "page",
  "lit",
] as const;
export type Effect = (typeof EFFECTS)[number];

type Kit = [typeof import("howler"), typeof import("tone")];
let kit: Promise<Kit> | null = null;
/** The two libraries, fetched once and early, so the first tap can start the sound itself. */
const fetchKit = () => {
  kit ??= Promise.all([import("howler"), import("tone")]);
  kit.catch(() => {
    kit = null;
  });
  return kit;
};

/**
 * An iPhone on silent mutes a page's music unless the page says that sound is what it is
 * for. Only newer ones listen.
 */
function claimSpeaker(on: boolean) {
  const { audioSession } = navigator as Navigator & { audioSession?: { type: string } };
  if (!audioSession) return;
  try {
    audioSession.type = on ? "playback" : "auto";
  } catch {
    // It keeps to the switch on the side.
  }
}

/** The presses that browsers let sound start from. A finger counts when it lifts, not when it lands. */
const PRESSES = ["pointerup", "touchend", "mousedown", "click", "keydown"] as const;

const MUSIC = 1.1;

export class Sound {
  private closed = true;
  private on = true;
  private hidden = false;
  private wanted = false;
  private kit: Kit | null = null;
  private mood: Mood = CALM;
  private music = 1;
  private effects = 1;
  private readonly howls = new Map<Effect, Howl>();
  private score: Score | null = null;
  private context: AudioContext | null = null;
  private master: GainNode | null = null;

  /** Starts listening for the first press anywhere on the page. Undone by `close`. */
  open() {
    this.closed = false;
    for (const press of PRESSES) window.addEventListener(press, this.wake, true);
    fetchKit().then(
      (found) => {
        this.kit = found;
        if (this.wanted) this.wake();
      },
      // The game plays just as well without sound.
      (error) => console.warn("Nova Shift has no sound here", error),
    );
  }

  /** Has to run inside a press: a phone gives sound to nothing else. */
  readonly wake = () => {
    if (this.closed || !this.on) return;
    this.wanted = true;
    if (this.kit && !this.score) this.build(this.kit);
    this.settle();
  };

  private build([{ Howl, Howler }, tone]: Kit) {
    try {
      claimSpeaker(true);
      Howler.autoSuspend = false;
      for (const name of EFFECTS)
        this.howls.set(name, new Howl({ src: [`/audio/nova-shift/${name}.mp3`] }));
      const context = Howler.ctx;
      if (!context) return;
      this.context = context;
      const small = matchMedia("(pointer: coarse)").matches;
      const wrapped = new tone.Context(context);
      // A phone's processor is busy drawing: let the music be planned further ahead.
      if (small) wrapped.lookAhead = 0.2;
      tone.setContext(wrapped);
      this.master = context.createGain();
      this.master.gain.value = MUSIC * this.music;
      const press = context.createDynamicsCompressor();
      press.threshold.value = -14;
      press.ratio.value = 4;
      this.master.connect(press).connect(context.destination);
      this.score = new Score(tone, this.master, small);
      this.score.feel(this.mood, 1.5);
    } catch (error) {
      console.warn("Nova Shift has no sound here", error);
    }
  }

  private settle() {
    const { context } = this;
    if (!context) return;
    const go = this.on && !this.hidden;
    if (go && context.state !== "running") void context.resume().catch(() => {});
    else if (!go) void context.suspend();
  }

  setOn(on: boolean) {
    this.on = on;
    if (this.context) claimSpeaker(on);
    this.settle();
  }

  setHidden(hidden: boolean) {
    this.hidden = hidden;
    this.settle();
  }

  /** How loud each is, 0 to 1. */
  setLevels(music: number, effects: number) {
    this.music = music;
    this.effects = effects;
    const { master, context } = this;
    if (master && context) master.gain.setTargetAtTime(MUSIC * music, context.currentTime, 0.05);
  }

  feel(mood: Mood) {
    this.mood = mood;
    this.score?.feel(mood);
  }

  restart() {
    this.score?.restart();
  }

  play(name: Effect, { volume = 1, rate = 1, delay = 0 } = {}) {
    if (!this.on || this.closed || !this.effects) return;
    const howl = this.howls.get(name);
    if (!howl) return;
    const go = () => {
      if (this.closed || !this.on) return;
      const id = howl.play();
      howl.volume(0.85 * volume * this.effects, id);
      howl.rate(rate, id);
    };
    if (delay) setTimeout(go, delay);
    else go();
  }

  /** Everything off and let go. `open` starts it again. */
  close() {
    this.closed = true;
    this.wanted = false;
    for (const press of PRESSES) window.removeEventListener(press, this.wake, true);
    this.score?.dispose();
    this.score = null;
    for (const howl of this.howls.values()) howl.unload();
    this.howls.clear();
    this.master?.disconnect();
    this.master = null;
    if (this.context) void this.context.suspend();
    this.context = null;
    claimSpeaker(false);
  }
}
