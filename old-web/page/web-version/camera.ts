/** The camera: level with the line, square to the page, and leaning in from above in the Deep. */

import { lineAxis } from "@khelghar/nova-shift";
import * as THREE from "three";
import type { Show } from "./show";

/** Room kept clear for the buttons, as a share of the picture. */
export interface Margin {
  top: number;
  bottom: number;
  side: number;
  /** Pushes the room to the right by this share of the picture, away from a menu on the left. Below 0 to the left. */
  right?: number;
}

const corner = new THREE.Vector3();
const across = new THREE.Vector3();
const upward = new THREE.Vector3();
const back = new THREE.Vector3();
const middle = new THREE.Vector3();

export class Rig {
  margin: Margin = { top: 0.12, bottom: 0.2, side: 0.05 };
  private lift = 0;
  private swing = 0;
  private far = 40;
  private readonly aim = new THREE.Vector3();
  private readonly low = new THREE.Vector3();
  private readonly high = new THREE.Vector3();
  private fresh = true;

  /** Go straight there next time. */
  cut() {
    this.fresh = true;
  }

  update(show: Show, dt: number, camera: THREE.PerspectiveCamera) {
    const { dim, room, state } = show;
    const [w, h, d] = room.size;
    const axis = lineAxis(state.turn);
    const deep = dim >= 3;
    const k = this.fresh || show.still ? 1 : 1 - Math.exp(-5.2 * dt);
    this.fresh = false;
    const mix = (a: number, b: number) => a + (b - a) * k;
    this.lift = mix(this.lift, (deep ? 0.62 : dim === 2 ? 0.1 : 0) + (deep ? show.lean.y : 0));
    this.swing = mix(this.swing, (deep ? -0.34 : 0) + (deep ? show.lean.x : 0));
    const angle = show.angle + this.swing;

    // What has to be in the picture.
    const low = corner.set(-0.5, -0.5, -0.5).clone();
    const high = corner.set(w - 0.5, h - 0.5, d - 0.5).clone();
    if (dim === 1) {
      low.y = state.at[1] - 2.4;
      high.y = state.at[1] + 2.4;
    }
    // Empty air above the walls doesn't need a place in the picture.
    if (deep) high.y = Math.min(high.y, 5.5);
    if (!deep) {
      const other = axis ? "x" : "z";
      low[other] = state.at[axis ? 0 : 2] - 0.4;
      high[other] = low[other] + 0.8;
    }
    // On a narrow screen a long room is followed instead of shrunk to a thread.
    const tan = Math.tan((camera.fov * Math.PI) / 360);
    if (!deep && camera.aspect < 0.9) {
      const along = axis ? "z" : "x";
      const long = high[along] - low[along];
      // One that is nearly short enough still shows its way out.
      const show_ = long <= 21 ? long : 17;
      if (long > show_) {
        const c = THREE.MathUtils.clamp(
          show.at[along],
          low[along] + show_ / 2,
          high[along] - show_ / 2,
        );
        low[along] = c - show_ / 2;
        high[along] = c + show_ / 2;
      }
    }
    this.low.lerp(low, k);
    this.high.lerp(high, k);

    back.set(
      Math.sin(angle) * Math.cos(this.lift),
      Math.sin(this.lift),
      Math.cos(angle) * Math.cos(this.lift),
    );
    across.set(Math.cos(angle), 0, -Math.sin(angle));
    upward.crossVectors(back, across);
    middle.copy(this.low).add(this.high).multiplyScalar(0.5);
    const { top, bottom, side, right = 0 } = this.margin;
    const sx = tan * camera.aspect * (1 - side * 2 - Math.abs(right));
    const sy = tan * (1 - top - bottom);
    let reach = 4;
    let loY = 0;
    let hiY = 0;
    for (let i = 0; i < 8; i++) {
      corner
        .set(
          i & 1 ? this.high.x : this.low.x,
          i & 2 ? this.high.y : this.low.y,
          i & 4 ? this.high.z : this.low.z,
        )
        .sub(middle);
      const x = Math.abs(corner.dot(across));
      const y = corner.dot(upward);
      const z = corner.dot(back);
      reach = Math.max(reach, x / sx + z, Math.abs(y) / sy + z);
      loY = Math.min(loY, y);
      hiY = Math.max(hiY, y);
    }
    this.far = this.far === 40 ? reach : mix(this.far, reach);
    // Leaning a little towards him keeps the picture alive without losing the room.
    this.aim.copy(middle).lerp(show.at, deep ? 0.06 : 0.03);
    this.aim.addScaledVector(upward, (top - bottom) * tan * this.far);
    if (right) this.aim.addScaledVector(across, -right * tan * camera.aspect * this.far);
    camera.position.copy(this.aim).addScaledVector(back, this.far);
    if (show.shake > 0) {
      const s = show.shake * show.shake * 0.28;
      camera.position.addScaledVector(across, Math.sin(show.time * 61) * s);
      camera.position.addScaledVector(upward, Math.cos(show.time * 53) * s);
    }
    camera.up.copy(upward);
    camera.lookAt(middle.copy(camera.position).sub(back));
  }
}
