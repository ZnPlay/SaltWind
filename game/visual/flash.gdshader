shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float ray = abs(p.x * p.y);
	float r = length(p);
	float halo = max(0.0, 1.0 - r);
	float glow = halo * halo / (1.0 + 25.0 * ray);
	ALBEDO = mix(vec3(1., 0.39, 0.06), vec3(1., 0.98, 0.77), smoothstep(0.42, 0.98, glow));
	ALPHA = glow;
}
