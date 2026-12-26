/**
 * The music: one tune for the whole game, played live from the notes below.
 *
 * On the Line you hear only its first note, in the tune's own rhythm. In the Flat the melody that note belongs to,
 * in the Deep its chords and bass, and in the Open the tune and a copy of itself, a little
 * apart. Everything always runs; a shift only changes how much of it you hear. The powers
 * bend it: Pause holds the note, Flip turns the melody upside down, Turn swings it round
 * you, Phase slides the two copies together.
 *
 * Written for Khelghar. No recordings.
 */

import type { Dim } from "@khelghar/nova-shift";
import type * as ToneModule from "tone";

type Tone = typeof ToneModule;

const SCALE = [0, 2, 4, 5, 7, 9, 11];
/** Step 0 is D4, seven steps to an octave. */
const note = (degree: number) => {
  const octave = Math.floor(degree / 7);
  return 62 + octave * 12 + SCALE[degree - octave * 7];
};

/** The melody, bar by bar: [step of the scale, beats]. */
const TUNE: readonly (readonly (readonly [number, number])[])[] = [
  [
    [0, 2],
    [4, 2],
  ],
  [
    [5, 1],
    [4, 1],
    [2, 2],
  ],
  [
    [1, 2],
    [2, 1],
    [4, 1],
  ],
  [[0, 4]],
  [
    [0, 2],
    [4, 2],
  ],
  [
    [5, 1],
    [7, 1],
    [6, 2],
  ],
  [
    [4, 2],
    [2, 1],
    [1, 1],
  ],
  [[1, 4]],
  [
    [2, 2],
    [5, 2],
  ],
  [
    [4, 1],
    [3, 1],
    [2, 2],
  ],
  [
    [3, 2],
    [5, 1],
    [7, 1],
  ],
  [[6, 4]],
  [
    [7, 2],
    [5, 2],
  ],
  [
    [4, 1],
    [2, 1],
    [1, 2],
  ],
  [
    [3, 1],
    [2, 1],
    [1, 1],
    [-1, 1],
  ],
  [[0, 4]],
];

/** One chord a bar, as steps of the scale from the bass up. */
const CHORDS: readonly (readonly number[])[] = [
  [0, 4, 8, 9],
  [-2, 2, 5, 7],
  [-3, 1, 4, 7],
  [0, 4, 7, 9],
  [0, 4, 8, 9],
  [-4, 2, 5, 7],
  [-5, 2, 4, 7],
  [-3, 1, 5, 8],
  [-2, 2, 5, 8],
  [-5, 2, 4, 7],
  [-4, 2, 5, 7],
  [-3, 1, 4, 8],
  [-2, 2, 5, 7],
  [-5, 0, 4, 9],
  [-6, 1, 3, 5],
  [0, 4, 7, 9],
];
const BARS = TUNE.length;

export interface Mood {
  dim: Dim;
  held: boolean;
  flipped: boolean;
  turn: number;
  thin: boolean;
  /** A big guardian plays the tune stiffly and never gets past its first bars. */
  boss: boolean;
  /** The map and the story are quieter. */
  soft: boolean;
}

export const CALM: Mood = {
  dim: 1,
  held: false,
  flipped: false,
  turn: 0,
  thin: false,
  boss: false,
  soft: false,
};

export class Score {
  private mood: Mood = CALM;
  private readonly parts;
  private bar = 0;
  private readonly stopAll: () => void;

