# Realistic places, a trial

Five places for the room to stand in. Blender lights each one from the game's own camera; the game
puts that picture back on its real shape and draws the room, Nova and their shadows live in the same light.

    export PLACES=/tmp/places/           # where the pictures go; link this folder's tiles there too
    python world.py desert 1920 64       # with Blender as a Python module: desert, snow, shore, temple, forest
    PLACE=desert godot res://tests/shots.tscn -- 1 1 a=room:stairs

It is a trial: only one room's side view works, and nothing here is in the app. `../../places.json` holds
each place's light and stone.

The stone, sand, snow and wood pictures in `tiles` come from [Poly Haven](https://polyhaven.com) and are CC0,
free for any use, a store app included: mud_cracked_dry_riverbed_002, dry_ground_rocks, leafy_grass, cliff_side,
snow_02, forest_ground_04, ganges_river_pebbles, old_planks_02, clay_plaster, stacked_stone_wall, grey_roof_01 and
pine_bark. The marble is made here. The shapes are the game's own.
