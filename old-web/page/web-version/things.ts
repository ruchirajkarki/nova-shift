/** What lives in a room besides Nova and the walls: the way out, keys, lights, balls and guardians. */

import {
  type Ball,
  ballLayer,
  bodyBox,
  type Key,
  keyAt,
  type Light,
  lineAxis,
  type Point,
  type Stage,
} from "@khelghar/nova-shift";
import * as THREE from "three";
import { haloMaterial, INK, uniforms } from "./look";
import { limb, melt, ball as orb, sculpt } from "./shapes";
import { shardPoints } from "./shard";
import { ease, type Show } from "./show";

export interface Thing {
  readonly group: THREE.Object3D;
  update: (show: Show, dt: number) => void;
  dispose: () => void;
}

/** Frees every geometry and material under a group. */
function empty(group: THREE.Object3D) {
  group.traverse((o) => {
    if (o instanceof THREE.Mesh || o instanceof THREE.LineSegments) o.geometry.dispose();
    if (o instanceof THREE.Mesh || o instanceof THREE.LineSegments || o instanceof THREE.Sprite)
      for (const m of Array.isArray(o.material) ? o.material : [o.material]) m.dispose();
  });
}

const glow = (color: string, power = 1) =>
  new THREE.MeshBasicMaterial({
    color: new THREE.Color(color).multiplyScalar(power),
    transparent: true,
    depthWrite: false,
  });

/** A piece of the map: what he finds at the end of every room. */
function shardGeometry(seed: number) {
  const shape = new THREE.Shape();
  shardPoints(seed).forEach(([x, y], i) => {
    if (i) shape.lineTo(x, y);
    else shape.moveTo(x, y);
  });
  shape.closePath();
  const geometry = new THREE.ExtrudeGeometry(shape, {
    depth: 0.07,
    bevelEnabled: true,
    bevelSize: 0.03,
    bevelThickness: 0.03,
    bevelSegments: 2,
  });
  geometry.center();
  return geometry;
}

export class Goal implements Thing {
  readonly group = new THREE.Group();
  private readonly ring: THREE.Mesh<THREE.TorusGeometry, THREE.MeshBasicMaterial>;
  private readonly inner: THREE.Mesh<THREE.TorusGeometry, THREE.MeshBasicMaterial>;
  private readonly shard: THREE.Mesh<THREE.BufferGeometry, THREE.MeshStandardMaterial>;
  private readonly halo = new THREE.Sprite(haloMaterial(INK.mint, 0.4));
  private readonly lamp = new THREE.PointLight(INK.mint, 9, 9, 1.8);
  private readonly at: Point;
  private here = 0;
  private line = 0;

  constructor(
    stage: Stage,
    seed: number,
    private readonly touch = false,
  ) {
    this.at = stage.goal;
    this.ring = new THREE.Mesh(new THREE.TorusGeometry(1.12, 0.05, 12, 72), glow(INK.mint, 1.25));
    this.inner = new THREE.Mesh(new THREE.TorusGeometry(0.86, 0.018, 8, 60), glow(INK.mint, 0.9));
    this.shard = new THREE.Mesh(
      shardGeometry(seed),
      new THREE.MeshStandardMaterial({
        color: INK.mint,
        emissive: INK.mint,
        emissiveIntensity: 0.55,
        roughness: 0.25,
        transparent: true,
      }),
    );
    this.group.add(this.ring, this.inner, this.shard, this.halo, this.lamp);
    this.group.position.set(this.at[0], this.at[1], this.at[2]);
    this.halo.scale.setScalar(4.4);
  }

  update(show: Show, dt: number) {
    const inside = show.inSlice(this.at);
    // Out of this slice it is only a chalk mark: he can see where, not reach it.
    this.here = ease(this.here, show.state.won ? 0 : inside ? 1 : 0.16, 8, dt);
    this.line = ease(this.line, show.dim === 1 ? 1 : 0, 8, dt);
    const t = show.time;
    const face = show.angle;
    this.ring.rotation.set(
      0,
      face + t * 0.7 * (1 - show.flat) * (1 - this.line) + this.line * 1.25,
      0,
    );
    this.inner.rotation.set(t * 0.5, face + 0.6 + t * 0.4, 0);
    this.shard.rotation.set(0.25, face + t * 0.9, 0.1);
    const s = 1 - this.line * 0.45;
    this.ring.scale.set(1, s, 1);
    this.inner.scale.setScalar(s);
    const vanish = show.state.won ? 1 + show.won * 2.4 : 1;
    this.group.scale.setScalar(vanish * (this.touch ? 0.001 : 1));
    this.group.visible = this.here > 0.015;
    this.ring.material.opacity = this.here;
    this.inner.material.opacity = this.here * 0.6;
    this.shard.material.opacity = this.here;
    this.halo.material.opacity = this.here * (0.36 + 0.06 * Math.sin(t * 1.8));
    this.lamp.intensity = this.here > 0.5 ? 9 * this.here : 0;
  }

