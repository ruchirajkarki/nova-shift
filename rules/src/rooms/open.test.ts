import { OPEN } from "./open";
import { prove } from "./prove";

prove(OPEN.filter((l) => l.id !== "builder"));
