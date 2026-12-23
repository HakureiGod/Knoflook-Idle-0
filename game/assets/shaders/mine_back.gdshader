shader_type canvas_item;
// The background behind the blocks.

#include "res://assets/shaders/lantern.gdshaderinc"

void fragment() {
	COLOR = vec4(lit(COLOR.rgb, floor(FRAGCOORD.xy) + scroll, TIME), 1.0);
}
