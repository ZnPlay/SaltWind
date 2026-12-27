// One shared, immutable sun projection. World units, origin and slopes match
// tools/sun_bake.gd. It also shades moving characters as they pass under cover.
uniform sampler2D sun_map : filter_linear, repeat_disable;
const vec3 DAY = vec3(-0.39331, 0.74314, 0.54134);

vec3 display_to_scene(vec3 c) {
	return OUTPUT_IS_SRGB ? c : c * c;
}

float sunlight(vec3 p) {
	vec2 spot = (p.xz + vec2(8.0) - p.y * vec2(-0.52925, 0.72845)) / vec2(128.0, 96.0);
	float depth = texture(sun_map, spot).r * 20.4;
	return 1.0 - smoothstep(0.08, 0.21, depth - p.y);
}

vec2 light_factors(vec3 n) {
	return vec2(n.y * 0.12 + 0.90, max(dot(n, DAY), 0.0));
}

vec3 afternoon_light(vec2 factors, float clear) {
	vec3 fill = vec3(0.596, 0.646, 0.712) * factors.x;
	return fill + vec3(0.802, 0.709, 0.562) * (factors.y * clear);
}

vec3 afternoon(vec3 n, float clear) {
	return afternoon_light(light_factors(n), clear);
}
