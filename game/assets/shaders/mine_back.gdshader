shader_type canvas_item;
// The background behind the blocks, with an optional beam of light falling into the shaft.

#include "res://assets/shaders/look.gdshaderinc"

uniform float shaft_light = 0.0;
const vec3 SHAFT_TINT = vec3(0.55, 0.34, 0.12);
const float SHAFT_DEPTH = 250.0;

void fragment() {
	vec2 at = floor(FRAGCOORD.xy) + scroll;
	vec3 color = look(COLOR.rgb, at);
	float aside = abs(at.x - floor(134.0 - at.y * 0.28));
	if (at.y < SHAFT_DEPTH && aside < 30.0) {
		color *= 1.0 + shaft_light * SHAFT_TINT * (aside < 20.0 ? 0.7 : 0.35);
	}
	COLOR = vec4(color, 1.0);
}