  dispose() {
    empty(this.group);
    this.lamp.dispose();
  }
}

export class Keys implements Thing {
  readonly group = new THREE.Group();
  private readonly each: {
    key: Key;
    body: THREE.Group;
    halo: THREE.Sprite;
    got: number;
    here: number;
  }[];

  constructor(stage: Stage) {
    this.each = stage.keys.map((key) => {
      const body = new THREE.Group();
      const metal = new THREE.MeshStandardMaterial({
        color: INK.amber,
        emissive: INK.amber,
        emissiveIntensity: 0.55,
        roughness: 0.3,
        metalness: 0.5,
        transparent: true,
      });
      const bow = new THREE.Mesh(new THREE.TorusGeometry(0.24, 0.07, 10, 28), metal);
      bow.position.y = 0.34;
      const stem = new THREE.Mesh(new THREE.CylinderGeometry(0.055, 0.055, 0.72, 10), metal);
      stem.position.y = -0.22;
      body.add(bow, stem);
      for (const [y, w] of [
        [-0.5, 0.24],
        [-0.33, 0.17],
      ]) {
        const tooth = new THREE.Mesh(new THREE.BoxGeometry(w, 0.09, 0.09), metal);
        tooth.position.set(w / 2, y, 0);
        body.add(tooth);
      }
      const halo = new THREE.Sprite(haloMaterial(INK.amber, 0.4));
      halo.scale.setScalar(2.6);
      const p = key.path[0];
      body.position.set(p[0], p[1], p[2]);
      this.group.add(body, halo);
      return { key, body, halo, got: 0, here: 1 };
    });
  }

  update(show: Show, dt: number) {
    this.each.forEach((k, i) => {
      const p = keyAt(k.key, show.state.beat);
      const has = (show.state.keys >> i) & 1;
      k.got = ease(k.got, has, 7, dt);
      k.here = ease(k.here, show.inSlice(p) ? 1 : 0.2, 8, dt);
      const { body, halo } = k;
      if (has) body.position.lerp(show.at, 1 - Math.exp(-7 * dt));
      else {
        body.position.x = ease(body.position.x, p[0], 6, dt);
        body.position.z = ease(body.position.z, p[2], 6, dt);
        body.position.y = p[1] + Math.sin(show.time * 1.9 + i) * 0.1 * (1 - show.spark);
      }
      body.rotation.set(0, show.angle + Math.sin(show.time * 0.9) * 0.9, 0.3);
      body.scale.setScalar(Math.max(0.001, (1 - k.got) * (1 - show.spark * 0.25)));
      halo.position.copy(body.position);
      halo.material.opacity = (1 - k.got) * k.here * 0.42;
      const metal = (body.children[0] as THREE.Mesh).material as THREE.MeshStandardMaterial;
      metal.opacity = k.here;
      body.visible = k.got < 0.97;
    });
  }

  dispose() {
    empty(this.group);
  }
}

/** The flying lights on the Line, with a dot for each of the next beats: full when it will burn. */
export class Lights implements Thing {
  readonly group = new THREE.Group();
  private readonly each: {
    light: Light;
    glows: {
      core: THREE.Mesh<THREE.CapsuleGeometry, THREE.MeshBasicMaterial>;
      shell: THREE.LineSegments<THREE.EdgesGeometry, THREE.LineBasicMaterial>;
      halo: THREE.Sprite;
      dots: THREE.Sprite[];
      lit: number;
    }[];
  }[];
  private readonly rose = new THREE.Color(INK.rose).multiplyScalar(1.35);
  private readonly ash = new THREE.Color("#b9c2bd");

  constructor(stage: Stage) {
    this.each = stage.lights.map((light) => {
      const most = light.speed
        ? Math.floor(light.reach / Math.abs(light.speed) / light.every) + 1
        : 1;
      const glows = Array.from({ length: most }, () => {
        const core = new THREE.Mesh(
          new THREE.CapsuleGeometry(0.34, Math.max(0.05, light.length - 0.75), 8, 18),
          glow(INK.rose),
        );
        core.rotation.z = Math.PI / 2;
        const box = new THREE.BoxGeometry(light.length - 0.08, 1.1, 0.5);
        const shell = new THREE.LineSegments(
          new THREE.EdgesGeometry(box),
          new THREE.LineBasicMaterial({ color: INK.rose, transparent: true, opacity: 0.4 }),
        );
        box.dispose();
        const halo = new THREE.Sprite(haloMaterial(INK.rose, 0.7));
        halo.scale.set(light.length + 3.4, 3.6, 1);
        const dots = [0, 1, 2].map((i) => {
          const dot = new THREE.Sprite(haloMaterial(INK.rose, 0));
          dot.scale.setScalar(i ? 0.42 : 0.56);
          this.group.add(dot);
          return dot;
        });
        this.group.add(core, shell, halo);
        return { core, shell, halo, dots, lit: 1 };
      });
      return { light, glows };
    });
  }

