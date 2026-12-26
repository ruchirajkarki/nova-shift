/** Everything square: floors, walls, gates and doors, folding along with the room. */

import { type Box, gateShut, type Look, type Stage } from "@khelghar/nova-shift";
import * as THREE from "three";
import { glassMaterial, haloMaterial, INK, stoneMaterial } from "./look";
import { type Block, makeBlock } from "./shapes";
import { ease, type Show } from "./show";

type Kind = Look | "gate" | "door";

interface Slab {
  kind: Kind;
  box: Box;
  beat: string;
  key: number;
  block: Block;
  mesh: THREE.Mesh<THREE.BufferGeometry, THREE.MeshStandardMaterial>;
  chalk: THREE.LineSegments<THREE.BufferGeometry, THREE.LineDashedMaterial>;
  low: THREE.Vector3;
  high: THREE.Vector3;
  here: number;
  near: number;
  open: number;
  body: number;
  pips: THREE.Sprite[];
}

const SOLID: Record<Kind, number> = { stone: 1, guardian: 1, glass: 0.34, gate: 0.94, door: 0.72 };
const a = new THREE.Vector3();
const b = new THREE.Vector3();

/** The twelve edges of a unit box, for a chalk outline. */
function edges() {
  const box = new THREE.BoxGeometry(1, 1, 1);
  const lines = new THREE.EdgesGeometry(box);
  box.dispose();
  return lines;
}

export class Slabs {
  readonly group = new THREE.Group();
  private readonly slabs: Slab[] = [];
  private readonly chalk = edges();

  constructor(stage: Stage, show: Show) {
    const add = (kind: Kind, box: Box, beat = "", key = -1) => {
      const block = makeBlock(kind === "stone" || kind === "guardian" ? 0.08 : 0.05);
      const material =
        kind === "stone"
          ? stoneMaterial()
          : kind === "guardian"
            ? stoneMaterial(show.level.id === "hedge" ? "#2c3a24" : INK.guardian)
            : kind === "gate"
              ? stoneMaterial("#77736a")
              : kind === "door"
                ? glassMaterial(INK.amber, SOLID.door)
                : glassMaterial();
      if (kind === "guardian") {
        material.emissive.set(INK.rose);
        material.emissiveIntensity = 0.02;
      }
      if (kind === "door") {
        material.emissive.set(INK.amber);
        material.emissiveIntensity = 0.16;
      }
      const mesh = new THREE.Mesh(block.geometry, material);
      const glass = kind === "glass" || kind === "door";
      mesh.castShadow = !glass;
      mesh.receiveShadow = !glass;
      mesh.renderOrder = glass ? 2 : 0;
      const chalk = new THREE.LineSegments(
        this.chalk,
        new THREE.LineDashedMaterial({
          color: INK.chalk,
          transparent: true,
          opacity: 0,
          depthWrite: false,
        }),
      );
      const pips: THREE.Sprite[] = [];
      if (kind === "gate")
        for (let i = 0; i < 4; i++) {
          const pip = new THREE.Sprite(haloMaterial(INK.chalk, 0));
          pip.scale.setScalar(0.5);
          pips.push(pip);
          this.group.add(pip);
        }
      this.group.add(mesh, chalk);
      const e = show.extent(box);
      this.slabs.push({
        kind,
        box,
        beat,
        key,
        block,
        mesh,
        chalk,
        low: new THREE.Vector3(...e.low),
        high: new THREE.Vector3(...e.high),
        here: 0,
        near: 0,
        open: kind === "gate" && !gateShut({ beat }, show.state.beat) ? 1 : 0,
        body: SOLID[kind],
        pips,
      });
    };
    for (const wall of stage.walls) add(wall.look, wall);
    for (const gate of stage.gates) add("gate", gate, gate.beat);
    for (const door of stage.doors) add("door", door, "", door.key);
  }

