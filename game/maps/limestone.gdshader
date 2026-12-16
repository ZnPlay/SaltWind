shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 axis;

void vertex() {
	world = VERTEX;
	axis = abs(NORMAL);
}

void fragment() {
	bool paving = axis.y > 0.9;
	vec2 uv = paving ? world.xz : vec2(axis.x > 0.9 ? world.z : world.x, world.y);
	float pigment = texture(grain, uv / 5.2).r;
	float grains = texture(grain, uv * 1.64).r;
	float tone = 0.91 + 0.13 * pigment + 0.07 * grains;
	if (paving) {
		vec2 p = uv / vec2(1.60, 0.86);
		p.x += mod(floor(p.y), 2.0) * 0.5;
		vec2 seam = abs(fract(p + (pigment - 0.5) * 0.023) - 0.5);
		float line = smoothstep(0.473, 0.499, max(seam.x, seam.y));
		float fade = 1.0 - smoothstep(5.0, 15.0, length(VERTEX));
		tone -= line * fade * 0.14;
	} else {
		tone -= 0.12 * (1.0 - smoothstep(0.0, 1.4, world.y + grains * 0.22));
		tone -= 0.10 * smoothstep(4.45, 4.88, world.y);
	}
	vec3 base = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ALBEDO = base * tone;
	ROUGHNESS = 1.0;
}