  update(show: Show, dt: number) {
    const { state } = show;
    for (const { light, glows } of this.each) {
      const burns = (age: number) => light.glow[age % light.glow.length] === "#";
      glows.forEach((g, i) => {
        const age = (state.beat % light.every) + i * light.every;
        const gone = Math.abs(light.speed) * age > light.reach;
        const front = light.at + light.speed * (age - show.lag);
        const middle = front - (light.speed < 0 ? -1 : 1) * ((light.length - 1) / 2);
        const seen = show.dim === 1 && !gone ? 1 : 0;
        g.lit = ease(g.lit, burns(age) ? 1 : 0, 20, dt);
        const y = state.at[1];
        for (const o of [g.core, g.shell, g.halo]) {
          o.position.set(middle, y, 0);
          o.visible = seen > 0;
        }
        const flick = 0.93 + 0.07 * Math.sin(show.time * 17 + i * 3);
        g.core.material.color.copy(this.rose).lerp(this.ash, show.hush * 0.75);
        g.core.material.opacity = 0.04 + g.lit * 0.96;
        g.core.scale.setScalar(0.72 + 0.28 * g.lit * flick);
        g.halo.material.opacity = g.lit * 0.75 * flick * (1 - show.hush * 0.5);
        g.shell.material.opacity = 0.18 + (1 - g.lit) * 0.5;
        g.dots.forEach((dot, n) => {
          dot.position.set(middle + (light.speed > 0 ? -1 : 1) * (n - 1) * 0.42, y + 1.35, 0);
          dot.material.opacity = seen * (burns(age + 1 + n) ? 0.95 : 0.22);
          dot.visible = seen > 0;
        });
      });
    }
  }

  dispose() {
    empty(this.group);
  }
}

/** A ball of the Open: what you see is the slice of it that crosses this layer, and nothing else. */
export class Balls implements Thing {
  readonly group = new THREE.Group();
  private readonly each: {
    ball: Ball;
    mesh: THREE.Mesh<THREE.SphereGeometry, THREE.ShaderMaterial>;
    ghosts: THREE.LineLoop<THREE.BufferGeometry, THREE.LineDashedMaterial>[];
    layer: number;
    was: number;
  }[];

  constructor(stage: Stage) {
    const circle = new THREE.BufferGeometry().setFromPoints(
      Array.from({ length: 73 }, (_, i) => {
        const a = (i / 72) * Math.PI * 2;
        return new THREE.Vector3(Math.cos(a), Math.sin(a), 0);
      }),
    );
    this.each = stage.balls.map((ball) => {
      const mesh = new THREE.Mesh(
        new THREE.SphereGeometry(1, 64, 44),
        new THREE.ShaderMaterial({
          transparent: true,
          uniforms: {
            uClock: uniforms.clock,
            uW: { value: 0 },
            uFade: { value: 1 },
            uTint: { value: new THREE.Color(ball.moving ? INK.rose : INK.stone) },
            uSpot: { value: new THREE.Vector3() },
          },
          vertexShader: /* glsl */ `varying vec3 vN; varying vec3 vP; varying vec3 vAt; varying vec3 vV;
            void main(){ vP = position; vec4 w = modelMatrix * vec4(position, 1.0); vAt = w.xyz; vN = normalize(mat3(modelMatrix) * normal); vV = normalize(cameraPosition - w.xyz); gl_Position = projectionMatrix * viewMatrix * w; }`,
          fragmentShader: /* glsl */ `varying vec3 vN; varying vec3 vP; varying vec3 vAt; varying vec3 vV;
            uniform float uClock; uniform float uW; uniform float uFade; uniform vec3 uTint; uniform vec3 uSpot;
            void main(){
              vec3 n = normalize(vN);
              // Rings cut by the hidden axis: they slide over the skin as the slice moves.
              float bands = abs(fract((vP.y * 2.2 + uW * 0.55 + 0.12 * sin(vP.x * 4.0 + uW))) - 0.5) * 2.0;
              float line = smoothstep(0.9, 0.99, bands);
              float key = max(0.0, dot(n, normalize(vec3(-0.3, 0.9, 0.45))));
              vec3 to = uSpot - vAt; float near = max(0.0, dot(n, normalize(to))) * 9.0 / (4.0 + dot(to, to));
              float rim = pow(1.0 - max(0.0, dot(n, normalize(vV))), 2.6);
              vec3 c = vec3(0.09, 0.1, 0.09) + uTint * (0.05 + key * 0.24) + vec3(1.0, 0.55, 0.22) * near * 0.8;
              c = mix(c, uTint * 1.15, line * 0.6);
              c += uTint * rim * 0.9;
              gl_FragColor = vec4(c, uFade * 0.96);
              #include <tonemapping_fragment>
              #include <colorspace_fragment>
            }`,
        }),
      );
      mesh.position.set(...ball.at);
      const ghosts = [-1, 1].map(() => {
        const ring = new THREE.LineLoop(
          circle,
          new THREE.LineDashedMaterial({
            color: INK.chalk,
            dashSize: 0.07,
            gapSize: 0.06,
            transparent: true,
            opacity: 0.4,
          }),
        );
        ring.computeLineDistances();
        ring.position.set(...ball.at);
        this.group.add(ring);
        return ring;
      });
      this.group.add(mesh);
      const layer = ballLayer(ball, 0);
      return { ball, mesh, ghosts, layer, was: layer };
    });
  }

