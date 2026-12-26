"use client";

/** The 3D picture of one room. React Three Fiber holds the canvas; the parts move themselves. */

import type { World } from "@khelghar/nova-shift";
import { Canvas, useFrame, useThree } from "@react-three/fiber";
import { useEffect, useMemo, useRef, useState } from "react";
import * as THREE from "three";
import { EffectComposer } from "three/examples/jsm/postprocessing/EffectComposer.js";
import { OutputPass } from "three/examples/jsm/postprocessing/OutputPass.js";
import { RenderPass } from "three/examples/jsm/postprocessing/RenderPass.js";
import { UnrealBloomPass } from "three/examples/jsm/postprocessing/UnrealBloomPass.js";
import { type Margin, Rig } from "./camera";
import { INK, type Quality, studio, uniforms } from "./look";
import { NovaBody } from "./nova-body";
import type { Show } from "./show";
import { Slabs } from "./slabs";
import { KEY_LIGHT, SKY_LIGHT, Space } from "./space";
import { Balls, Goal, Guides, guardianFor, Keys, Lights, Sparks, type Thing } from "./things";

export interface SceneProps {
  show: Show;
  world: World;
  /** Which room of the game this is, so its map piece has a shape of its own. */
  index: number;
  stage: number;
  quality: Quality;
  margin: Margin;
  /** Called with how long a picture takes, in seconds, every so often. */
  onPace?: (seconds: number) => void;
}

/** Pictures to time before saying anything, and the first ones to leave out. */
const COUNT = 45;
const SKIP = 40;

function useThing<T extends { dispose: () => void }>(make: () => T, deps: readonly unknown[]): T {
  // biome-ignore lint/correctness/useExhaustiveDependencies: the caller says what it depends on
  const thing = useMemo(make, deps);
  useEffect(() => () => thing.dispose(), [thing]);
  return thing;
}

