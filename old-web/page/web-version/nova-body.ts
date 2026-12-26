/**
 * Nova: one creature in four bodies. An ember glow in his chest, two bright eyes and a
 * wisp of light that trails behind him. On the Line only the glow is left, and it blinks.
 */

import { bearings, lineAxis, reach } from "@khelghar/nova-shift";
import * as THREE from "three";
import { haloMaterial, haloTexture, INK, type Quality, uniforms } from "./look";
import { ball, limb, melt, sculpt } from "./shapes";
import { ease, type Show } from "./show";

const WISP = 14;

function bodyGeometry() {
  const field = melt(
    0.34,
    ball(0, -0.62, 0, 0.56, 0.62, 0.52),
    ball(0, 0.22, 0.02, 0.74, 0.68, 0.68),
    // Two soft horns of flame, one a little longer: he is never quite the same on both sides.
    limb([0.34, 0.66, -0.04], [0.52, 1.2, -0.2], 0.24, 0.05),
    limb([-0.32, 0.66, -0.04], [-0.42, 1.32, -0.26], 0.24, 0.05),
    limb([0.46, -0.44, 0.1], [0.74, -0.72, 0.24], 0.16, 0.11),
    limb([-0.46, -0.44, 0.1], [-0.74, -0.72, 0.24], 0.16, 0.11),
  );
  return sculpt(field, [-1.1, -1.4, -1], [1.1, 1.5, 1], 0.055);
}

/** Ember skin: lit from inside at the chest, brighter where it turns away. */
function skin() {
  const material = new THREE.MeshStandardMaterial({
    color: INK.emberDeep,
    roughness: 0.55,
    envMapIntensity: 0.5,
  });
  material.onBeforeCompile = (shader) => {
    shader.uniforms.uClock = uniforms.clock;
    shader.vertexShader = shader.vertexShader
      .replace("#include <common>", "#include <common>\nvarying vec3 vBody;")
      .replace("#include <begin_vertex>", "#include <begin_vertex>\nvBody = position;");
    shader.fragmentShader = shader.fragmentShader
      .replace("#include <common>", "#include <common>\nvarying vec3 vBody;\nuniform float uClock;")
      .replace(
        "#include <emissivemap_fragment>",
        `#include <emissivemap_fragment>
        float breath = 0.88 + 0.12 * sin(uClock * 2.1);
        float chest = exp(-dot((vBody - vec3(0.0, -0.55, 0.42)) * vec3(1.5, 1.35, 1.0), (vBody - vec3(0.0, -0.55, 0.42)) * vec3(1.5, 1.35, 1.0)) * 2.6);
        float tips = smoothstep(0.75, 1.35, vBody.y);
        float edge = pow(1.0 - abs(dot(normalize(vViewPosition), normal)), 2.2);
        totalEmissiveRadiance += vec3(1.0, 0.46, 0.13) * (0.05 + chest * 1.5 * breath + tips * 0.55 + edge * 0.32);
        totalEmissiveRadiance += vec3(1.0, 0.83, 0.52) * chest * chest * 0.8 * breath;`,
      );
  };
  return material;
}

export class NovaBody {
  readonly group = new THREE.Group();
  readonly lamp = new THREE.PointLight(INK.glow, 26, 26, 1.7);
  private readonly press = new THREE.Group();
  private readonly turner = new THREE.Group();
  private readonly figure = new THREE.Group();
  private readonly face = new THREE.Group();
  private readonly feet: THREE.Mesh[] = [];
  private readonly eyes: THREE.Mesh[] = [];
  private readonly twins: THREE.Mesh[] = [];
  private readonly spark = new THREE.Group();
  private readonly halo = new THREE.Sprite(haloMaterial(INK.ember, 0.5));
  private readonly wisp: THREE.Mesh<THREE.BufferGeometry, THREE.ShaderMaterial>;
  private readonly tail = Array.from({ length: WISP }, () => new THREE.Vector3());
  private readonly outline: THREE.LineSegments<THREE.EdgesGeometry, THREE.LineBasicMaterial>;
  private readonly trash: { dispose: () => void }[] = [];
  private readonly size = new THREE.Vector3(3, 3, 3);
  private blink = 2;
  private started = false;

