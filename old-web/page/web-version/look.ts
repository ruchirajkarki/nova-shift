/**
 * How Nova Shift looks, the same in every site theme: warm black space, pale stone, smoked
 * glass, and one warm living light. Colour always means something: ember is Nova, mint is
 * the way out, amber is keys, rose is a guardian's light, chalk is what you can't touch yet.
 */

import type { World } from "@khelghar/nova-shift";
import * as THREE from "three";

export const INK = {
  space: "#0b0c0a",
  stone: "#cfc8b8",
  glass: "#8f9c92",
  guardian: "#4a3a3c",
  ember: "#ff7a2f",
  emberDeep: "#b8431a",
  glow: "#ffb46b",
  eye: "#fff1d6",
  mint: "#a9ecc9",
  amber: "#f0b545",
  rose: "#f0647c",
  chalk: "#e9e6da",
} as const;

/** The haze behind each world: [low, high, stars]. */
export const HAZE: Record<World, readonly [string, string, number]> = {
  1: ["#0b0a08", "#2a2318", 0.4],
  2: ["#10150d", "#39452c", 0.5],
  3: ["#0c1512", "#284c3f", 0.8],
  4: ["#16120c", "#584830", 1],
};

export type Level = "low" | "medium" | "high";
export interface Quality {
  ratio: number;
  shadow: number;
  bloom: boolean;
  /** Edge smoothing while the glow is on. */
  samples: number;
  dust: number;
  /** Shadows thrown by Nova's own light. */
  lamp: boolean;
}
export const QUALITY: Record<Level, Quality> = {
  low: { ratio: 1.25, shadow: 512, bloom: false, samples: 0, dust: 90, lamp: false },
  medium: { ratio: 1.75, shadow: 1024, bloom: true, samples: 2, dust: 200, lamp: false },
  high: { ratio: 2, shadow: 2048, bloom: true, samples: 4, dust: 340, lamp: true },
};

export function guessLevel(): Level {
  const phone = matchMedia("(pointer: coarse)").matches;
  const memory = (navigator as Navigator & { deviceMemory?: number }).deviceMemory ?? 4;
  const cores = navigator.hardwareConcurrency ?? 4;
  if (memory <= 2 || cores <= 3) return "low";
  if (phone) return "medium";
  return memory >= 8 && cores >= 6 ? "high" : "medium";
}

/** Shared by every material: how much of the colour time has let go of. */
export const uniforms = { hush: { value: 0 }, clock: { value: 0 } };

const NOISE = /* glsl */ `
float nsHash(vec3 p){ p = fract(p*0.3183099+0.1); p *= 17.0; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float nsNoise(vec3 x){ vec3 i=floor(x), f=fract(x); f=f*f*(3.0-2.0*f);
  return mix(mix(mix(nsHash(i),nsHash(i+vec3(1,0,0)),f.x),mix(nsHash(i+vec3(0,1,0)),nsHash(i+vec3(1,1,0)),f.x),f.y),
             mix(mix(nsHash(i+vec3(0,0,1)),nsHash(i+vec3(1,0,1)),f.x),mix(nsHash(i+vec3(0,1,1)),nsHash(i+vec3(1,1,1)),f.x),f.y),f.z); }
float nsFbm(vec3 p){ return nsNoise(p)*0.55+nsNoise(p*2.1)*0.28+nsNoise(p*4.3)*0.17; }
`;

/** Pale stone: a faint engraved grid to count steps by, and a grain that is never flat. */
export function stoneMaterial(color: string = INK.stone) {
  const material = new THREE.MeshStandardMaterial({
    color,
    roughness: 0.82,
    metalness: 0,
    envMapIntensity: 0.55,
  });
  material.onBeforeCompile = (shader) => {
    shader.uniforms.uHush = uniforms.hush;
    shader.vertexShader = shader.vertexShader
      .replace("#include <common>", "#include <common>\nvarying vec3 vAt;\nvarying vec3 vWn;")
      .replace(
        "#include <worldpos_vertex>",
        "#include <worldpos_vertex>\nvAt = (modelMatrix * vec4(transformed, 1.0)).xyz;\nvWn = normalize(mat3(modelMatrix) * objectNormal);",
      );
    shader.fragmentShader = shader.fragmentShader
      .replace(
        "#include <common>",
        `#include <common>\nvarying vec3 vAt;\nvarying vec3 vWn;\nuniform float uHush;\n${NOISE}`,
      )
      .replace(
        "#include <color_fragment>",
        `#include <color_fragment>
        vec3 n = abs(vWn);
        float grain = nsFbm(vAt * vec3(1.3, 2.1, 1.3)) ;
        float fine = nsNoise(vAt * 21.0);
        diffuseColor.rgb *= 0.76 + 0.34 * grain + 0.07 * (fine - 0.5);
        vec2 g = n.y > 0.6 ? vAt.xz : (n.x > 0.6 ? vAt.zy : vAt.xy);
        vec2 q = abs(fract(g) - 0.5);
        vec2 aw = fwidth(g);
        vec2 l = smoothstep(vec2(0.5) - aw * 0.9 - 0.006, vec2(0.5), q);
        float soft = 1.0 - smoothstep(0.12, 0.5, max(aw.x, aw.y));
        diffuseColor.rgb *= 1.0 - 0.2 * max(l.x, l.y) * soft;
        // The bevel is the only place a face leans: it catches a thin line of light.
        float lean = 1.0 - max(n.x, max(n.y, n.z));
        diffuseColor.rgb *= 1.0 + smoothstep(0.02, 0.2, lean) * 1.1;`,
      )
      .replace(
        "#include <dithering_fragment>",
        `#include <dithering_fragment>
        float grey = dot(gl_FragColor.rgb, vec3(0.3, 0.55, 0.15));
        gl_FragColor.rgb = mix(gl_FragColor.rgb, vec3(grey) * vec3(0.86, 0.95, 0.98), uHush * 0.75);`,
      );
  };
  return material;
}

