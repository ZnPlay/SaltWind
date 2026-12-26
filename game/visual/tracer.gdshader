shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform float age : hint_range(0.0, 1.0);
varying vec3 screen_uv;

void vertex() {
	// The quad's local Y axis runs from the muzzle to the resolved hit.
	// Clip in eye space before expanding its silhouette, even on incoming fire.
	vec3 a = MODELVIEW_MATRIX[3].xyz - 0.5 * MODELVIEW_MATRIX[1].xyz;
	vec3 b = MODELVIEW_MATRIX[3].xyz + 0.5 * MODELVIEW_MATRIX[1].xyz;
	if (a.z > -0.03 && b.z <= -0.03) {
		a = mix(a, b, (a.z + 0.03) / (a.z - b.z));
	} else if (b.z > -0.03 && a.z <= -0.03) {
		b = mix(b, a, (b.z + 0.03) / (b.z - a.z));
	}
	vec4 start = PROJECTION_MATRIX * vec4(a, 1.0);
	vec4 end = PROJECTION_MATRIX * vec4(b, 1.0);
	vec2 line = (end.xy * start.w - start.xy * end.w) * VIEWPORT_SIZE;
	vec2 across = vec2(-line.y, line.x) / max(length(line), 0.00001);
	float along = VERTEX.y + 0.5;
	float side = 2.0 * UV.x - 1.0;
	vec4 clip = mix(start, end, along);
	float width = clamp(VIEWPORT_SIZE.y * 0.0042, 2.1, 5.5);
	clip.xy += across * (side * width * 2.0 / VIEWPORT_SIZE) * clip.w;
	POSITION = clip;
	// Cancel perspective interpolation for a taper measured in screen pixels.
	screen_uv = vec3(side, along, 1.0) * clip.w;
}

void fragment() {
	vec2 uv = screen_uv.xy / max(screen_uv.z, 0.00001);
	float tail = 0.83 * smoothstep(0.09, 1.0, age);
	float head = min(1.0, 0.65 + age * 2.1);
	float strand = smoothstep(tail, tail + 0.27, uv.y) * (1.0 - smoothstep(head - 0.035, head, uv.y));
	float flare = smoothstep(head - 0.19, head, uv.y);
	float radius = abs(uv.x) / (0.70 + 0.30 * flare);
	float core = 1.0 - smoothstep(0.13, 0.53, radius);
	vec3 tint = mix(vec3(0.98, 0.46, 0.12), vec3(1.0, 0.99, 0.84), core);
	ALBEDO = OUTPUT_IS_SRGB ? tint : tint * tint;
	ALPHA = strand * (0.38 + 0.62 * core) * (1.0 - smoothstep(0.46, 1.0, radius))
			* (1.0 - smoothstep(0.34, 1.0, age));
}