  update(show: Show, dt: number) {
    const { state } = show;
    const speed = show.still ? 50 : 8.5;
    for (const s of this.slabs) {
      const e = show.extent(s.box);
      if (s.kind === "gate" || s.kind === "door") {
        const open =
          s.kind === "door"
            ? state.keys & (1 << s.key)
              ? 1
              : 0
            : gateShut({ beat: s.beat }, state.beat)
              ? 0
              : 1;
        s.open = ease(s.open, open, show.still ? 50 : 15, dt);
        const mid = (e.low[1] + e.high[1]) / 2;
        const tall = Math.max(0.05, ((e.high[1] - e.low[1]) / 2) * (1 - s.open));
        // Tall ones slide away upwards, small ones pinch shut and open.
        if (e.high[1] - e.low[1] > 1.5) e.low[1] = e.high[1] - tall * 2;
        else {
          e.low[1] = mid - tall;
          e.high[1] = mid + tall;
        }
      }
      a.set(...e.low);
      b.set(...e.high);
      const settled = s.low.distanceToSquared(a) + s.high.distanceToSquared(b) < 1e-6;
      if (!settled || !s.mesh.userData.laid) {
        const k = s.here < 0.02 || show.still ? 1 : 1 - Math.exp(-speed * dt);
        s.low.lerp(a, k);
        s.high.lerp(b, k);
        if (s.low.distanceToSquared(a) + s.high.distanceToSquared(b) < 1e-5) {
          s.low.copy(a);
          s.high.copy(b);
        }
        const size = b.copy(s.high).sub(s.low);
        // A hair smaller than its cells, so neighbours keep a seam between them.
        s.block.resize(size.x - 0.03, size.y - 0.03, size.z - 0.03);
        s.mesh.position.copy(s.low).add(s.high).multiplyScalar(0.5);
        s.chalk.position.copy(s.mesh.position);
        s.chalk.scale.copy(size);
        s.mesh.userData.laid = true;
      }
      s.here = ease(s.here, e.here, speed, dt);
      s.near = ease(s.near, e.near ? 1 : 0, speed, dt);
      const { material } = s.mesh;
      const seen =
        s.here *
        s.body *
        (s.kind === "gate" ? 1 - 0.55 * s.open : 1 - 0.9 * s.open * (s.kind === "door" ? 1 : 0));
      const solid = seen > 0.985;
      if (s.kind !== "glass" && s.kind !== "door") {
        if (material.transparent === solid) {
          material.transparent = !solid;
          material.needsUpdate = true;
        }
        s.mesh.castShadow = seen > 0.5;
      }
      material.opacity = seen;
      s.mesh.visible = seen > 0.012;
      s.chalk.visible = s.near > 0.02;
      s.chalk.material.opacity = s.near * 0.5;
      if (s.pips.length) {
        // One dot for each beat until it changes.
        let left = 1;
        const now = gateShut({ beat: s.beat }, state.beat);
        while (left < 9 && gateShut({ beat: s.beat }, state.beat + left) === now) left++;
        s.pips.forEach((pip, i) => {
          pip.position.set(
            s.mesh.position.x + (i - (Math.min(left, 4) - 1) / 2) * 0.34,
            (show.dim === 1 ? state.at[1] + 1.25 : Math.max(e.high[1], state.at[1])) +
              (show.dim === 1 ? 0 : 0.45),
            s.mesh.position.z + 0.6,
          );
          const on = i < left && s.here > 0.5;
          pip.material.opacity = ease(pip.material.opacity, on ? (now ? 0.9 : 0.4) : 0, 14, dt);
          pip.visible = pip.material.opacity > 0.02;
        });
      }
    }
  }

  dispose() {
    for (const s of this.slabs) {
      s.block.geometry.dispose();
      s.mesh.material.dispose();
      s.chalk.material.dispose();
      for (const pip of s.pips) pip.material.dispose();
    }
    this.chalk.dispose();
  }
}
