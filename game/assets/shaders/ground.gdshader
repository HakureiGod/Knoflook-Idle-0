shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The ground and the banks: one picture, with the shadows of what stands on it. From Knoflook Nights.

#include "res://assets/shaders/place_light.gdshaderinc"

const int MOST_WORKERS = 16;

uniform sampler2D picture : filter_nearest, repeat_disable;
uniform sampler2D shadows : filter_nearest, repeat_disable;  // red: something's shadow
uniform vec4 shadow_area;  // where that picture lies on the ground: corner and size, in metres
uniform vec2 feet[MOST_WORKERS];  // where the Workers stand, in metres
uniform int feet_count = 0;
uniform vec2 moved = vec2(0.0);  // where a loose piece lies, in metres

const float PIXELS_PER_METRE = 16.0;
const vec3 SHADE = vec3(0.66, 0.76, 0.82);
const vec2 FOOT_SHADOW = vec2(0.56, 0.28);

varying vec3 place;

void vertex() {
	place = VERTEX + vec3(moved.x, 0.0, moved.y);
}

void fragment() {
	vec3 color = texture(picture, UV).rgb;
	if (place.y > -0.01) {
		bool shaded = texture(shadows, (place.xz - shadow_area.xy) / shadow_area.zw).r > 0.5;
		vec2 spot = (floor(place.xz * PIXELS_PER_METRE) + 0.5) / PIXELS_PER_METRE;
		for (int i = 0; i < feet_count; i++) {
			shaded = shaded || length((spot - feet[i] - vec2(0.2, 0.0)) / FOOT_SHADOW) < 1.0;
		}
		if (shaded) {
			color *= SHADE;
		}
	}
	ALBEDO = lit(color, place.xz);
}