  constructor(quality: Quality) {
    const geometry = bodyGeometry();
    const flesh = skin();
    const body = new THREE.Mesh(geometry, flesh);
    body.castShadow = true;
    this.figure.add(body);
    const sole = new THREE.SphereGeometry(1, 20, 14);
    for (const side of [-1, 1]) {
      const foot = new THREE.Mesh(sole, flesh);
      foot.scale.set(0.23, 0.15, 0.3);
      foot.position.set(side * 0.27, -1.33, 0.08);
      foot.castShadow = true;
      this.feet.push(foot);
      this.figure.add(foot);
    }
    const bright = new THREE.MeshBasicMaterial({
      color: new THREE.Color(INK.eye).multiplyScalar(1.05),
    });
    const socket = new THREE.MeshStandardMaterial({
      color: "#1c0a04",
      roughness: 0.6,
      envMapIntensity: 0.2,
    });
    for (const side of [-1, 1]) {
      const eye = new THREE.Group();
      const rim = new THREE.Mesh(sole, socket);
      rim.scale.set(0.19, 0.25, 0.08);
      const light = new THREE.Mesh(sole, bright);
      light.scale.set(0.125, 0.185, 0.1);
      light.position.z = 0.02;
      eye.add(rim, light);
      eye.position.set(side * 0.29, 0.26, 0.61);
      eye.rotation.y = side * 0.34;
      this.eyes.push(light);
      this.face.add(eye);
    }
    this.figure.add(this.face);

    // The shimmer: the parts of him in the next layers.
    const ghost = new THREE.ShaderMaterial({
      transparent: true,
      depthWrite: false,
      blending: THREE.AdditiveBlending,
      uniforms: { uFade: { value: 0 }, uClock: uniforms.clock },
      vertexShader: /* glsl */ `varying vec3 vN; varying vec3 vV; varying float vY;
        void main(){ vec4 p = modelViewMatrix * vec4(position, 1.0); vN = normalize(normalMatrix * normal); vV = normalize(-p.xyz); vY = position.y; gl_Position = projectionMatrix * p; }`,
      fragmentShader: /* glsl */ `varying vec3 vN; varying vec3 vV; varying float vY; uniform float uFade; uniform float uClock;
        void main(){ float rim = pow(1.0 - abs(dot(vN, vV)), 1.6); float band = 0.65 + 0.35 * sin(vY * 9.0 - uClock * 2.6);
          gl_FragColor = vec4(vec3(1.0, 0.62, 0.3) * rim * band, uFade * 0.75); 
          #include <colorspace_fragment>
        }`,
    });
    for (let i = 0; i < 2; i++) {
      const twin = new THREE.Mesh(geometry, ghost);
      twin.renderOrder = 4;
      this.twins.push(twin);
      this.turner.add(twin);
    }
    this.turner.add(this.figure);
    this.press.add(this.turner);

    // On the Line: a bead of light, as long as he really is there.
    const bead = new THREE.Mesh(
      new THREE.CapsuleGeometry(0.17, 2.3, 8, 20),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(INK.ember).multiplyScalar(1.3),
        transparent: true,
        opacity: 0.5,
      }),
    );
    bead.rotation.z = Math.PI / 2;
    const heart = new THREE.Mesh(
      sole,
      new THREE.MeshBasicMaterial({ color: new THREE.Color("#ffd9a0").multiplyScalar(1.7) }),
    );
    heart.scale.setScalar(0.36);
    this.spark.add(bead, heart);

    this.halo.scale.setScalar(5.2);
    this.halo.renderOrder = 3;
    this.lamp.castShadow = quality.lamp;
    this.lamp.shadow.mapSize.setScalar(512);
    this.lamp.shadow.bias = -0.004;
    this.lamp.shadow.radius = 6;

    const box = new THREE.BoxGeometry(1, 1, 1);
    this.outline = new THREE.LineSegments(
      new THREE.EdgesGeometry(box),
      new THREE.LineBasicMaterial({
        color: INK.glow,
        transparent: true,
        opacity: 0.22,
        depthWrite: false,
      }),
    );
    box.dispose();

    const strip = new THREE.BufferGeometry();
    strip.setAttribute("position", new THREE.BufferAttribute(new Float32Array(WISP * 6), 3));
    strip.setAttribute(
      "along",
      new THREE.Float32BufferAttribute(
        Array.from({ length: WISP * 2 }, (_, i) => [Math.floor(i / 2) / (WISP - 1), i % 2]).flat(),
        2,
      ),
    );
    strip.setIndex(
      Array.from({ length: WISP - 1 }, (_, i) => {
        const p = i * 2;
        return [p, p + 1, p + 2, p + 1, p + 3, p + 2];
      }).flat(),
    );
    this.wisp = new THREE.Mesh(
      strip,
      new THREE.ShaderMaterial({
        transparent: true,
        depthWrite: false,
        side: THREE.DoubleSide,
        blending: THREE.AdditiveBlending,
        vertexShader: `attribute vec2 along; varying vec2 vAlong; void main(){ vAlong = along; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }`,
        fragmentShader: `varying vec2 vAlong; void main(){ float side = 1.0 - abs(vAlong.y * 2.0 - 1.0); float a = pow(1.0 - vAlong.x, 1.4) * smoothstep(0.0, 0.7, side);
          gl_FragColor = vec4(mix(vec3(1.0, 0.72, 0.36), vec3(1.0, 0.34, 0.1), vAlong.x) * a, a);
          #include <colorspace_fragment>
        }`,
      }),
    );
    this.wisp.frustumCulled = false;
    this.wisp.renderOrder = 3;
    this.group.add(this.press, this.spark, this.halo, this.lamp, this.outline);
    this.trash.push(
      geometry,
      flesh,
      sole,
      bright,
      socket,
      ghost,
      bead.geometry,
      bead.material,
      heart.material,
      this.halo.material,
      this.outline.geometry,
      this.outline.material,
      strip,
      this.wisp.material,
    );
    haloTexture();
  }

  /** The trail lives in the room, not on him. */
  get trail() {
    return this.wisp;
  }

  update(show: Show, dt: number, camera: THREE.Camera) {
    const { state, time } = show;
    this.group.position.copy(show.at);
    const body = 1 - show.spark;
    const depth = lineAxis(state.turn) === 0 ? "z" : "x";

    // Pressed flat along the axis he has lost.
    const paper = 1 - show.flat * 0.86;
    this.press.scale.set(depth === "x" ? paper : 1, 1, depth === "z" ? paper : 1);
    // Flat or not, both eyes should show: he turns a little towards us.
    const front = -((show.turn * Math.PI) / 2) * -1;
    const toUs = Math.atan2(Math.sin(front - show.yaw), Math.cos(front - show.yaw));
    const facing = show.yaw + toUs * (state.dim <= 2 ? 0.45 : 0.4);
    // Upside down he rolls over sideways, so his face stays towards us.
    const over = ((1 - show.upright) * Math.PI) / 2;
    this.press.rotation.set(depth === "x" ? over : 0, 0, depth === "z" ? over : 0);
    this.turner.rotation.y =
      show.upright >= 0 ? facing : depth === "z" ? -facing : Math.PI - facing;

    const hop = Math.sin(show.hop * Math.PI);
    const idle = Math.sin(time * 2.1);
    const sit = Math.min(1, Math.max(0, (show.sinceMove - 9) / 0.6));
    const squash = 1 + hop * 0.07 - (show.hop < 1 ? 0 : 0) + idle * 0.012 - sit * 0.1;
    this.figure.scale.set(
      (1 / Math.sqrt(squash)) * body,
      squash * body,
      (1 / Math.sqrt(squash)) * body,
    );
    this.figure.position.y = hop * 0.16 - sit * 0.12 + (body - 1) * 0.4;
    this.figure.rotation.x = hop * 0.16;
    this.figure.rotation.z = idle * 0.018;
    this.figure.visible = body > 0.03;
    this.feet.forEach((foot, i) => {
      const lift = show.hop < 1 && (i === 0) === show.hopLeft ? hop : 0;
      foot.position.y = -1.33 + lift * 0.2 + sit * 0.12;
      foot.position.z = 0.08 + lift * 0.16 + sit * 0.24;
    });

    this.blink -= dt;
    if (this.blink < -0.14) this.blink = 1.8 + Math.random() * 3.6;
    const lid = this.blink < 0 ? Math.max(0.08, Math.abs(this.blink + 0.07) / 0.07) : 1;
    for (const eye of this.eyes) eye.scale.y = 0.185 * lid * (1 - sit * 0.25);
    this.face.position.x = Math.sin(time * 0.6) * 0.02;

    const apart = show.twin * (state.thin ? 0.02 : 1);
    this.twins.forEach((twin, i) => {
      const side = i ? 1 : -1;
      twin.visible = show.twin > 0.03;
      twin.position.set(
        side * apart * (0.62 + 0.08 * Math.sin(time * 1.7 + i)),
        side * apart * 0.3 + this.figure.position.y,
        side * apart * -0.4,
      );
      twin.scale.setScalar(body * (1 + 0.03 * Math.sin(time * 2.3 + i * 2)));
      (twin.material as THREE.ShaderMaterial).uniforms.uFade.value = show.twin;
    });

    const { spark } = show;
    this.spark.visible = spark > 0.02;
    const pulse = lid * (1 + 0.05 * idle);
    this.spark.scale.set(spark * (1 + hop * 0.06), spark * pulse, spark * pulse);
    this.spark.rotation.y = depth === "z" ? 0 : Math.PI / 2;

    this.halo.position.y = body * -0.4;
    this.halo.material.opacity = 0.2 + spark * 0.34 + idle * 0.02;
    this.halo.scale.setScalar(4.6 + spark * 0.8 + show.won * 3);
    // His light is out in front of him while he is flat, so the page he walks on is lit.
    const { right, far } = bearings(state.turn);
    const out = (1 - (show.dim >= 3 ? 1 : 0)) * 1.7;
    this.lamp.position.set(
      far[0] === 0 ? -far[1] * out : 0,
      0.25,
      far[0] === 2 ? -far[1] * out : 0,
    );
    this.lamp.intensity = (11 + idle * 0.7 + show.won * 12) * (0.55 + 0.45 * body);

    const r = reach(show.dim, state.turn, state.thin);
    this.size.set(
      ease(this.size.x, r[0] * 2 + 1, 10, dt),
      ease(this.size.y, r[1] * 2 + 1, 10, dt),
      ease(this.size.z, r[2] * 2 + 1, 10, dt),
    );
    this.outline.scale.copy(this.size).subScalar(0.02);
    this.outline.position.copy(state.won ? show.at : this.group.position).sub(this.group.position);
    this.outline.material.opacity = state.won ? 0 : 0.2;

    this.drawWisp(show, dt, camera, right);
  }

  private drawWisp(show: Show, dt: number, camera: THREE.Camera, right: readonly [number, number]) {
    const head = this.tail[0];
    const back = Math.sin(show.yaw) * (right[0] === 0 ? 1 : 0);
    head.copy(show.at);
    head.y += (1 - show.spark) * 1.12 * show.upright;
    head.x -= back * 0.2 * (1 - show.spark);
    if (!this.started) {
      this.started = true;
      for (const p of this.tail) p.copy(head);
    }
    const out = this.wisp.geometry.attributes.position as THREE.BufferAttribute;
    const view = camera.position;
    const along = new THREE.Vector3();
    const side = new THREE.Vector3();
    for (let i = 1; i < WISP; i++) {
      const p = this.tail[i];
      const k = i / WISP;
      const speed = 26 - i * 1.2;
      const before = this.tail[i - 1];
      p.x = ease(p.x, before.x + Math.sin(show.time * 2.4 - i * 0.55) * 0.05 * k, speed, dt);
      p.y = ease(p.y, before.y + 0.085 * show.upright * (1 - show.spark * 0.6), speed, dt);
      p.z = ease(
        p.z,
        before.z + Math.cos(show.time * 1.9 - i * 0.5) * 0.035 * k * (1 - show.flat),
        speed,
        dt,
      );
    }
    for (let i = 0; i < WISP; i++) {
      const p = this.tail[i];
      along.copy(this.tail[Math.min(WISP - 1, i + 1)]).sub(this.tail[Math.max(0, i - 1)]);
      side.copy(view).sub(p).cross(along).normalize();
      if (!Number.isFinite(side.x)) side.set(1, 0, 0);
      const wide = 0.2 * (1 - i / WISP) ** 0.8 * (0.35 + 0.65 * Math.min(1, i / 2));
      out.setXYZ(i * 2, p.x + side.x * wide, p.y + side.y * wide, p.z + side.z * wide);
      out.setXYZ(i * 2 + 1, p.x - side.x * wide, p.y - side.y * wide, p.z - side.z * wide);
    }
    out.needsUpdate = true;
  }

  dispose() {
    for (const thing of this.trash) thing.dispose();
    this.lamp.dispose();
  }
}
