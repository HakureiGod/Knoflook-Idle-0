// The looks to choose from (content/looks.json), shared by the mine and the 3D world. Everything is worked
// out per art pixel and in flat steps, so the picture stays pixel art.
//
// at: the art pixel in the world: its place on the screen plus the scroll, so light stays in its place.

const int MOST_LIGHTS = 16;
const vec3 BRIGHTNESS = vec3(0.3, 0.59, 0.11);
const float MIDDLE = 0.38;

uniform vec2 scroll = vec2(0.0);
uniform vec2 lights[MOST_LIGHTS];  // the middle of each Worker
uniform int light_count = 0;

// Light edges, shadows and a light side on trees: 0 or 1.
uniform float depth = 0.0;

// Other colours: a dark, middle and light colour that take over by brightness.
uniform float recolor = 0.0;
uniform float colorful = 1.0;
uniform vec3 dark_color = vec3(0.0);
uniform vec3 middle_color = vec3(0.5);
uniform vec3 light_color = vec3(1.0);

// A tint for dark parts and one for light parts.
uniform vec3 dark_tint = vec3(1.0);
uniform vec3 light_tint = vec3(1.0);
uniform vec3 glow = vec3(0.0);
uniform vec3 worker_tint = vec3(1.0);

// Darkness with rings of light around the Workers. Reach 0 is off.
uniform float lantern_reach = 0.0;
uniform vec3 night_tint = vec3(1.0);
uniform vec3 lantern_tint = vec3(1.0);

// Slanted beams of sunlight. Width 0 is off.
uniform float beam_width = 0.0;
uniform float beam_every = 150.0;
uniform vec3 beam_tint = vec3(1.0);

vec3 recolored(vec3 color) {
	float bright = dot(color, BRIGHTNESS);
	vec3 family = bright < MIDDLE ? mix(dark_color, middle_color, bright / MIDDLE)
		: mix(middle_color, light_color, (bright - MIDDLE) / (1.0 - MIDDLE));
	return mix(mix(vec3(bright), color, colorful), family, recolor);
}

// 0 in the dark, 1 next to a Worker, in four flat rings with a ragged edge.
float lantern_light(vec2 at) {
	float near = 10000.0;
	for (int i = 0; i < light_count; i++) {
		near = min(near, length((at - lights[i]) * vec2(1.0, 1.05)));
	}
	near = (near + (mod(at.x * 7.0 + at.y * 13.0, 5.0) - 2.0) * 0.5) / lantern_reach;
	return near < 0.3 ? 1.0 : near < 0.5 ? 0.75 : near < 0.72 ? 0.5 : near < 1.0 ? 0.25 : 0.0;
}

vec3 look(vec3 color, vec2 at) {
	color = recolored(color);
	float bright = dot(color, BRIGHTNESS);
	color = color * mix(dark_tint, light_tint, bright) + glow;
	if (beam_width > 0.0 && mod(at.x + floor(at.y * 0.55), beam_every) < beam_width) {
		color *= beam_tint;
	}
	if (lantern_reach > 0.0) {
		color *= mix(night_tint, lantern_tint, lantern_light(at));
	}
	return color;
}
