import type { Metadata } from "next";
import { GamePage } from "@/components/game-page";
import { NovaShiftLoader } from "./nova-shift-loader";
// The first web version, drawn with Three.js. To bring it back, use this line in place of
// the one above. Saves work in both.
// import { NovaShiftLoader } from "./web-version/nova-shift-loader";

export const metadata: Metadata = {
  title: "Nova Shift",
  description:
    "A puzzle game about a small light who keeps finding one more direction. Fold down to a line or unfold into 4D, and the same room has a different way out.",
};

export default function NovaShiftPage() {
  return (
    <GamePage
      title="Nova Shift"
      blurb="One room, four ways to be in it. Fold down to a line or unfold into 4D to find the way out."
    >
      <NovaShiftLoader />
    </GamePage>
  );
}
