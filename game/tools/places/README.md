# Real places

Every chapter is in a real place, made of shapes in Blender and lit there once, slowly. A phone only looks the result up.

    pip install bpy numpy pillow
    python court.py /tmp/court noon 48           # or evening. About half an hour on four cores
    python court.py /tmp/court noon 48 light     # or only some parts: tile, light, column, sides, around, shapes
    python desert.py /tmp/places late 1536 40    # or dusk
    python forest.py /tmp/places morning 1536 32 # or mist
    python shore.py /tmp/places day 3072 20      # or storm
    python snow.py /tmp/places day 3072 20       # or night, all the way round: 4096
    python arounds.py /tmp/places                # small dark pictures of the photographs, for whatever mirrors them

Copy the webp and glb files from there to `game/art/places` and run `godot --headless --import`.

- `kit.py` has noise, shapes, materials, lamps, bakes and the file of shapes. `things.py` has stones, ruins, plants and cameras.
- `Look.place` (`src/view/look.gd`) says which chapter gets which place, with its sun, its stone and its glass.

## Two ways

**Photographs.** Rooms that are seen from the front only (the Line and the Flat) stand in front of a square picture, 70 cells
wide, 16 behind them. Rooms that hang in the air (the Open) have a picture that lies all round them, or half the way round,
since the camera only turns in the last chapter. A photograph costs nothing to draw, however much is in it.

**Built.** The court of the Deep is walked round by the camera, so it is made of plain shapes with their light on them. A point
on the screen costs little more than in a photograph. The game gets:

| File                      | What it is                                                                                      |
| ------------------------- | ----------------------------------------------------------------------------------------------- |
| `court.glb`               | Every shape once, and all the spots where it stands. The first part of its name is its picture  |
| `court-tile.webp`         | The floor without light, which repeats, the same at every hour                                  |
| `court-light.webp`        | The light on all of the floor, as the root of a share of 2.5, so that it can be more than white |
| `court-column/-sides.webp`| Columns, and all four walls with their beams, light and all, kept the same way                  |
| `court-around.webp`       | What stands all round, for whatever mirrors it. As dark as this, or crystals turn white         |

`court-evening` is the same without its tile. `src/view/scenery.gd` puts it together. What stands between the room and the
camera is left out, so the light on the floor has to look right without it too: a shadow begins under every column. `-light.npy`
is kept so that the slow part doesn't run again. Delete it after moving anything that throws a shadow. `shapes` needs it.

The room itself is lit as everywhere else (`shaders/real.gdshaderinc`), with a sun from the left: `KEY` is in both.

## Where the tiles are from

They are from [Poly Haven](https://polyhaven.com) and [CC0](https://polyhaven.com/license), free for any use, a store app
included: clay_plaster, grey_roof_01, mud_cracked_dry_riverbed_002, dry_ground_rocks, cliff_side, snow_02, forest_ground_04,
ganges_river_pebbles and pine_bark. The marble and all shapes are made here.