  constructor(
    private readonly tone: Tone,
    out: ToneModule.InputNode,
    /** On a phone: a shorter hall, which is most of the work. */
    light = false,
  ) {
    const hall = new tone.Reverb({ decay: light ? 3.2 : 7, preDelay: 0.03, wet: 1 });
    const hallLevel = new tone.Gain(0.5).connect(out);
    hall.connect(hallLevel);
    const dry = new tone.Gain(0.8).connect(out);
    const voice = (volume: number) => {
      const level = new tone.Gain(0);
      const pan = new tone.Panner(0);
      const trim = new tone.Gain(volume);
      level.connect(trim);
      trim.connect(pan);
      pan.connect(dry);
      pan.connect(hall);
      return { level, pan };
    };

    // The lone note: a soft bell with nothing on it.
    const one = voice(3.2);
    const bell = new tone.PolySynth(tone.FMSynth, {
      harmonicity: 2,
      modulationIndex: 0.9,
      envelope: { attack: 0.02, decay: 1.6, sustain: 0.05, release: 2.4 },
      modulationEnvelope: { attack: 0.01, decay: 0.5, sustain: 0, release: 0.5 },
    }).connect(one.level);

    const lead = voice(2.7);
    const sing = new tone.PolySynth(tone.FMSynth, {
      harmonicity: 1,
      modulationIndex: 1.7,
      envelope: { attack: 0.05, decay: 0.9, sustain: 0.32, release: 1.8 },
      modulationEnvelope: { attack: 0.03, decay: 0.7, sustain: 0.15, release: 1 },
    }).connect(lead.level);

    // The same tune from the other side of the hidden way: late, and a hair out of tune.
    const twin = voice(2);
    const drift = new tone.Vibrato({ frequency: 0.23, depth: 0.12 }).connect(twin.level);
    const echo = new tone.PolySynth(tone.FMSynth, {
      harmonicity: 1.5,
      modulationIndex: 0.8,
      detune: 9,
      envelope: { attack: 0.22, decay: 1, sustain: 0.3, release: 2.6 },
      modulationEnvelope: { attack: 0.2, decay: 0.8, sustain: 0.1, release: 1 },
    }).connect(drift);

    const pads = voice(0.6);
    const warm = new tone.Filter(850, "lowpass").connect(pads.level);
    const pad = new tone.PolySynth(tone.Synth, {
      oscillator: { type: "fatsawtooth", count: 3, spread: 18 },
      envelope: { attack: 1.4, decay: 0.8, sustain: 0.7, release: 3.2 },
    }).connect(warm);

    const lows = voice(0.5);
    const bass = new tone.Synth({
      oscillator: { type: "triangle" },
      envelope: { attack: 0.06, decay: 1.2, sustain: 0.4, release: 1.4 },
    }).connect(new tone.Filter(320, "lowpass").connect(lows.level));

    const rain = voice(0.9);
    const drops = new tone.PingPongDelay({ delayTime: "8n.", feedback: 0.35, wet: 0.4 }).connect(
      rain.level,
    );
    const pluck = new tone.PolySynth(tone.Synth, {
      oscillator: { type: "sine" },
      envelope: { attack: 0.004, decay: 0.35, sustain: 0, release: 0.4 },
    }).connect(drops);

    // The guardian's pulse: one low note, over and over.
    const stern = voice(1.4);
    const knock = new tone.MonoSynth({
      oscillator: { type: "sawtooth" },
      filter: { type: "lowpass", Q: 1 },
      envelope: { attack: 0.01, decay: 0.22, sustain: 0, release: 0.2 },
      filterEnvelope: { attack: 0.01, decay: 0.18, sustain: 0, baseFrequency: 90, octaves: 2 },
    }).connect(stern.level);

    this.parts = { one, lead, twin, pads, lows, rain, stern };
    const transport = tone.getTransport();
    transport.bpm.value = 69;
    transport.timeSignature = 4;
    const beat = () => 60 / transport.bpm.value;
    const pitch = (midi: number) => tone.Frequency(midi, "midi").toFrequency();

    const playBar = (time: number) => {
      const { boss, flipped, held, dim, thin } = this.mood;
      if (held) return;
      const at = boss ? this.bar % 4 : this.bar % BARS;
      this.bar++;
      const chord = CHORDS[at];
      const b = beat();
      // Small, slow changes in touch keep the loop from sounding like one.
      const touch = () => 0.5 + Math.random() * 0.18;
      if (dim === 1) {
        // One note, but it already has the rhythm of the tune it belongs to.
        let from = 0;
        for (const [, beats] of TUNE[at]) {
          bell.triggerAttackRelease(
            pitch(note(0)),
            beats * b,
            time + from * b,
            from ? touch() * 0.75 : touch(),
          );
          from += beats;
        }
      } else bell.triggerAttackRelease(pitch(note(0)), b * 2, time, touch());
      if (this.bar % 2 === 0)
        bell.triggerAttackRelease(pitch(note(0) - 12), b * 2, time + b * 2, 0.26);
      let when = 0;
      for (const [degree, beats] of TUNE[at]) {
        const played = flipped ? 7 - degree : degree;
        const start = time + when * b + (boss ? 0 : Math.random() * 0.012);
        sing.triggerAttackRelease(
          pitch(note(played)),
          beats * b * (boss ? 0.5 : 0.92),
          start,
          touch(),
        );
        if (dim === 4) {
          const late = thin ? 0 : 1.5 * b;
          echo.triggerAttackRelease(
            pitch(note(played + (thin ? 2 : 0))),
            beats * b,
            start + late,
            touch() * 0.8,
          );
        }
        when += beats;
      }
      if (dim >= 3) {
        pad.triggerAttackRelease(
          chord.slice(1).map((d) => pitch(note(d))),
          b * 4.2,
          time,
          0.4,
        );
        bass.triggerAttackRelease(pitch(note(chord[0]) - 12), b * 3, time, 0.7);
        // Every other phrase leaves the rain out, so there is somewhere to rest.
        if (Math.floor(at / 4) % 2 === 1 || dim === 4)
          for (let i = 0; i < 8; i++) {
            if (Math.random() < 0.3) continue;
            const d = chord[1 + ((i * (dim === 4 ? 3 : 1)) % (chord.length - 1))];
            pluck.triggerAttackRelease(
              pitch(note(d) + 12),
              0.2,
              time + (i * b) / 2,
              0.25 + Math.random() * 0.2,
            );
          }
      }
      if (boss)
        for (let i = 0; i < 4; i++)
          knock.triggerAttackRelease(
            pitch(38 + (i === 3 ? 1 : 0)),
            0.2,
            time + i * b,
            i ? 0.4 : 0.7,
          );
    };
    const id = transport.scheduleRepeat((time) => {
      try {
        playBar(time);
      } catch {
        // A page that stood still for a moment asks for two bars at once. One is enough.
      }
    }, "1m");

    this.stopAll = () => {
      transport.clear(id);
      for (const synth of [bell, sing, echo, pad, pluck]) synth.releaseAll();
      for (const node of [
        bell,
        sing,
        echo,
        drift,
        pad,
        warm,
        bass,
        pluck,
        drops,
        knock,
        hall,
        hallLevel,
        dry,
      ])
        node.dispose();
    };
    transport.start("+0.1");
    this.feel(CALM, 0.1);
  }

