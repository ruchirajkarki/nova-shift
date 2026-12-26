"use client";

import { isSave, newSave, type Result, record, type Save } from "@khelghar/nova-shift";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { useGameStage, useImmersiveStage } from "@/components/game-stage";
import { useTheme } from "@/components/theme/theme-provider";
import { clearSave, createSaver, loadSave } from "@/lib/game-save";
import { Comic, type SceneId, sceneBefore } from "./comic";
import { JourneyMap } from "./journey-map";
import { guessLevel, type Level, QUALITY } from "./look";
import { MainMenu, type Page } from "./main-menu";
import { HowPanel, SettingsPanel } from "./panels";
import { RoomPlay } from "./room-play";
import { isOpen, LEVELS, reached } from "./rooms";
import { CALM } from "./score";
import { readSettings, type Settings, writeSettings } from "./settings";
import { Sound } from "./sound";
import "./nova-shift.css";

const GAME = "nova-shift";

type Screen =
  | { at: "loading" }
  | { at: "menu" }
  | { at: "map" }
  | { at: "room"; index: number }
  /** A scene, and the room it leads to. Without one it goes back to the map. */
  | { at: "scene"; scene: SceneId; to: number | null };

/** The room to go on with: the last one if it isn't done, or else the first that isn't. */
function roomFor(save: Save) {
  const last = LEVELS.findIndex((l) => l.id === save.last);
  if (last >= 0 && !save.done[LEVELS[last].id] && isOpen(save, last)) return last;
  const next = reached(save);
  return next < LEVELS.length ? next : null;
}

