/** Prints the best way through every room, and says where a player could get stuck. */

import { buildRoom, GUIDE, LEVELS, POWER_OF, solveRoom, survey } from "../src/index";

/** Ids, or the start of them. Nothing means every room. */
const only = process.argv.slice(2).filter((a) => a !== "--");
for (const level of [...GUIDE, ...LEVELS]) {
  if (only.length && !only.some((id) => level.id.startsWith(id))) continue;
  const room = buildRoom(level);
  const began = performance.now();
  const way = solveRoom(room);
  const took = Math.round(performance.now() - began);
  const without = level.needs.map((need) => {
    const less = solveRoom(room, {
      allow: (what, state) =>
        typeof need === "number"
          ? !(what.kind === "shift" && what.dim === need)
          : !(what.kind === "power" && POWER_OF[state.dim] === need),
    });
    return `${need}:${less ? "NOT NEEDED" : "ok"}`;
  });
  const traps = room.stages.map((_, i) => {
    const { states, stuck } = survey(room, i);
    if (only.length)
      for (const s of stuck.filter((_, n) => n % Math.ceil(stuck.length / 4) === 0))
        console.log("stuck", i, JSON.stringify({ ...s, trail: undefined }));
    return `${states}/${stuck.length}`;
  });
  const { moves, shifts, powers } = way ?? { moves: -1, shifts: -1, powers: -1 };
  const same =
    level.par.moves === moves && level.par.shifts === shifts && level.par.powers === powers;
  console.log(
    `${level.id.padEnd(14)} moves: ${moves}, shifts: ${shifts}, powers: ${powers}${same ? "" : "  (par is out of date)"}  ${without.join(" ")}  states/stuck ${traps.join(" ")}  ${took} ms`,
  );
  if (only.length)
    console.log(
      way?.acts.map((a) => ("way" in a ? a.way : "dim" in a ? a.dim : "POWER")).join(" "),
    );
}