  update(show: Show, dt: number) {
    const { state } = show;
    for (const b of this.each) {
      const { ball, mesh } = b;
      b.layer = ease(b.layer, ballLayer(ball, state.beat), 9, dt);
      const size = (layer: number) => {
        const off = layer - b.layer;
        return Math.sqrt(Math.max(0, ball.r * ball.r - off * off));
      };
      const r = size(show.layer);
      mesh.visible = r > 0.02;
      mesh.scale.setScalar(Math.max(0.001, r));
      mesh.material.uniforms.uW.value = show.layer - b.layer;
      mesh.material.uniforms.uSpot.value.copy(show.at);
      const box = bodyBox(state);
      b.ghosts.forEach((ring, i) => {
        // What his body would meet one layer each way.
        const layer = i ? box.to[3] : box.from[3];
        const s = layer === state.at[3] ? 0 : size(layer);
        ring.visible = show.dim === 4 && s > 0.05;
        ring.scale.setScalar(Math.max(0.001, s));
        ring.rotation.y = show.angle;
        ring.material.opacity = 0.55 * show.twin;
      });
    }
  }

  dispose() {
    empty(this.group);
    for (const b of this.each) for (const ring of b.ghosts) ring.geometry.dispose();
  }
}

/** One heavy-lidded eye. The guardians of the Line and the Hedge look out through these. */
class Eye {
  readonly group = new THREE.Group();
  private readonly iris: THREE.Mesh<THREE.SphereGeometry, THREE.MeshBasicMaterial>;
  private readonly lids: THREE.Mesh[] = [];

  constructor(size: number) {
    const shape = new THREE.SphereGeometry(1, 28, 20);
    const ball = new THREE.Mesh(
      shape,
      new THREE.MeshStandardMaterial({ color: "#191312", roughness: 0.2 }),
    );
    this.iris = new THREE.Mesh(shape, glow(INK.rose, 1.5));
    this.iris.scale.set(0.42, 0.42, 0.2);
    this.iris.position.z = 0.88;
    this.group.add(ball, this.iris);
    const lid = new THREE.MeshStandardMaterial({ color: INK.guardian, roughness: 0.7 });
    for (const top of [true, false]) {
      const half = new THREE.Mesh(
        new THREE.SphereGeometry(1.09, 28, 12, 0, Math.PI * 2, 0, Math.PI / 2),
        lid,
      );
      if (!top) half.rotation.z = Math.PI;
      const hinge = new THREE.Group();
      hinge.add(half);
      this.lids.push(half);
      this.group.add(hinge);
    }
    this.group.scale.setScalar(size);
  }

  /** `open` from 0 to 1; `x` and `y` are where it looks, -1 to 1. */
  look(open: number, x: number, y: number) {
    this.iris.position.set(x * 0.5, y * 0.4, Math.sqrt(Math.max(0.2, 0.8 - x * x * 0.25)));
    const angle = 0.18 + open * 0.85;
    this.lids[0].rotation.x = -angle;
    this.lids[1].rotation.x = -angle * 0.8;
    this.iris.material.opacity = 0.25 + 0.75 * open;
  }

  dispose() {
    empty(this.group);
  }
}

/** The Blinker and the Keeper: something that fills the end of the line and looks at him. */
class LineGuardian implements Thing {
  readonly group = new THREE.Group();
  private readonly eye: Eye;
  private readonly bar: THREE.Mesh<THREE.CapsuleGeometry, THREE.ShaderMaterial>;
  private readonly halo = new THREE.Sprite(haloMaterial(INK.rose, 0.4));
  private front: number;
  private wide = 1;
  private flash = 0;