export function NovaShiftGame() {
  const { full, enter: fill, exit } = useGameStage();
  const { soundOn, setSoundOn } = useTheme();
  const [save, setSave] = useState<Save>(newSave);
  const [screen, setScreen] = useState<Screen>({ at: "loading" });
  const [page, setPage] = useState<Page>("menu");
  const [settings, setSettings] = useState<Settings>(readSettings);
  const [guess] = useState<Level>(guessLevel);
  const [touch] = useState(() => matchMedia("(pointer: coarse)").matches);
  const saver = useRef<ReturnType<typeof createSaver<Save>> | null>(null);
  const signedIn = useRef(false);
  const latest = useRef(save);
  const box = useRef<HTMLElement>(null);
  const sound = useMemo(() => new Sound(), []);
  const level = settings.picture === "auto" ? (settings.found ?? guess) : settings.picture;
  const quality = QUALITY[level];
  // On a phone the game takes every pixel. Its own menus have the way out.
  useImmersiveStage(touch);

  // Development mounts everything twice, so what closes has to open again.
  useEffect(() => {
    sound.open();
    return () => sound.close();
  }, [sound]);
  useEffect(() => sound.setOn(soundOn), [sound, soundOn]);
  useEffect(() => sound.setLevels(settings.music, settings.effects), [sound, settings]);
  useEffect(() => {
    const hide = () => sound.setHidden(document.hidden);
    document.addEventListener("visibilitychange", hide);
    return () => document.removeEventListener("visibilitychange", hide);
  }, [sound]);

  const change = useCallback((some: Partial<Settings>) => {
    setSettings((old) => {
      const next = { ...old, ...some };
      writeSettings(next);
      return next;
    });
  }, []);
  /** The picture is too much for this device, even with fewer pixels. */
  const slow = useCallback(
    () => change({ found: level === "high" ? "medium" : "low" }),
    [change, level],
  );
  const onSlow = settings.picture === "auto" && level !== "low" ? slow : undefined;
  const switchSound = (on: boolean) => {
    setSoundOn(on);
    sound.setOn(on);
    if (on) sound.wake();
  };
  const switchFull = () => (full ? exit() : fill());

  useEffect(() => {
    let gone = false;
    void loadSave(GAME, isSave).then((found) => {
      if (gone) return;
      signedIn.current = found.signedIn;
      saver.current = createSaver<Save>(GAME, { signedIn: found.signedIn });
      const data = found.save?.data;
      if (data) {
        latest.current = data;
        setSave(data);
      }
      setScreen({ at: "menu" });
    });
    return () => {
      gone = true;
      saver.current?.dispose();
    };
  }, []);

  const keep = useCallback((next: Save) => {
    latest.current = next;
    setSave(next);
    saver.current?.save(next);
  }, []);

  /** Into a room, by way of the scene that leads to its world if he hasn't seen it. */
  const enter = useCallback(
    (index: number, from: number | null) => {
      const to = LEVELS[index];
      const scene = from === null ? null : sceneBefore(LEVELS[from].world, to.world);
      keep({ ...latest.current, last: to.id });
      if (scene && !latest.current.scenes.includes(scene))
        setScreen({ at: "scene", scene, to: index });
      else setScreen({ at: "room", index });
    },
    [keep],
  );

  const solved = useCallback(
    (index: number, result: Result) => keep(record(latest.current, LEVELS[index], result)),
    [keep],
  );

  const next = useCallback(
    (index: number) => {
      if (index + 1 < LEVELS.length) enter(index + 1, index);
      else setScreen({ at: "scene", scene: "end", to: null });
    },
    [enter],
  );

  /** On a phone a room needs the whole screen, or the stick ends up below the edge. */
  const roomy = () => {
    if (touch && !full) fill();
  };
  const play = () => {
    sound.play("up");
    roomy();
    const index = roomFor(latest.current);
    if (index === null) setScreen({ at: "map" });
    else enter(index, index ? index - 1 : null);
  };
  const forget = () => {
    saver.current?.dispose();
    void clearSave(GAME, signedIn.current).then(() => {
      saver.current = createSaver<Save>(GAME, { signedIn: signedIn.current });
    });
    latest.current = newSave();
    setSave(latest.current);
    setPage("menu");
  };
  const panel = (which: Exclude<Page, "menu">, back: () => void, inRoom: boolean) => {
    const goBack = () => {
      sound.play("tap");
      back();
    };
    return which === "how" ? (
      <HowPanel touch={touch} onBack={goBack} />
    ) : (
      <SettingsPanel
        settings={settings}
        soundOn={soundOn}
        picture={level}
        onChange={change}
        onSoundOn={switchSound}
        onTry={() => sound.play("up")}
        onForget={!inRoom && Object.keys(save.done).length ? forget : undefined}
        onBack={goBack}
      />
    );
  };

  // Out of full screen halfway through a room: at least bring all of it into view.
  const inRoom = screen.at === "room";
  useEffect(() => {
    if (touch && inRoom && !full) box.current?.scrollIntoView({ block: "center" });
  }, [touch, inRoom, full]);

  const quiet = screen.at === "map" || screen.at === "scene";
  useEffect(() => {
    // The menu has the whole tune, before the Line takes nearly all of it away.
    if (screen.at === "menu") return sound.feel({ ...CALM, dim: 3 });
    if (!quiet) return;
    const at = LEVELS[Math.min(reached(latest.current), LEVELS.length - 1)];
    sound.feel({
      dim:
        screen.at === "scene"
          ? ({ flat: 2, deep: 3, open: 4, end: 4 }[screen.scene] as 2 | 3 | 4)
          : at.world,
      held: false,
      flipped: false,
      turn: 0,
      thin: false,
      boss: false,
      soft: true,
    });
  }, [quiet, screen, sound]);

  return (
    <div className={full ? "flex min-h-0 flex-1 flex-col" : "space-y-4"}>
      <section
        ref={box}
        aria-label="Nova Shift"
        aria-describedby="nova-shift-keys"
        className={`ns-game relative overflow-hidden bg-[#0b0c0a] text-[#e9e6da] ${
          full ? "min-h-0 flex-1" : "h-[min(80dvh,50rem)] min-h-[min(34rem,94dvh)] rounded-md"
        }`}
      >
        {screen.at === "loading" && (
          <p className="absolute inset-0 grid place-items-center text-sm text-[#e9e6da]/70">
            Waking up…
          </p>
        )}
        {screen.at === "menu" && (
          <MainMenu
            save={save}
            quality={quality}
            room={roomFor(save)}
            soundOn={soundOn}
            full={full}
            onSlow={onSlow}
            onSound={() => switchSound(!soundOn)}
            onPlay={play}
            onRooms={() => {
              sound.play("tap");
              setScreen({ at: "map" });
            }}
            onFull={switchFull}
            page={page}
            onPage={(to) => {
              sound.play("tap");
              setPage(to);
            }}
            panel={page === "menu" ? null : panel(page, () => setPage("menu"), false)}
          />
        )}
        {screen.at === "room" && (
          <RoomPlay
            key={LEVELS[screen.index].id}
            index={screen.index}
            quality={quality}
            sound={sound}
            best={save.done[LEVELS[screen.index].id] ?? null}
            onSolved={solved}
            onNext={next}
            onMap={() => setScreen({ at: "map" })}
            onMenu={() => setScreen({ at: "menu" })}
            onFull={switchFull}
            buzz={settings.buzz}
            full={full}
            panel={(which, back) => panel(which, back, true)}
            onSlow={onSlow}
          />
        )}
        {screen.at === "map" && (
          <JourneyMap
            save={save}
            scenes={save.scenes}
            onMenu={() => {
              sound.play("tap");
              setScreen({ at: "menu" });
            }}
            onOpen={(index) => {
              sound.play("tap");
              roomy();
              enter(index, null);
            }}
            onScene={(scene) => setScreen({ at: "scene", scene, to: null })}
          />
        )}
        {screen.at === "scene" && (
          <Comic
            key={screen.scene}
            scene={screen.scene}
            onPage={() => sound.play("page")}
            onDone={() => {
              const { scene, to } = screen;
              const { scenes } = latest.current;
              if (!scenes.includes(scene)) keep({ ...latest.current, scenes: [...scenes, scene] });
              setScreen(to === null ? { at: "map" } : { at: "room", index: to });
            }}
          />
        )}
      </section>

      {!full && (
        <p id="nova-shift-keys" className="hidden text-sm text-muted sm:block">
          Keys: arrows move, 1 to 4 change dimension (hold to look first), Space uses the power, Q
          and E go through the layers in 4D, the down arrow waits, Z undoes, R starts the room
          again, H gives a hint, P opens the menu.
        </p>
      )}
    </div>
  );
}
