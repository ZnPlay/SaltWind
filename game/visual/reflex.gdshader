shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

// The housing masks the corners of this single pane. Let the coating catch
// light at an angle, leaving the central sight line clear in the raised pose.
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float oblique = clamp(3.4 * (1.0 - dot(NORMAL, VIEW)), 0.0, 1.0);
	float rim = smoothstep(0.24, 1.12, dot(p, p));
	float glint = smoothstep(0.38, 1.22, -p.y - 0.39 * p.x + oblique);
	vec3 surface = mix(vec3(0.032, 0.112, 0.135), vec3(0.50, 0.78, 0.81), glint);
	ALBEDO = OUTPUT_IS_SRGB ? surface : surface * surface;
	ALPHA = 0.11 * oblique + rim * (0.096 + 0.12 * glint);
}
