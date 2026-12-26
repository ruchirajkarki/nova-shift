/** Geometry made here: blocks whose bevel stays the same at any size, and soft sculpted bodies. */

import * as THREE from "three";

export interface Block {
  geometry: THREE.BufferGeometry;
  /** Give it a new size without stretching the bevel. */
  resize: (x: number, y: number, z: number) => void;
}

/** A box with rounded edges. `resize` moves its corners and leaves the roundness alone. */
export function makeBlock(bevel = 0.07, steps = 2): Block {
  const n = steps * 2 + 2;
  const corner: number[] = [];
  const round: number[] = [];
  const index: number[] = [];
  const faces: [number, number, number, number][] = [
    [0, 1, 2, 1],
    [0, 1, 2, -1],
    [1, 2, 0, 1],
    [1, 2, 0, -1],
    [2, 0, 1, 1],
    [2, 0, 1, -1],
  ];
  // Each side of a face runs: a bevel, one long flat stretch, a bevel.
  const spots = Array.from({ length: n }, (_, i) => {
    const low = i <= steps;
    const k = low ? 1 - i / steps : (i - steps - 1) / steps;
    return { side: low ? -1 : 1, lean: (low ? -1 : 1) * Math.tan((k * Math.PI) / 4) };
  });
  for (const [u, v, w, dir] of faces) {
    const base = corner.length / 3;
    for (const b of spots)
      for (const a of spots) {
        const c = [0, 0, 0];
        c[u] = a.side;
        c[v] = b.side;
        c[w] = dir;
        const r = [0, 0, 0];
        r[u] = a.lean;
        r[v] = b.lean;
        r[w] = dir;
        const l = Math.hypot(r[0], r[1], r[2]);
        corner.push(...c);
        round.push(r[0] / l, r[1] / l, r[2] / l);
      }
    for (let j = 0; j < n - 1; j++)
      for (let i = 0; i < n - 1; i++) {
        const p = base + j * n + i;
        if (dir > 0) index.push(p, p + 1, p + n, p + 1, p + n + 1, p + n);
        else index.push(p, p + n, p + 1, p + 1, p + n, p + n + 1);
      }
  }
  const geometry = new THREE.BufferGeometry();
  const position = new Float32Array(corner.length);
  geometry.setAttribute("position", new THREE.BufferAttribute(position, 3));
  geometry.setAttribute("normal", new THREE.Float32BufferAttribute(round, 3));
  geometry.setIndex(index);
  geometry.boundingSphere = new THREE.Sphere();
  const resize = (x: number, y: number, z: number) => {
    const half = [x / 2, y / 2, z / 2];
    const r = Math.min(bevel, ...half);
    for (let i = 0; i < position.length; i++)
      position[i] = corner[i] * (half[i % 3] - r) + round[i] * r;
    geometry.attributes.position.needsUpdate = true;
    if (geometry.boundingSphere) geometry.boundingSphere.radius = Math.hypot(...half);
  };
  resize(1, 1, 1);
  return { geometry, resize };
}

export type Field = (x: number, y: number, z: number) => number;

export const ball = (x: number, y: number, z: number, rx: number, ry = rx, rz = rx): Field => {
  const r = Math.min(rx, ry, rz);
  return (px, py, pz) => (Math.hypot((px - x) / rx, (py - y) / ry, (pz - z) / rz) - 1) * r;
};

/** A limb: thick at one end, thin at the other. */
export const limb =
  (a: readonly number[], b: readonly number[], ra: number, rb: number): Field =>
  (x, y, z) => {
    const d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]];
    const p = [x - a[0], y - a[1], z - a[2]];
    const k = Math.min(
      1,
      Math.max(0, (p[0] * d[0] + p[1] * d[1] + p[2] * d[2]) / (d[0] ** 2 + d[1] ** 2 + d[2] ** 2)),
    );
    return Math.hypot(p[0] - d[0] * k, p[1] - d[1] * k, p[2] - d[2] * k) - (ra + (rb - ra) * k);
  };

