// The light in the mine: darkness, with flat rings of warm light around the Workers. Worked out per art
// pixel, so the picture stays pixel art.
//
// at: the art pixel on the wall: its place on the screen plus the scroll, so light stays in its place.

const int MOST_LIGHTS = 16;
const float REACH = 80.0;
const vec3 NIGHT_TINT = vec3(0.5, 0.5, 0.66);
const vec3 LANTERN_TINT = vec3(1.22, 1.08, 0.88);

uniform vec2 scroll = vec2(0.0);
uniform vec2 lights[MOST_LIGHTS];  // the middle of each Worker
uniform int light_count = 0;

// 0 in the dark, 1 next to a Worker, in four flat rings with a ragged edge.
float lantern_light(vec2 at) {
	float near = 10000.0;
	for (int i = 0; i < light_count; i++) {
		near = min(near, length((at - lights[i]) * vec2(1.0, 1.05)));
	}
	near = (near + (mod(at.x * 7.0 + at.y * 13.0, 5.0) - 2.0) * 0.5) / REACH;
	return near < 0.3 ? 1.0 : near < 0.5 ? 0.75 : near < 0.72 ? 0.5 : near < 1.0 ? 0.25 : 0.0;
}

vec3 lit(vec3 color, vec2 at) {
	return color * mix(NIGHT_TINT, LANTERN_TINT, lantern_light(at));
}
