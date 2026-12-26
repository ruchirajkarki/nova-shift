# Real places

A chapter can stand in a real place instead of floating in a picture. The place is a set of plain shapes that Blender lights
once, slowly. The game then only looks the light up, so a point on the screen costs little more than in a painted background.

    pip install bpy numpy pillow
    python court.py /tmp/court 48        # everything, about half an hour on four cores
    python court.py /tmp/court 48 light  # or only some parts: tile, light, column, sides, around, shapes

Copy the `court*` files from there to `game/art/places` and run `godot --headless --import`. `light.npy` is kept so that the slow
part doesn't run again. Delete it after moving anything that throws a shadow. `shapes` needs it for what lies on the floor.

- `kit.py` has what every place needs: noise, shapes, materials, bakes and the file of shapes.
- `court.py` is the marble court of the third world.

## What the game gets

| File                            | What it is                                                                                    |
| ------------------------------- | --------------------------------------------------------------------------------------------- |
| `court.glb`                     | Every shape once, and all the spots where it stands. The first part of its name is its picture |
| `court-tile.webp`               | The floor without light, which repeats                                                        |
| `court-light.webp`              | The light on all of the floor, as the root of a share of 2.5, so that it can be more than white |
| `court-column/-sides.webp`      | Columns, and all four walls with their beams, light and all, kept the same way                |
| `court-around.webp`             | What stands all round, for whatever mirrors it                                                |

`src/view/scenery.gd` puts it together, and `Look.place` says which chapter gets it. What stands between the room and the camera
is left out, so the light on the floor has to look right without it too: a shadow begins under every column.

The room itself is lit as everywhere else (`shaders/real.gdshaderinc`), with a sun from the same side: `KEY` is in both.

## Where the tiles are from

`plaster` (clay_plaster) and `slate` (grey_roof_01) are from [Poly Haven](https://polyhaven.com) and
[CC0](https://polyhaven.com/license), free for any use, a store app included. The marble and all shapes are made here.