/** Melts shapes into one another. */
export const melt =
  (k: number, ...fields: Field[]): Field =>
  (x, y, z) => {
    let d = fields[0](x, y, z);
    for (let i = 1; i < fields.length; i++) {
      const e = fields[i](x, y, z);
      const h = Math.max(k - Math.abs(d - e), 0) / k;
      d = Math.min(d, e) - (h * h * k) / 4;
    }
    return d;
  };

/** Turns a field into a smooth skin (surface nets), with normals taken from the field itself. */
export function sculpt(
  field: Field,
  low: readonly number[],
  high: readonly number[],
  cell: number,
) {
  const size = [0, 1, 2].map((i) => Math.ceil((high[i] - low[i]) / cell) + 1);
  const [nx, ny, nz] = size;
  const at = (i: number, j: number, k: number) => i + nx * (j + ny * k);
  const value = new Float32Array(nx * ny * nz);
  for (let k = 0; k < nz; k++)
    for (let j = 0; j < ny; j++)
      for (let i = 0; i < nx; i++)
        value[at(i, j, k)] = field(low[0] + i * cell, low[1] + j * cell, low[2] + k * cell);
  const vertex = new Int32Array(nx * ny * nz).fill(-1);
  const position: number[] = [];
  for (let k = 0; k < nz - 1; k++)
    for (let j = 0; j < ny - 1; j++)
      for (let i = 0; i < nx - 1; i++) {
        let count = 0;
        const sum = [0, 0, 0];
        for (let axis = 0; axis < 3; axis++)
          for (let e = 0; e < 4; e++) {
            const a = [0, 0, 0];
            a[(axis + 1) % 3] = e & 1;
            a[(axis + 2) % 3] = e >> 1;
            const b = [...a];
            b[axis] = 1;
            const va = value[at(i + a[0], j + a[1], k + a[2])];
            const vb = value[at(i + b[0], j + b[1], k + b[2])];
            if (va < 0 === vb < 0) continue;
            const f = va / (va - vb);
            for (let c = 0; c < 3; c++) sum[c] += a[c] + (b[c] - a[c]) * f;
            count++;
          }
        if (!count) continue;
        vertex[at(i, j, k)] = position.length / 3;
        position.push(
          low[0] + (i + sum[0] / count) * cell,
          low[1] + (j + sum[1] / count) * cell,
          low[2] + (k + sum[2] / count) * cell,
        );
      }
  const index: number[] = [];
  const step = [1, nx, nx * ny];
  for (let k = 1; k < nz - 1; k++)
    for (let j = 1; j < ny - 1; j++)
      for (let i = 1; i < nx - 1; i++) {
        const o = at(i, j, k);
        for (let axis = 0; axis < 3; axis++) {
          const inside = value[o] < 0;
          if (inside === value[o + step[axis]] < 0) continue;
          const u = step[(axis + 1) % 3];
          const v = step[(axis + 2) % 3];
          const q = [vertex[o], vertex[o - u], vertex[o - u - v], vertex[o - v]];
          if (inside) index.push(q[0], q[1], q[2], q[0], q[2], q[3]);
          else index.push(q[0], q[2], q[1], q[0], q[3], q[2]);
        }
      }
  const normal: number[] = [];
  const h = cell * 0.5;
  for (let p = 0; p < position.length; p += 3) {
    const [x, y, z] = [position[p], position[p + 1], position[p + 2]];
    const g = [
      field(x + h, y, z) - field(x - h, y, z),
      field(x, y + h, z) - field(x, y - h, z),
      field(x, y, z + h) - field(x, y, z - h),
    ];
    const l = Math.hypot(...g) || 1;
    normal.push(g[0] / l, g[1] / l, g[2] / l);
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute("position", new THREE.Float32BufferAttribute(position, 3));
  geometry.setAttribute("normal", new THREE.Float32BufferAttribute(normal, 3));
  geometry.setIndex(index);
  geometry.computeBoundingSphere();
  return geometry;
}
