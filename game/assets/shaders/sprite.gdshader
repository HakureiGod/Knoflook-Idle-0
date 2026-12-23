shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Flat pictures standing in the 3D world, always facing the camera, many in one go (MultiMesh).
// From Knoflook Nights.
//
// Each one is placed on whole game pixels, so its own pixels stay square. The whole picture has the
// distance of its foot: whoever stands further back is drawn behind, without sorting.
// INSTANCE_CUSTOM: where the picture is in the sheet, in pixels (x, y, width, height).

#include "res://assets/shaders/look.gdshaderinc"

uniform sampler2D sheet : filter_nearest, repeat_disable;
uniform float sway = 0.0;  // how many art pixels the top moves in the wind
uniform bool own_size = false;  // one art pixel is always one game pixel, near and far

const float PIXELS_PER_METRE = 16.0;
const float ROOM = 2.0;  // empty art pixels on both sides, to sway into
const float BENDS_FROM = 0.3;  // the part above the ground that stands still
const float FULL_SWAY_HEIGHT = 40.0;
// With depth, far trees fade into this colour, from so many metres on.
const vec3 HAZE = vec3(0.624, 0.839, 0.769);
const float HAZE_FROM = 30.0;
const float HAZE_OVER = 45.0;

varying flat vec4 place;
varying flat float wind;
varying flat float haze;
varying vec2 art_pixel;

void vertex() {
	place = INSTANCE_CUSTOM;
	vec2 size = place.zw + vec2(ROOM * 2.0, 0.0);
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(foot, 1.0);
	// One metre in game pixels at this distance.
	float metre = PROJECTION_MATRIX[1][1] / clip.w * VIEWPORT_SIZE.y * 0.5;
	vec2 up = vec2(1.0, sign(metre));
	float scale = own_size ? 1.0 : abs(metre) / PIXELS_PER_METRE;
	vec2 pixels = max(vec2(1.0), round(size * scale));

	vec2 middle = clip.xy / clip.w * 0.5 * VIEWPORT_SIZE;
	vec2 corner = vec2(round(middle.x - pixels.x * 0.5), round(middle.y));
	vec2 at = corner + vec2(UV.x, 1.0 - UV.y) * pixels * up;
	POSITION = vec4(at / (0.5 * VIEWPORT_SIZE), clip.z / clip.w, 1.0);

	haze = depth * clamp((clip.w - HAZE_FROM) / HAZE_OVER, 0.0, 0.5);
	art_pixel = UV * size - vec2(ROOM, 0.0);
	// A slow gust that travels over the land from left to right.
	float gust = sin(mod(TIME, 3600.0) * 1.7 - foot.x * 0.45 - foot.z * 0.2);
	wind = sway * gust * min(1.0, place.w / FULL_SWAY_HEIGHT + 0.35);
}

void fragment() {
	vec2 pixel = floor(art_pixel);
	float height = 1.0 - (pixel.y + 0.5) / place.w;
	pixel.x -= round(wind * smoothstep(BENDS_FROM, 1.0, height));
	if (pixel.x < 0.0 || pixel.x >= place.z || pixel.y < 0.0 || pixel.y >= place.w) {
		discard;
	}
	vec4 color = texelFetch(sheet, ivec2(place.xy + pixel), 0);
	if (color.a < 0.5) {
		discard;
	}
	if (own_size) {
		ALBEDO = color.rgb * worker_tint;  // Workers stay easy to see in every look
	} else {
		ALBEDO = look(mix(color.rgb, HAZE, haze), floor(FRAGCOORD.xy) + scroll);
	}
}
