/**
 * The rooms this version can draw. The package has more by now, with things that move by
 * themselves, which only the Godot version (apps/nova-shift) has pictures for.
 */

import { LEVELS as ALL, type Save } from "@khelghar/nova-shift";

export const LEVELS = ALL.filter((level) =>
  level.stages.every(
    (s) => !(s.movers || s.beams || s.hatches || s.tide || s.echo || s.follower !== undefined),
  ),
);

/** The first room not finished yet, or the number of rooms when all are. */
export function reached(save: Save) {
  const next = LEVELS.findIndex((level) => !save.done[level.id]);
  return next < 0 ? LEVELS.length : next;
}

/** A room opens when the one before it is done, and never shuts again. */
export const isOpen = (save: Save, index: number) =>
  index === 0 || !!save.done[LEVELS[index].id] || !!save.done[LEVELS[index - 1]?.id];