  constructor(
    private readonly big: boolean,
    show: Show,
  ) {
    this.front = this.face(show);
    this.eye = new Eye(big ? 1.05 : 0.72);
    this.bar = new THREE.Mesh(
      new THREE.CapsuleGeometry(1, 2, 12, 36),
      new THREE.ShaderMaterial({
        uniforms: {
          uClock: uniforms.clock,
          uHush: uniforms.hush,
          uCracks: { value: 0 },
          uFlash: { value: 0 },
          uTint: { value: new THREE.Color(INK.rose) },
        },
        vertexShader: `varying vec3 vP; varying vec3 vN; varying vec3 vV; void main(){ vP = position; vec4 p = modelViewMatrix * vec4(position,1.0); vN = normalize(normalMatrix * normal); vV = normalize(-p.xyz); gl_Position = projectionMatrix * p; }`,
        fragmentShader: /* glsl */ `varying vec3 vP; varying vec3 vN; varying vec3 vV; uniform float uClock; uniform float uHush; uniform float uCracks; uniform float uFlash; uniform vec3 uTint;
          float h(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
          float n2(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
          void main(){
            float rim = pow(1.0 - abs(dot(normalize(vN), normalize(vV))), 2.8);
            float flow = n2(vec2(vP.y * 3.0 + uClock * 0.5, vP.x * 5.0));
            float a = atan(vP.x, vP.z);
            float jag = n2(vec2(vP.y * 7.0, a * 2.0)) - 0.5;
            float crack = 0.0;
            for (int i = 0; i < 3; i++) { if (float(i) >= uCracks) break; float at = 0.95 - float(i) * 0.55; crack = max(crack, 1.0 - smoothstep(0.0, 0.05, abs(vP.y - at + jag * 0.34 + vP.x * 0.2))); }
            vec3 base = vec3(0.11, 0.075, 0.08) + uTint * (0.02 + rim * 0.8 + flow * flow * 0.22);
            vec3 c = mix(base, vec3(1.0, 0.94, 0.84) * 1.8, crack);
            c += uTint * uFlash * 0.35;
            float g = dot(c, vec3(0.3, 0.55, 0.15));
            c = mix(c, vec3(g), uHush * 0.7);
            gl_FragColor = vec4(c, 1.0);
            #include <tonemapping_fragment>
            #include <colorspace_fragment>
          }`,
      }),
    );
    this.bar.rotation.z = Math.PI / 2;
    this.group.add(this.bar, this.eye.group, this.halo);
  }

  private face(show: Show) {
    return Math.min(...show.stage.walls.map((w) => w.from[0])) - 0.5;
  }

  update(show: Show, dt: number) {
    const front = this.face(show);
    this.front = ease(this.front, front, 4, dt);
    const length = this.big ? 9 : 3;
    const thick = this.big ? 1.6 + 0.05 * Math.sin(show.time * 1.4) : 0.9;
    this.bar.scale.set(thick, length / 4, thick);
    this.bar.position.set(this.front + length / 2, show.state.at[1], 0);
    // Its lid drops one beat before a light sets off: you can always see it coming.
    const light = show.stage.lights[0];
    const until = light ? (light.every - (show.state.beat % light.every)) % light.every : 9;
    const goal = until === 1 ? 0.12 : until === 0 ? 1.15 : this.big ? 0.55 : 0.75;
    this.wide = ease(this.wide, goal, 11, dt);
    this.flash = ease(this.flash, until === 0 ? 1 : 0, 7, dt);
    this.eye.group.position.set(this.front + thick * 0.45, show.state.at[1], thick * 0.86);
    this.eye.group.rotation.y = -0.35;
    const dy = Math.sin(show.time * 0.7) * 0.08;
    this.eye.look(this.wide, -0.75, dy);
    this.bar.material.uniforms.uCracks.value = this.big
      ? show.state.stage + (show.state.won ? 1 : 0)
      : 0;
    this.bar.material.uniforms.uFlash.value = this.flash + show.shake * 0.8;
    this.halo.position.copy(this.eye.group.position);
    this.halo.scale.setScalar(this.big ? 7 : 4);
    this.halo.material.opacity = 0.18 + this.flash * 0.4;
    const fade = Math.max(0.001, 1 - show.won * 0.7);
    this.group.scale.set(1, fade, fade);
  }

  dispose() {
    this.eye.dispose();
    empty(this.group);
  }
}

/** The Hedge: leaves of dark paper all the way up the wall, and two slow eyes in them. */
class Hedge implements Thing {
  readonly group = new THREE.Group();
  private readonly eyes = [new Eye(0.42), new Eye(0.42)];
  private readonly leaves: THREE.InstancedMesh;
  private readonly spots: { x: number; y: number; z: number; r: number; s: number }[];

