shader_type sky;

// Upper hemisphere of the bundled sky. Align the brightest pixel of the
// panorama to the fixed direction used in the lighting bake.
uniform sampler2D panorama : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 haze : source_color = vec3(0.92, 0.895, 0.86);

void sky() {
	float u = atan(EYEDIR.x, EYEDIR.z) / TAU + 0.69473;
	float v = acos(clamp(EYEDIR.y, 0.0, 1.0)) * 2.0 / PI;
	vec3 air = texture(panorama, vec2(u, clamp(v, 0.002, 0.998))).rgb;
	COLOR = mix(haze, air, smoothstep(-0.035, 0.27, EYEDIR.y));
}