  feel(mood: Mood, seconds = 0.7) {
    const { dim, held, turn, thin, boss, soft } = mood;
    const { parts, tone } = this;
    this.mood = mood;
    const now = tone.now();
    const to = (gain: ToneModule.Gain, value: number) => {
      gain.gain.cancelScheduledValues(now);
      gain.gain.setTargetAtTime(value * (soft ? 0.7 : 1), now, seconds / 3);
    };
    const pan = (p: ToneModule.Panner, value: number) => {
      p.pan.cancelScheduledValues(now);
      p.pan.setTargetAtTime(value, now, 0.25);
    };
    to(parts.one.level, dim === 1 ? 1 : 0.35);
    to(parts.lead.level, dim >= 2 ? 1 : 0);
    to(parts.twin.level, dim === 4 ? 1 : 0);
    to(parts.pads.level, dim >= 3 ? (held ? 0.4 : 1) : 0);
    to(parts.lows.level, dim >= 3 ? 1 : 0);
    to(parts.rain.level, dim >= 3 ? 1 : 0);
    to(parts.stern.level, boss && !held ? 1 : 0);
    // The room turns, and the voices trade places round you.
    const angle = (turn * Math.PI) / 2;
    const apart = dim === 4 && !thin ? 0.7 : 0.35;
    pan(parts.lead.pan, dim >= 3 ? Math.cos(angle) * -apart : 0);
    pan(parts.twin.pan, Math.cos(angle) * apart);
    pan(parts.rain.pan, dim >= 3 ? Math.sin(angle) * 0.5 : 0);
  }

  /** Back to the first bar, for a new room. */
  restart() {
    this.bar = 0;
  }

  dispose() {
    this.tone.getTransport().stop();
    this.stopAll();
  }
}
