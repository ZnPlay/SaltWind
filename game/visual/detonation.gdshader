shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, skip_vertex_transform;

uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
uniform float elapsed;
varying vec4 puff;
varying vec3 tint;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float theta = seed.x * TAU;
	vec3 dir = vec3(cos(theta), 0.0, sin(theta));
	float t = max(0.0, elapsed - seed.y * 0.079);
	float spread = 1.0 - exp(-5.7 * t);
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 p;
	vec2 size;
	float heat = 0.0;
	float coverage;
	int kind = INSTANCE_ID % 4;
	if (kind == 0) {
		// Ground front throws a broad sand ring out across the paving.
		p = dir * (3.0 + 3.4 * seed.z) * (1.0 - exp(-2.7 * t));
		p.y = 0.21 + spread * seed.y * 0.78;
		size = vec2(4.65, 1.8) * (0.25 + spread);
		coverage = 0.79 * (1.0 - smoothstep(0.39, 2.85, t));
		tint = mix(vec3(0.99, 0.73, 0.41), vec3(0.74, 0.59, 0.40), spread);
	} else if (kind == 1) {
		// Independent ballistic sparks. They fall away under gravity.
		p = dir * t * (2.8 + 3.3 * seed.z);
		p.y = 0.2 + (5.5 + 6.3 * seed.w) * t - 8.8 * t * t;
		size = vec2(0.064, 0.115) * (0.65 + seed.y);
		coverage = (1.0 - smoothstep(0.38, 1.46, t)) * step(0.0, p.y);
		tint = vec3(1.0, 0.75, 0.31);
	} else {
		// Stagger the billows so the hot core cools into a drifting column.
		p = dir * (0.28 + seed.z * 1.88) * spread;
		p.y = 0.34 + spread * (0.27 + seed.w * 1.75) + t * (0.6 + seed.y * 1.3);
		p.xz += vec2(0.6, 0.18) * t * t;
		size = vec2(1.0, 1.11) * (0.68 + spread * (2.31 + seed.w * 1.22) + 0.68 * t);
		coverage = 1.0 - smoothstep(0.67 + seed.z, 3.65, t);
		heat = 1.0 - smoothstep(0.08, 0.40 + 0.52 * seed.z, t);
		tint = mix(vec3(0.27, 0.23, 0.20), vec3(0.53, 0.47, 0.41), seed.y);
	}
	coverage *= smoothstep(0.0, 0.038, t);
	vec3 view = (VIEW_MATRIX * vec4(origin + p, 1.0)).xyz;
	size *= step(0.001, coverage) * smoothstep(0.12, 1.25, -view.z);
	VERTEX = view + vec3(VERTEX.xy * size, 0.0);
	puff = vec4(seed.xz, heat, coverage);
}

void fragment() {
	vec2 pos = UV * 2.0 - 1.0;
	float grain = texture(turbulence, UV * 0.78 + puff.xy + vec2(0.04, 0.17) * elapsed).r;
	float volume = 1.0 - dot(pos, pos) + 0.85 * (grain - 0.5);
	float heat = puff.z * (0.68 + grain) * max(volume, 0.0);
	vec3 flame = mix(vec3(1.0, 0.28, 0.035), vec3(1.0, 0.94, 0.65), smoothstep(0.32, 0.95, heat));
	vec3 color = mix(tint * (0.66 + 0.72 * grain), flame, smoothstep(0.08, 0.43, heat));
	ALBEDO = OUTPUT_IS_SRGB ? color : color * color;
	ALPHA = smoothstep(0.12, 0.86, volume) * puff.w;
}
