#!/usr/bin/env bash
# Photographs every picture of the story scenes and shrinks them into art/comic, and Nova
# by himself into art/nova.webp. Run tools/map_pictures.py before it when a place has changed.
#   tools/scenes/scenes.sh [names]   (needs Godot, a screen or xvfb-run, and Python with Pillow)
set -euo pipefail
cd "$(dirname "$0")/../.."
shots=$(mktemp -d)
names=("$@")
if [ ${#names[@]} = 0 ]; then
	names=(flat-{1..3} deep-{1..3} open-{1..3} builder-{1..3} end-{1..3} tear-{1,2} leave-{1,2} nova)
fi
SHOTS=$shots "${GODOT:-godot}" --rendering-driver opengl3 --resolution 400x300 \
	res://tools/scenes/scenes.tscn -- "${names[@]}"
python3 - "$shots" <<'PY'
import glob, os, sys
from PIL import Image
for name in glob.glob(sys.argv[1] + "/*.png"):
    im = Image.open(name)
    if name.endswith("/nova.png"):
        im = im.crop(im.getbbox())
        im.resize((round(im.width * 640 / im.height), 640), Image.LANCZOS).save("art/nova.webp", quality=90, method=6)
        continue
    im = im.convert("RGB")
    k = min(1, 1100 / max(im.size))
    im = im.resize([round(v * k) for v in im.size], Image.LANCZOS)
    im.save(f"art/comic/{os.path.basename(name)[:-4]}.webp", quality=84, method=6)
PY