/** Smoked glass: dark in the middle, bright where it turns away from you. */
export function glassMaterial(color: string = INK.glass, body = 0.3) {
  const material = new THREE.MeshStandardMaterial({
    color,
    roughness: 0.16,
    metalness: 0.1,
    transparent: true,
    opacity: body,
    envMapIntensity: 1.5,
    depthWrite: false,
  });
  material.onBeforeCompile = (shader) => {
    shader.fragmentShader = shader.fragmentShader.replace(
      "#include <opaque_fragment>",
      `float rim = pow(1.0 - abs(dot(normalize(vViewPosition), normal)), 2.4);
      outgoingLight += diffuseColor.rgb * rim * 0.5;
      diffuseColor.a *= mix(0.9, 2.5, rim);
      diffuseColor.a = min(diffuseColor.a, 0.9);
      #include <opaque_fragment>`,
    );
  };
  return material;
}

/** Light with no surface: glows, halos and sparks. */
let halo: THREE.Texture | null = null;
export function haloTexture() {
  if (halo) return halo;
  const size = 128;
  const canvas = document.createElement("canvas");
  canvas.width = canvas.height = size;
  const g = canvas.getContext("2d");
  if (g) {
    const image = g.createImageData(size, size);
    for (let y = 0; y < size; y++)
      for (let x = 0; x < size; x++) {
        const r = Math.min(1, Math.hypot(x - 63.5, y - 63.5) / 63.5);
        const v = (1 - r) ** 2.6 * 0.75 + Math.max(0, 1 - r * 4.5) ** 1.5 * 0.5;
        image.data.set([255, 255, 255, Math.min(255, v * 255)], (y * size + x) * 4);
      }
    g.putImageData(image, 0, 0);
  }
  halo = new THREE.CanvasTexture(canvas);
  return halo;
}

export function haloMaterial(color: string, opacity = 1) {
  return new THREE.SpriteMaterial({
    map: haloTexture(),
    color,
    opacity,
    transparent: true,
    depthWrite: false,
    blending: THREE.AdditiveBlending,
  });
}

export const skyShader = {
  vertexShader: /* glsl */ `varying vec3 vDir; void main(){ vDir = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }`,
  fragmentShader: /* glsl */ `
  varying vec3 vDir; uniform vec3 uLow; uniform vec3 uHigh; uniform float uStars; uniform float uClock;
  ${NOISE}
  void main(){
    vec3 d = normalize(vDir);
    float t = uClock * 0.006;
    float a = nsFbm(d * 2.2 + vec3(t, 0.0, -t));
    float b = nsFbm(d * 4.6 + a * 1.8 - vec3(0.0, t, 0.0));
    float veil = smoothstep(0.38, 0.86, a * 0.6 + b * 0.55);
    vec3 c = mix(uLow, uHigh, veil * (0.55 + 0.45 * smoothstep(-0.6, 0.7, d.y)));
    vec3 s = d * 460.0; vec3 i = floor(s); float h = nsHash(i);
    float star = step(0.9965, h) * smoothstep(0.5, 0.05, length(fract(s) - 0.5) * 1.5);
    c += star * uStars * vec3(0.9, 0.87, 0.78) * (0.25 + 1.1 * fract(h * 91.7)) * (1.0 - veil * 0.7);
    gl_FragColor = vec4(c, 1.0);
    #include <tonemapping_fragment>
    #include <colorspace_fragment>
  }`,
};

/** A dim studio for the glass and stone to reflect: one long soft light and two small ones. */
export function studio(renderer: THREE.WebGLRenderer) {
  const scene = new THREE.Scene();
  const wall = new THREE.Mesh(
    new THREE.SphereGeometry(20, 24, 16),
    new THREE.MeshBasicMaterial({ color: "#161a16", side: THREE.BackSide }),
  );
  scene.add(wall);
  const lamp = (
    color: string,
    power: number,
    w: number,
    h: number,
    at: [number, number, number],
  ) => {
    const mesh = new THREE.Mesh(
      new THREE.PlaneGeometry(w, h),
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(color).multiplyScalar(power),
        side: THREE.DoubleSide,
      }),
    );
    mesh.position.set(...at);
    mesh.lookAt(0, 0, 0);
    scene.add(mesh);
  };
  lamp("#dfe8dc", 7, 14, 3, [0, 13, 4]);
  lamp("#c9d6cc", 3, 3, 10, [-14, 3, 3]);
  lamp("#ffcf9c", 2.2, 3, 5, [13, 1, 6]);
  const maker = new THREE.PMREMGenerator(renderer);
  const target = maker.fromScene(scene, 0.03);
  maker.dispose();
  scene.traverse((o) => {
    if (o instanceof THREE.Mesh) {
      o.geometry.dispose();
      (o.material as THREE.Material).dispose();
    }
  });
  return target;
}
