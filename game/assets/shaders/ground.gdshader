shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The ground and the banks: one picture, no shading. From Knoflook Nights.

uniform sampler2D picture : filter_nearest, repeat_disable;

void fragment() {
	ALBEDO = texture(picture, UV).rgb;
}
