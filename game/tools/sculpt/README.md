# The sculpted look

What stands in `art/real` is made here, with Blender as a Python package (`pip install bpy scikit-image`) and nothing
from outside. Run them from any empty folder with an `out` folder in it. One Blender job at a time: they are hungry.

| Script | Makes |
| --- | --- |
| `gorge.py 2048 72 out/gorge.png` | The Line's black gorge, lit from below |
| `canyon.py 2048 72 out/canyon.png` | The Flat's canyon, lit the slow way (about 12 minutes) |
| `places.py deep 4096 16 out/deep`, then `grade.py deep out/deep 4096` | The Deep, all the way round, then its mist and colour. `open` (3072) the same way |
| `around.py 512 48 out/around.png` | The canyon all the way round and small, for what shines. `gorge.py around ...` for the Line |
| `surfaces.py` | Sawn stone, raw rock and iron that repeat, straight into `art/real` |
| `stones.py 1024 24` | The kit of cut stones: `out/stones.glb` and its pictures |
| `nova.py` (`nova.py preview` for a quick look) | Nova, his bones and his skin |
| `king.py` | The Folded King's three collars |
| `figures.py <name>` (`preview` too) | `keeper`, `socket` (the eye), `locksmith`, `builder`, `villager`, `follower` |
| `pack.py <names>` | Packs the pictures into `art/real`. Copy the `.glb` files there by hand |

Colour carries a fourth value: glow for Nova, metal for the King. The `-lines` pictures hold the surface's lean in red
and green and its shade in blue. `shaders/real.gdshaderinc` lights all of it in one pass, with a lighter way through
for slow phones (`#define LITE`, chosen in `src/view/look.gd`).

The story scenes are photographs of the same actors: `tools/scenes/scenes.sh`. The map's backdrops and the icons are made from what
it and `pack.py` leave: `tools/map_pictures.py` and `tools/icon.py`.
