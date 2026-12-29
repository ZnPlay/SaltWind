shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, skip_vertex_transform;

uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
uniform float elapsed;
varying vec4 mote;

void vertex() {
	// Wrap in a camera-centred volume, keeping each grain in world space.
	// Fade both sides of the seam so strafing never teleports a visible mote.
	vec3 cell = vec3(15.0, 5.0, 15.0);
	vec4 seed = INSTANCE_CUSTOM;
	bool veil = INSTANCE_ID % 4 == 0;
	vec3 p = seed.xyz * cell;
	p.xz += vec2(1.0, 0.32) * (0.85 + seed.w * 0.80) * elapsed;
	p.y += sin(seed.x * 13.7 + elapsed * 1.5) * 0.19;
	vec3 rel = mod(p - CAMERA_POSITION_WORLD + 0.5 * cell, cell) - 0.5 * cell;
	if (veil) {
		rel.y = 0.23 + seed.y * 0.98 - CAMERA_POSITION_WORLD.y;
	}
	float r = length(rel);
	float visibility = smoothstep(1.45, 2.8, r) * (1.0 - smoothstep(5.4, 7.45, r));
	visibility *= 1.0 - smoothstep(1.45, 2.49, abs(rel.y));
	// Fade out before the widest ADS view (56 degrees), including the pistol.
	visibility *= 1.0 - smoothstep(1.32, 1.78, abs(PROJECTION_MATRIX[1][1]));
	vec3 view = mat3(VIEW_MATRIX) * rel;
	vec2 size = veil ? vec2(4.4, 1.4) : vec2(0.013, 0.008);
	size *= (0.76 + seed.w * 0.85) * step(0.001, visibility);
	VERTEX = view + vec3(VERTEX.xy * size, 0.0);
	mote = vec4(seed.xz, veil ? 1.0 : 0.0, visibility);
}

void fragment() {
	vec2 local = UV * 2.0 - 1.0;
	float falloff = 1.0 - smoothstep(0.03, 1.0, dot(local, local));
	float coverage = 0.26;
	if (mote.z > 0.5) {
		vec2 uv = UV * vec2(0.73, 0.45) + mote.xy + vec2(-0.08, 0.03) * elapsed;
		// Match visible coverage through sRGB and linear blending.
		float strength = OUTPUT_IS_SRGB ? 0.1249 : 0.0799;
		coverage = smoothstep(0.18, 0.84, texture(turbulence, uv).r) * strength;
	}
	vec3 tint = mix(vec3(0.98, 0.84, 0.61), vec3(0.86, 0.69, 0.45), mote.z);
	ALBEDO = OUTPUT_IS_SRGB ? tint : tint * tint;
	// Mask the entire central sight picture, including the edges of large wisps.
	vec2 offset = SCREEN_UV - vec2(0.5);
	ALPHA = coverage * falloff * mote.w * smoothstep(0.0225, 0.1024, dot(offset, offset));
}