function Contents({ show, world, index, stage, quality, margin, onPace }: SceneProps) {
  const { gl, scene, camera, size } = useThree();
  const ratio = useThree((s) => s.viewport.dpr);
  const pace = useRef({ skip: SKIP, count: 0, spent: 0 });
  const rig = useMemo(() => {
    const made = new Rig();
    // A new room starts with the camera already in place.
    if (show) made.cut();
    return made;
  }, [show]);
  rig.margin = margin;

  const nova = useThing(() => new NovaBody(quality), [quality]);
  const space = useThing(
    () => new Space(world, quality.dust, show.room.size),
    [world, quality, show],
  );
  const slabs = useThing(() => new Slabs(show.stage, show), [show, stage]);
  const sparks = useThing(() => new Sparks(), [show]);
  const things = useThing(() => {
    const { stage: s } = show;
    const all: Thing[] = [
      new Goal(s, index, show.level.id === "keeper"),
      new Keys(s),
      new Lights(s),
      new Balls(s),
      new Guides(show),
    ];
    const group = new THREE.Group();
    for (const thing of all) group.add(thing.group);
    return {
      group,
      update: (dt: number) => {
        for (const thing of all) thing.update(show, dt);
      },
      dispose: () => {
        for (const thing of all) thing.dispose();
      },
    };
  }, [show, stage, index]);
  const guardian = useThing(() => {
    const made = guardianFor(show);
    return { made, dispose: () => made?.dispose() };
  }, [show]);

  useEffect(() => {
    const target = studio(gl);
    scene.environment = target.texture;
    scene.environmentIntensity = 0.5;
    return () => {
      scene.environment = null;
      target.dispose();
    };
  }, [gl, scene]);

  useEffect(
    () =>
      show.on((what, at) => {
        const flat = show.dim <= 2 ? 0.8 : 0;
        if (what === "hit") sparks.burst(at, INK.rose, 60, 7, flat);
        else if (what === "key") sparks.burst(at, INK.amber, 34, 4, flat);
        else if (what === "goal") sparks.burst(at, INK.mint, 90, 6, flat);
        else if (what === "stage") {
          const front = new THREE.Vector3(Math.max(show.at.x, 14), show.at.y, 0);
          sparks.burst(front, INK.eye, 80, 8, flat);
        } else if (what === "shift") sparks.burst(at, INK.glow, 36, 5, flat);
        else if (what === "power") sparks.burst(at, INK.chalk, 22, 3.4, flat);
        else if (what === "land")
          sparks.burst(at.clone().setY(at.y - 1.3 * show.upright), INK.stone, 14, 1.8, flat);
      }),
    [show, sparks],
  );

  const composer = useMemo(() => {
    if (!quality.bloom) return null;
    const target = new THREE.WebGLRenderTarget(1, 1, {
      type: THREE.HalfFloatType,
      samples: quality.samples,
    });
    const made = new EffectComposer(gl, target);
    made.addPass(new RenderPass(scene, camera));
    made.addPass(new UnrealBloomPass(new THREE.Vector2(256, 256), 0.42, 0.75, 0.82));
    made.addPass(new OutputPass());
    return made;
  }, [gl, scene, camera, quality]);
  useEffect(() => () => composer?.dispose(), [composer]);
  useEffect(() => {
    composer?.setPixelRatio(ratio);
    composer?.setSize(size.width, size.height);
  }, [composer, ratio, size]);
  // A new size or quality is slow at first, which says nothing.
  // biome-ignore lint/correctness/useExhaustiveDependencies: only when one of them changes
  useEffect(() => {
    pace.current = { skip: SKIP, count: 0, spent: 0 };
  }, [ratio, size, quality]);

  const lamp = useMemo(() => {
    const light = new THREE.DirectionalLight(KEY_LIGHT.color, KEY_LIGHT.power);
    light.castShadow = true;
    light.shadow.mapSize.setScalar(quality.shadow);
    light.shadow.bias = -0.0006;
    light.shadow.normalBias = 0.035;
    light.shadow.radius = 5;
    const [w, h, d] = show.room.size;
    const reach = Math.hypot(w, h, d) / 2 + 2;
    Object.assign(light.shadow.camera, {
      left: -reach,
      right: reach,
      top: reach,
      bottom: -reach,
      near: 1,
      far: reach * 4,
    });
    light.position.set(w / 2 - reach * 0.55, h / 2 + reach * 1.35, d / 2 + reach * 0.8);
    light.target.position.set(w / 2, h / 2, d / 2);
    return light;
  }, [quality, show]);
  useEffect(() => () => lamp.dispose(), [lamp]);

  useFrame((_, delta) => {
    const p = pace.current;
    if (p.skip > 0) p.skip--;
    // A long gap is a page that was away, not a slow one.
    else if (delta < 0.4) {
      p.spent += delta;
      if (++p.count === COUNT) {
        onPace?.(p.spent / COUNT);
        p.count = p.spent = 0;
      }
    }
    const dt = Math.min(delta, 0.05);
    show.tick(dt);
    uniforms.clock.value = show.time;
    uniforms.hush.value = show.hush;
    rig.update(show, dt, camera as THREE.PerspectiveCamera);
    nova.update(show, dt, camera);
    slabs.update(show, dt);
    things.update(dt);
    guardian.made?.update(show, dt);
    sparks.update(show, dt);
    space.update(show, dt, camera);
    // The far light dims on the Line, where nothing but the line is lit.
    lamp.intensity = KEY_LIGHT.power * (1 - 0.65 * show.spark);
    if (composer) composer.render(dt);
    else gl.render(scene, camera);
  }, 1);

  return (
    <>
      <hemisphereLight args={[SKY_LIGHT.up, SKY_LIGHT.down, SKY_LIGHT.power]} />
      <primitive object={lamp} />
      <primitive object={lamp.target} />
      <primitive object={space.group} />
      <primitive object={slabs.group} />
      <primitive object={things.group} />
      {guardian.made && <primitive object={guardian.made.group} />}
      <primitive object={nova.group} />
      <primitive object={nova.trail} />
      <primitive object={sparks.group} />
    </>
  );
}

/** Slower than this and the picture gets lighter: about 40 a second. */
const SLOW = 1 / 40;

export function RoomScene(
  props: SceneProps & {
    onReady: () => void;
    /** Drawing fewer pixels wasn't enough: this device needs a simpler picture. */
    onSlow?: () => void;
  },
) {
  const { quality, onReady, onSlow, ...rest } = props;
  const most = Math.min(devicePixelRatio, quality.ratio);
  const least = Math.min(1, most);
  const [share, setShare] = useState(1);
  const ratio = Math.max(least, most * share);
  const onPace = (seconds: number) => {
    if (!onSlow || seconds < SLOW) return;
    if (ratio > least) setShare(share * 0.8);
    else onSlow();
  };
  return (
    <Canvas
      shadows={{ type: THREE.PCFShadowMap }}
      dpr={ratio}
      camera={{ fov: 26, near: 1, far: 900 }}
      gl={{
        antialias: !quality.bloom,
        powerPreference: "high-performance",
        toneMapping: THREE.ACESFilmicToneMapping,
        toneMappingExposure: 1.18,
      }}
      onCreated={onReady}
      aria-hidden="true"
    >
      <Contents quality={quality} onPace={onPace} {...rest} />
    </Canvas>
  );
}
