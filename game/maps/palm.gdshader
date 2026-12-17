shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://game/maps/daylight.gdshaderinc"

uniform sampler2D pinnae : filter_linear_mipmap, repeat_disable;
varying vec3 dye;

void vertex() {
	// Both surfaces transmit desert light. No wind animation or second pass.
	dye = COLOR.rgb * (0.68 + 0.37 * abs(dot(NORMAL, DAY)));
}

void fragment() {
	vec4 leaf = texture(pinnae, UV);
	ALPHA_SCISSOR_THRESHOLD = 0.44;
	ALPHA = leaf.a;
	ALBEDO = display_to_scene(dye * leaf.rgb);
}
