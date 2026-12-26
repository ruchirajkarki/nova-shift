/** The outline of a room's map piece. The same in the room and on the map. */
export function shardPoints(seed: number): [number, number][] {
  return Array.from({ length: 7 }, (_, i) => {
    const a = (i / 7) * Math.PI * 2;
    const r = 0.36 + 0.14 * Math.sin(seed * 7.3 + i * 2.4) + 0.05 * Math.cos(seed + i * 5.1);
    return [Math.cos(a) * r, Math.sin(a) * r];
  });
}
