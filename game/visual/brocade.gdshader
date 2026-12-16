shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// The vertex alpha channel is a glow mask for the sewn-in prisms.
// A small soft rim keeps team colors legible in the shaded alleys.
varying vec3 dye;
varying float prism;
void vertex() {
	dye = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	prism = 1.0 - COLOR.a;
}

void fragment() {
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = dye;
	ROUGHNESS = 0.74 - 0.44 * prism;
	SPECULAR = 0.30;
	EMISSION = dye * (0.23 + 0.065 * dye.r + 0.7 * prism + edge * edge * 0.12);
}
