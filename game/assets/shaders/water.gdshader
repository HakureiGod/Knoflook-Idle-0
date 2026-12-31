shader_type spatial;
render_mode unshaded, shadows_disabled;
// Water like the old fishing lake: two gentle swells, darker further from the shore, and glints.
// Worked out per art pixel, so it stays as chunky as the rest. From Knoflook Nights.

#include "res://assets/shaders/place_light.gdshaderinc"

uniform sampler2D depth_map : filter_linear, repeat_disable;  // red: distance from the shore, green: shallow, blue: land
uniform vec2 map_size;
uniform vec3 water = vec3(0.141, 0.624, 0.871);
uniform vec3 shallow = vec3(0.36, 0.76, 0.78);
uniform vec2 feet[16];  // where someone stands, in metres
uniform int feet_count = 0;

const vec3 DEEP = vec3(0.055, 0.149, 0.259);
const vec3 CREST = vec3(0.839, 0.933, 0.988);
const vec3 TROUGH = vec3(0.039, 0.133, 0.251);
const vec3 GLINT = vec3(0.878, 0.941, 0.957);

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 pixel = floor(place.xz * 16.0);
	vec2 square = (pixel + 0.5) / 16.0 / map_size;
	float time = mod(TIME, 3600.0);
	vec3 depth = texture(depth_map, square).rgb;
	vec3 color = mix(water, DEEP, depth.r * 0.45);
	if (depth.g > 0.62) {
		color = shallow;
	} else if (depth.g > 0.42) {
		color = mix(shallow, water, 0.5);
	}

	float wave = sin(pixel.x * 0.055 + pixel.y * 0.035 + time * 1.25)
			+ sin(pixel.x * -0.03 + pixel.y * 0.07 + time * 0.85) * 0.7;
	if (wave > 0.45) {
		color = mix(color, CREST, min(0.3, (wave - 0.45) * 0.24));
	} else if (wave < -0.45) {
		color = mix(color, TROUGH, min(0.26, (-wave - 0.45) * 0.2));
	}
	vec2 spot = vec2(floor(pixel.x * 0.5), pixel.y);
	float moment = floor(time * 0.8 + fract(spot.y * 0.37) * 5.0);
	float spark = fract(sin(dot(spot, vec2(12.99, 78.23)) + moment * 3.7) * 4375.85);
	if (spark < 0.008) {
		color = GLINT;
	}
	// A light edge along the land, and rings around whoever stands in it.
	if (depth.b > 0.36 + 0.05 * sin(pixel.x * 0.7 + pixel.y * 0.9 + time * 1.5)) {
		color = mix(color, CREST, 0.55);
	}
	for (int i = 0; i < feet_count; i++) {
		float away = length(((pixel + 0.5) / 16.0 - feet[i]) / vec2(1.0, 0.62));
		float ring = 0.5 + 0.28 * fract(time * 0.9 + float(i) * 0.3);
		if (abs(away - ring) < 0.035 || abs(away - 0.45) < 0.035) {
			color = mix(color, CREST, 0.6);
		}
	}
	ALBEDO = lit(color, place.xz);
}