  constructor(show: Show) {
    const x = Math.max(...show.stage.gates.map((g) => g.from[0]));
    const leaf = new THREE.Shape();
    leaf.moveTo(0, 0);
    leaf.quadraticCurveTo(0.34, 0.22, 0, 0.95);
    leaf.quadraticCurveTo(-0.34, 0.22, 0, 0);
    const material = new THREE.MeshStandardMaterial({
      color: "#6d8550",
      roughness: 0.85,
      side: THREE.DoubleSide,
      emissive: INK.rose,
      emissiveIntensity: 0.01,
    });
    const holes = show.stage.gates.map((g) => g.from[1]);
    this.spots = [];
    let seed = 5;
    const random = () => {
      seed = (seed * 16807) % 2147483647;
      return seed / 2147483647;
    };
    for (let i = 0; i < 190; i++) {
      const y = 0.6 + random() * 10.6;
      const side = random() < 0.5 ? -1 : 1;
      if (holes.some((h) => Math.abs(h - y) < 0.62)) continue;
      this.spots.push({
        x: x + side * (0.2 + random() * 0.32),
        y,
        z: (random() - 0.5) * 0.75,
        r: side * -(0.7 + random() * 1.1),
        s: 0.5 + random() * 0.55,
      });
    }
    this.leaves = new THREE.InstancedMesh(
      new THREE.ShapeGeometry(leaf, 5),
      material,
      this.spots.length,
    );
    this.leaves.castShadow = true;
    this.group.add(this.leaves);
    this.eyes.forEach((eye, i) => {
      eye.group.position.set(x - 0.62 + i * 1.24, 8.6, 0.5);
      this.group.add(eye.group);
    });
  }

  private readonly m = new THREE.Matrix4();
  private readonly q = new THREE.Quaternion();
  private readonly v = new THREE.Vector3();
  private readonly s = new THREE.Vector3();
  private readonly e = new THREE.Euler();

  update(show: Show) {
    const breath = show.time * 1.1;
    const line = show.spark;
    this.spots.forEach((p, i) => {
      const y = show.state.at[1];
      // On a line only what is level with him is left of it.
      const seen = 1 - line * (Math.abs(p.y - y) > 0.6 ? 1 : 0);
      this.e.set(0, 0, p.r + Math.sin(breath + i) * 0.07);
      this.m.compose(
        this.v.set(p.x, p.y, p.z),
        this.q.setFromEuler(this.e),
        this.s.setScalar(Math.max(0.001, p.s * seen)),
      );
      this.leaves.setMatrixAt(i, this.m);
    });
    this.leaves.instanceMatrix.needsUpdate = true;
    this.eyes.forEach((eye, i) => {
      const dx = (show.at.x - eye.group.position.x) / 12;
      const dy = (show.at.y - eye.group.position.y) / 9;
      const lid = Math.sin(show.time * 0.5 + i * 0.12) > 0.985 ? 0.05 : 0.7;
      eye.look(lid, THREE.MathUtils.clamp(dx, -1, 1), THREE.MathUtils.clamp(dy, -1, 1));
      eye.group.visible = line < 0.6;
    });
  }

  dispose() {
    for (const eye of this.eyes) eye.dispose();
    empty(this.group);
    this.leaves.dispose();
  }
}

/** The Locksmith: a hooded thing with a keyhole for a face, always holding the key. */
class Locksmith implements Thing {
  readonly group = new THREE.Group();
  private readonly body = new THREE.Group();
  private readonly flesh: THREE.MeshStandardMaterial;
  private readonly hole: THREE.MeshBasicMaterial;

  constructor() {
    this.flesh = new THREE.MeshStandardMaterial({
      color: "#5b5650",
      roughness: 0.75,
      transparent: true,
    });
    const cloak = sculpt(
      melt(
        0.3,
        limb([0, -1.2, 0], [0, 0.4, 0], 0.62, 0.36),
        orb(0, 0.62, 0.02, 0.46, 0.5, 0.42),
        limb([0.3, 0.1, 0.1], [0.72, 0.16, 0.46], 0.17, 0.1),
      ),
      [-1, -2, -0.9],
      [1.1, 1.4, 0.9],
      0.07,
    );
    const mesh = new THREE.Mesh(cloak, this.flesh);
    mesh.castShadow = true;
    this.hole = glow(INK.amber, 1.3);
    const top = new THREE.Mesh(new THREE.SphereGeometry(0.12, 16, 12), this.hole);
    top.position.set(0, 0.68, 0.4);
    const slot = new THREE.Mesh(new THREE.CylinderGeometry(0.04, 0.09, 0.26, 12), this.hole);
    slot.position.set(0, 0.5, 0.42);
    this.body.add(mesh, top, slot);
    this.group.add(this.body);
  }

