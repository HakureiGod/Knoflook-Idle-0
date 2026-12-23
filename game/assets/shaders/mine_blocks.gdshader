shader_type canvas_item;
// All blocks together as one picture: light on the dug edges, and their shadow on the background.

#include "res://assets/shaders/look.gdshaderinc"

uniform sampler2D blocks : filter_nearest, repeat_disable;

const vec3 EDGE_LIGHT = vec3(0.941, 0.741, 0.525);
const vec3 EDGE_WARM = vec3(0.878, 0.627, 0.439);
const int SHADOW_LENGTH = 6;
const float SHADOW = 0.45;
const vec2 FEET = vec2(0.0, 11.0);  // from the middle of a Worker
const vec2 FOOT_SHADOW = vec2(11.0, 2.6);

bool is_solid(ivec2 pixel) {
	return texelFetch(blocks, max(pixel, ivec2(0)), 0).a > 0.5;
}

void fragment() {
	ivec2 pixel = ivec2(UV / TEXTURE_PIXEL_SIZE);
	vec2 at = floor(FRAGCOORD.xy) + scroll;
	vec4 block = texelFetch(blocks, pixel, 0);
	if (block.a < 0.5) {
		bool shaded = false;
		for (int i = 1; i <= SHADOW_LENGTH; i++) {
			shaded = shaded || is_solid(pixel - ivec2(i));
		}
		COLOR = vec4(vec3(0.0), shaded ? SHADOW * depth : 0.0);
	} else {
		vec3 color = block.rgb;
		if (depth > 0.5) {
			if (!is_solid(pixel - ivec2(0, 1))) {
				color = EDGE_LIGHT;
			} else if (!is_solid(pixel - ivec2(0, 2))) {
				color = mix(color, EDGE_WARM, 0.45);
			} else if (!is_solid(pixel - ivec2(1, 0))) {
				color = mix(color, EDGE_WARM, 0.4);
			}
			for (int i = 0; i < light_count; i++) {
				if (length((at - lights[i] - FEET) / FOOT_SHADOW) < 1.0) {
					color *= 0.62;
					break;
				}
			}
		}
		COLOR = vec4(look(color, at), 1.0);
	}
}
