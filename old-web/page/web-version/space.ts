/** The dark the rooms float in: haze, stars, drifting dust, and huge quiet shapes far away. */

import type { World } from "@khelghar/nova-shift";
import * as THREE from "three";
import { HAZE, INK, skyShader, stoneMaterial, uniforms } from "./look";
import { makeBlock } from "./shapes";
import type { Show } from "./show";

export class Space {
  readonly group = new THREE.Group();
  private readonly sky: THREE.Mesh<THREE.SphereGeometry, THREE.ShaderMaterial>;
  private readonly dust: THREE.Points<THREE.BufferGeometry, THREE.ShaderMaterial>;
  private readonly far = new THREE.Group();
  private readonly trash: { dispose: () => void }[] = [];
  private drift = 0;

  constructor(world: World, many: number, size: readonly number[]) {
    const [low, high, stars] = HAZE[world];
    this.sky = new THREE.Mesh(
      new THREE.SphereGeometry(400, 40, 24),
      new THREE.ShaderMaterial({
        ...skyShader,
        side: THREE.BackSide,
        depthWrite: false,
        uniforms: {
          uLow: { value: new THREE.Color(low) },
          uHigh: { value: new THREE.Color(high) },
          uStars: { value: stars },
          uClock: uniforms.clock,
        },
      }),
    );
    this.sky.renderOrder = -10;
    const at = new Float32Array(many * 3);
    const seed = new Float32Array(many);
    for (let i = 0; i < many; i++) {
      at[i * 3] = (Math.random() - 0.5) * (size[0] + 16) + size[0] / 2;
      at[i * 3 + 1] = (Math.random() - 0.5) * 18 + size[1] / 2;
      at[i * 3 + 2] = (Math.random() - 0.5) * 18 + size[2] / 2;
      seed[i] = Math.random();
    }
    const geometry = new THREE.BufferGeometry();
    geometry.setAttribute("position", new THREE.BufferAttribute(at, 3));
    geometry.setAttribute("seed", new THREE.BufferAttribute(seed, 1));
    this.dust = new THREE.Points(
      geometry,
      new THREE.ShaderMaterial({
        transparent: true,
        depthWrite: false,
        blending: THREE.AdditiveBlending,
        uniforms: {
          uDrift: { value: 0 },
          uLamp: { value: new THREE.Vector3() },
          uFall: { value: 1 },
        },
        vertexShader: /* glsl */ `attribute float seed; uniform float uDrift; uniform vec3 uLamp; uniform float uFall; varying float vA;
          void main(){ vec3 p = position; float t = uDrift;
            p += vec3(sin(t * 0.21 + seed * 40.0), sin(t * 0.17 + seed * 71.0), cos(t * 0.19 + seed * 23.0)) * 1.3;
            p.y += (fract(seed * 7.0 - t * 0.012 * uFall) - 0.5) * 7.0;
            float d = distance(p, uLamp); vA = (0.1 + 1.1 / (1.0 + d * d * 0.09)) * (0.35 + 0.65 * fract(seed * 13.0));
            vec4 v = modelViewMatrix * vec4(p, 1.0); gl_PointSize = (16.0 + 30.0 * fract(seed * 91.0)) / -v.z * 1.6; gl_Position = projectionMatrix * v; }`,
        fragmentShader: `varying float vA; void main(){ float a = pow(max(0.0, 1.0 - length(gl_PointCoord - 0.5) * 2.0), 3.0); gl_FragColor = vec4(vec3(1.0, 0.86, 0.68), a * vA * 0.5); }`,
      }),
    );
    this.dust.frustumCulled = false;
    // Slabs from other rooms, far enough off to be only shapes.
    const material = stoneMaterial("#15180f");
    this.trash.push(material);
    if (world > 1)
      for (let i = 0; i < 9; i++) {
        const block = makeBlock(0.3);
        const s = 14 + ((i * 7) % 11) * 2;
        block.resize(s, 4 + ((i * 3) % 5) * 4, 9 + ((i * 5) % 7) * 2);
        const mesh = new THREE.Mesh(block.geometry, material);
        const a = (i / 9) * Math.PI * 2 + 0.4;
        mesh.position.set(
          Math.sin(a) * (190 + i * 9),
          -60 + ((i * 41) % 110),
          Math.cos(a) * (190 + i * 9),
        );
        mesh.rotation.set(i * 0.7, i * 1.3, i * 0.4);
        this.far.add(mesh);
        this.trash.push(block.geometry);
      }
    this.group.add(this.sky, this.dust, this.far);
    this.trash.push(this.sky.geometry, this.sky.material, geometry, this.dust.material);
  }

  update(show: Show, dt: number, camera: THREE.Camera) {
    this.drift += dt * (1 - show.hush);
    this.sky.position.copy(camera.position);
    this.dust.material.uniforms.uDrift.value = this.drift;
    this.dust.material.uniforms.uLamp.value.copy(show.at);
    this.dust.material.uniforms.uFall.value = show.upright;
    // On a line, or on a page, there is no far away.
    this.far.visible = show.dim >= 3;
    this.far.rotation.y = this.drift * 0.002;
    this.far.position.set(show.room.size[0] / 2, 0, show.room.size[2] / 2);
  }

  dispose() {
    for (const thing of this.trash) thing.dispose();
  }
}

export const KEY_LIGHT = { color: "#e3ece2", power: 1.9 };
export const SKY_LIGHT = { up: "#7f8f84", down: INK.space, power: 0.32 };
