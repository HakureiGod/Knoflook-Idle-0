// The light in the mine: darkness, with flat rings of warm light around the Workers. Worked out per art
// pixel, so the picture stays pixel art.
//
// at: the art pixel on the wall: its place on the screen plus the scroll, so light stays in its place.

const int MOST_LIGHTS = 16;
const vec3 NIGHT_TINT = vec3(0.5, 0.5, 0.66);
const vec3 LANTERN_TINT = vec3(1.22, 1.08, 0.88);
// On the cold stone of The Caverns the same light looks much warmer.
const vec3 COLD_LANTERN_TINT = vec3(1.62, 1.14, 0.70);
// The flicker: how many pixels the light grows and shrinks, and how much brighter it gets, in how many steps.
const float FLICKER_REACH = 5.0;
const float FLICKER_LIGHT = 0.12;
const float FLICKER_STEPS = 3.0;

uniform float reach = 80.0;  // art pixels
uniform vec2 scroll = vec2(0.0);
uniform vec2 lights[MOST_LIGHTS];  // the middle of each Worker
uniform int light_count = 0;
uniform float dark = 0.0;  // 1 when all light is gone
uniform float gloom = 0.0;  // 1 when there is nothing but the lanterns
uniform float cold_from = 1000000000.0;  // the art pixel where The Caverns start
const float DARKEST = 0.3;
const float GLOOMIEST = 0.12;

// How a lantern burns right now, from about -1 (low) to 1 (high). A few slow waves together, so it never
// looks like a machine, and each lantern has its own moment.
float flame(int lantern, float time) {
	float own = float(lantern) * 2.4;
	return 0.5 * sin(time * 1.9 + own) + 0.3 * sin(time * 3.7 + own * 1.7) + 0.2 * sin(time * 6.1 + own * 2.9);
}

// 0 in the dark, about 1 next to a Worker, in four flat rings with a ragged edge.
float lantern_light(vec2 at, float time) {
	float ragged = (mod(at.x * 7.0 + at.y * 13.0, 5.0) - 2.0) * 0.5;
	float brightest = 0.0;
	for (int i = 0; i < light_count; i++) {
		float burns = flame(i, time);
		float near = (length((at - lights[i]) * vec2(1.0, 1.05)) + ragged) / (reach + round(burns * FLICKER_REACH));
		float ring = near < 0.3 ? 1.0 : near < 0.5 ? 0.75 : near < 0.72 ? 0.5 : near < 1.0 ? 0.25 : 0.0;
		brightest = max(brightest, ring * (1.0 + round(burns * FLICKER_STEPS) / FLICKER_STEPS * FLICKER_LIGHT));
	}
	return brightest;
}

vec3 lit(vec3 color, vec2 at, float time) {
	return color * mix(NIGHT_TINT * mix(1.0, GLOOMIEST, gloom), at.y >= cold_from ? COLD_LANTERN_TINT : LANTERN_TINT, lantern_light(at, time)) * mix(1.0, DARKEST, dark);
}
