// The light of a place in 3D: shade, and rings of sun where it comes through the leaves. Worked out per art pixel.
// Without lights and tints everything keeps its own colour.

const int MOST_LIGHTS = 6;

uniform vec3 shade = vec3(1.0);
uniform vec3 sun = vec3(1.0);
uniform vec4 lights[MOST_LIGHTS];  // the middle and the size of each, in metres
uniform int light_count = 0;

vec3 lit(vec3 color, vec2 at) {
	vec2 pixel = floor(at * 16.0);
	float ragged = (mod(pixel.x * 7.0 + pixel.y * 13.0, 5.0) - 2.0) * 0.012;
	float brightest = 0.0;
	for (int i = 0; i < light_count; i++) {
		float away = length(((pixel + 0.5) / 16.0 - lights[i].xy) / lights[i].zw) + ragged;
		brightest = max(brightest, away < 0.6 ? 1.0 : away < 0.8 ? 0.62 : away < 1.0 ? 0.3 : 0.0);
	}
	return color * mix(shade, sun, brightest);
}
