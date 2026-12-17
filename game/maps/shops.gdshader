shader_type spatial;
render_mode unshaded;
#include "res://game/maps/daylight.gdshaderinc"
// UV panels pick from a packed atlas. On structural faces UVs are metres
// and the continuous oxide pattern is modulated by each panel's vertex tint.
uniform sampler2D signs : filter_linear_mipmap, repeat_disable;
uniform sampler2D shops : filter_linear_mipmap, repeat_disable;
uniform sampler2D plaster : filter_linear_mipmap, repeat_enable;
varying vec3 world;
varying vec3 normal;
varying vec4 pigment;

void vertex() {
	world = VERTEX;
	normal = NORMAL;
	pigment = COLOR;
}

void fragment() {
	vec3 grain;
	if (pigment.a > 0.16 && pigment.a < 0.50) {
		vec3 print_color = texture(signs, UV).rgb;
		float dust = texture(plaster, world.xy * 0.55 + world.zy * 0.46).r;
		grain = mix(print_color, vec3(0.56, 0.49, 0.38), 0.16 + 0.50 * (0.57 - dust));
		grain *= 0.64 + 0.66 * dust;
	} else if (pigment.a < 0.50) {
		grain = texture(shops, UV).rgb;
	} else {
		vec3 render = texture(plaster, UV * vec2(0.455, 0.381)).rgb;
		grain = vec3(0.37 + 1.16 * render.g);
	}
	vec3 light = afternoon(normal, sunlight(world));
	ALBEDO = display_to_scene(grain * pigment.rgb * light);
}