  update(show: Show, dt: number) {
    const key = show.stage.keys[0];
    const p = keyAt(key, show.state.beat);
    const got = show.state.keys & 1;
    const gone = got ? 1 : 0;
    // It stands on the wall over the slit it is guarding, leaning down.
    this.body.position.x = ease(this.body.position.x || p[0], p[0] + 1, 5, dt);
    this.body.position.z = ease(this.body.position.z || p[2], p[2], 5, dt);
    this.body.position.y = 6.2 + Math.abs(Math.sin(show.time * 1.4)) * 0.12;
    this.body.rotation.set(got ? 0.3 : 0.12, show.angle + 0.2 + Math.sin(show.time * 0.8) * 0.2, 0);
    const slice = show.inSlice([p[0], show.state.at[1], p[2], p[3]]) || show.dim >= 3 ? 1 : 0;
    this.flesh.opacity = ease(this.flesh.opacity, slice * (1 - gone * 0.6), 8, dt);
    this.hole.opacity = this.flesh.opacity;
    this.body.visible = this.flesh.opacity > 0.02;
  }

  dispose() {
    empty(this.group);
  }
}

export function guardianFor(show: Show): Thing | null {
  if (show.level.id === "blinker") return new LineGuardian(false, show);
  if (show.level.id === "keeper") return new LineGuardian(true, show);
  if (show.level.id === "hedge") return new Hedge(show);
  if (show.level.id === "locksmith") return new Locksmith();
  return null;
}

/** The line itself in 1D, and in 3D and 4D the sheet he would be left with if he went flat. */
export class Guides implements Thing {
  readonly group = new THREE.Group();
  private readonly line: THREE.Mesh<THREE.CylinderGeometry, THREE.ShaderMaterial>;
  private readonly sheet: THREE.Mesh<THREE.PlaneGeometry, THREE.ShaderMaterial>;
  private readonly size: Point;

  constructor(show: Show) {
    this.size = show.room.size;
    const long = Math.max(this.size[0], this.size[2]) + 24;
    this.line = new THREE.Mesh(
      new THREE.CylinderGeometry(0.035, 0.035, long, 8, 1),
      new THREE.ShaderMaterial({
        transparent: true,
        depthWrite: false,
        blending: THREE.AdditiveBlending,
        uniforms: {
          uAt: { value: new THREE.Vector3() },
          uFade: { value: 1 },
          uMin: { value: 0 },
          uMax: { value: 1 },
          uAxis: { value: 0 },
        },
        vertexShader: `varying vec3 vAt; void main(){ vec4 w = modelMatrix * vec4(position, 1.0); vAt = w.xyz; gl_Position = projectionMatrix * viewMatrix * w; }`,
        fragmentShader: `varying vec3 vAt; uniform vec3 uAt; uniform float uFade; uniform float uMin; uniform float uMax; uniform float uAxis;
          void main(){ float d = distance(vAt, uAt); float p = mix(vAt.x, vAt.z, uAxis); float out_ = max(0.0, max(uMin - p, p - uMax));
            float near = 1.0 / (1.0 + d * d * 0.03);
            vec3 c = mix(vec3(0.75, 0.72, 0.64), vec3(1.0, 0.6, 0.28), near) * (0.22 + near * 1.0);
            float tick = 0.75 + 0.25 * step(0.08, abs(fract(p) - 0.5));
            gl_FragColor = vec4(c * tick, uFade * exp(-out_ * 0.45));
            #include <colorspace_fragment>
          }`,
      }),
    );
    this.sheet = new THREE.Mesh(
      new THREE.PlaneGeometry(1, 1),
      new THREE.ShaderMaterial({
        transparent: true,
        depthWrite: false,
        side: THREE.DoubleSide,
        uniforms: {
          uFade: { value: 0 },
          uSize: { value: new THREE.Vector2(1, 1) },
          uClock: uniforms.clock,
        },
        vertexShader: `varying vec2 vUv; void main(){ vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }`,
        fragmentShader: `varying vec2 vUv; uniform float uFade; uniform vec2 uSize; uniform float uClock;
          void main(){ vec2 p = vUv * uSize; vec2 e = min(p, uSize - p); float edge = min(e.x, e.y);
            float along = e.x < e.y ? p.y : p.x;
            float dash = step(0.45, fract(along * 0.9 - uClock * 0.12));
            float a = (1.0 - smoothstep(0.02, 0.07, edge)) * dash * 0.6 + 0.025;
            gl_FragColor = vec4(vec3(0.95, 0.93, 0.85), a * uFade);
            #include <colorspace_fragment>
          }`,
      }),
    );
    this.sheet.renderOrder = 1;
    this.group.add(this.line, this.sheet);
  }

