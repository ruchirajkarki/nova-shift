shader_type spatial;
render_mode unshaded, shadows_disabled;
// Cut stone from the kit, whole. Nothing is thrown away here, so a graphics chip can skip what
// is hidden: where the room folds away, real_stone_cut takes over.
#include "res://shaders/real_stone.gdshaderinc"
