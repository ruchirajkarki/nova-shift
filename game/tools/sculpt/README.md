# The sculpted look

What stands in `art/real` is made here, with Blender as a Python package (`pip install bpy scikit-image`) and nothing
from outside. The places are made in `tools/places`. Run these from any empty folder with an `out` folder in it. One Blender job at a time: they are hungry.

| Script | Makes |
| --- | --- |
| `surfaces.py` | Sawn stone, raw rock and iron that repeat, straight into `art/real` |
| `stones.py <kit>` | One kind of cut stone: `court`, `forest`, `beach` or `snow`, straight into `art/real`. No Blender, about a minute |
| `stones.py shapes` | The nine shapes all of them share, squared (`stones.glb`) and uneven (`stones-rough.glb`) |
| `ball.py` | The skin of the great balls. No Blender. The white vein is in `shaders/real_ball.gdshader` |
| `nova.py` (`nova.py preview` for a quick look) | Nova, his bones and his skin |
| `king.py` | The Folded King's three collars |
| `figures.py <name>` (`preview` too) | `keeper`, `socket` (the eye), `locksmith`, `builder`, `villager`, `follower` |
| `pack.py <names>` | Packs the pictures into `art/real`. Copy the `.glb` files there by hand |

Colour carries a fourth value: glow for Nova, metal for the King. The `-lines` pictures hold the surface's lean in red
and green and its shade in blue. `shaders/real.gdshaderinc` lights all of it in one pass, with a lighter way through
for slow phones (`#define LITE`, chosen in `src/view/look.gd`).

The story scenes are photographs of the same actors: `tools/scenes/scenes.sh`. The map's backdrops and the icons are made from what
it, `pack.py` and `tools/places` leave: `tools/map_pictures.py` and `tools/icon.py`.