  update(show: Show, dt: number) {
    const axis = lineAxis(show.state.turn);
    const { size } = this;
    const lineFade = this.line.material.uniforms.uFade;
    lineFade.value = ease(lineFade.value, show.dim === 1 ? 1 : 0, 8, dt);
    this.line.visible = lineFade.value > 0.02;
    this.line.position.copy(show.at);
    this.line.position[axis ? "z" : "x"] = size[axis] / 2;
    this.line.rotation.set(axis ? Math.PI / 2 : 0, 0, axis ? 0 : Math.PI / 2);
    this.line.material.uniforms.uAt.value.copy(show.at);
    this.line.material.uniforms.uMin.value = -0.5;
    this.line.material.uniforms.uMax.value = size[axis] - 0.5;
    this.line.material.uniforms.uAxis.value = axis ? 1 : 0;

    const fade = this.sheet.material.uniforms.uFade;
    const flatAllowed = show.room.dims.includes(2);
    fade.value = ease(fade.value, show.dim >= 3 && flatAllowed ? 1 : 0, 6, dt);
    this.sheet.visible = fade.value > 0.02;
    const angle = show.angle;
    const wide = size[axis];
    this.sheet.scale.set(wide, size[1] - 1, 1);
    (this.sheet.material.uniforms.uSize.value as THREE.Vector2).set(wide, size[1] - 1);
    this.sheet.position.copy(show.at);
    this.sheet.position[axis ? "z" : "x"] = (size[axis] - 1) / 2;
    this.sheet.position.y = size[1] / 2;
    this.sheet.rotation.y = angle;
  }

  dispose() {
    empty(this.group);
  }
}

/** A burst of light when something happens. */
export class Sparks implements Thing {
  readonly group: THREE.Points<THREE.BufferGeometry, THREE.ShaderMaterial>;
  private readonly count = 220;
  private readonly speed = new Float32Array(this.count * 3);
  private readonly life = new Float32Array(this.count);
  private next = 0;

  constructor() {
    const geometry = new THREE.BufferGeometry();
    geometry.setAttribute(
      "position",
      new THREE.BufferAttribute(new Float32Array(this.count * 3), 3),
    );
    geometry.setAttribute("color", new THREE.BufferAttribute(new Float32Array(this.count * 3), 3));
    geometry.setAttribute("life", new THREE.BufferAttribute(this.life, 1));
    this.group = new THREE.Points(
      geometry,
      new THREE.ShaderMaterial({
        transparent: true,
        depthWrite: false,
        blending: THREE.AdditiveBlending,
        vertexShader: `attribute vec3 color; attribute float life; varying vec3 vC; varying float vL; void main(){ vC = color; vL = life; vec4 p = modelViewMatrix * vec4(position, 1.0); gl_PointSize = max(0.0, life) * 260.0 / -p.z; gl_Position = projectionMatrix * p; }`,
        fragmentShader: `varying vec3 vC; varying float vL; void main(){ if (vL <= 0.0) discard; float d = length(gl_PointCoord - 0.5) * 2.0; float a = pow(max(0.0, 1.0 - d), 2.0); gl_FragColor = vec4(vC, a * min(1.0, vL * 2.0)); }`,
      }),
    );
    this.group.frustumCulled = false;
  }

  burst(at: THREE.Vector3, color: string, many: number, power: number, flat: number) {
    const c = new THREE.Color(color);
    const { position, color: tint } = this.group.geometry.attributes;
    for (let n = 0; n < many; n++) {
      const i = this.next;
      this.next = (this.next + 1) % this.count;
      const u = Math.random() * 2 - 1;
      const a = Math.random() * Math.PI * 2;
      const r = Math.sqrt(1 - u * u);
      const v = power * (0.35 + Math.random() * 0.75);
      this.speed.set([Math.cos(a) * r * v, u * v, Math.sin(a) * r * v * (1 - flat)], i * 3);
      this.life[i] = 0.55 + Math.random() * 0.65;
      position.setXYZ(i, at.x, at.y, at.z);
      tint.setXYZ(i, c.r, c.g, c.b);
    }
    tint.needsUpdate = true;
  }

  update(_show: Show, dt: number) {
    const { position, life } = this.group.geometry.attributes;
    const drag = Math.exp(-2.6 * dt);
    for (let i = 0; i < this.count; i++) {
      if (this.life[i] <= 0) continue;
      this.life[i] -= dt;
      for (let k = 0; k < 3; k++) {
        this.speed[i * 3 + k] *= drag;
        (position.array as Float32Array)[i * 3 + k] += this.speed[i * 3 + k] * dt;
      }
    }
    position.needsUpdate = true;
    life.needsUpdate = true;
  }

  dispose() {
    this.group.geometry.dispose();
    this.group.material.dispose();
  }
}
