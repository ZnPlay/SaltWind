shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Each packed texture contains pigment, roughness and two normal components.
// UV is authored in metres. Keeping the pattern in map space avoids seams
// across the merged floor rectangles.
uniform sampler2D lime : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D travertine : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool street = true;
varying vec3 stone;
varying float height;
varying float horizontal;

void vertex() {
	stone = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	height = VERTEX.y;
	horizontal = abs(NORMAL.y);
}

void fragment() {
	bool paving = street && horizontal > 0.9;
	vec4 material = paving ? texture(travertine, UV / 5.76) : texture(lime, UV / (street ? 4.8 : 3.0));
	vec2 detail_uv = UV * vec2(0.37, 0.041);
	float runoff = texture(lime, detail_uv).r;
	float patina = 1.0;
	vec3 pigment = stone;
	if (street && !paving) {
		float foot = 1.0 - smoothstep(0.1, 1.27, height + 0.7 * (material.r - 0.7));
		float roof = smoothstep(3.25, 4.85, height - 2.0 * (runoff - 0.7));
		float damp = 1.0 - smoothstep(0.50, 0.81, runoff);
		patina -= 0.16 * foot + (0.10 + 0.26 * damp) * roof;
		pigment = mix(pigment, vec3(0.40, 0.29, 0.18), damp * foot * 0.26);
	}
	float grain = street ? 0.53 : 0.32;
	float shade = 1.0 + grain * (material.r - 0.73) + 0.10 * (runoff - 0.73);
	ALBEDO = pigment * (OUTPUT_IS_SRGB ? sqrt(shade * patina) : shade * patina);
	ROUGHNESS = material.g;
	SPECULAR = 0.28;
	NORMAL_MAP = vec3(material.ba, 1.0);
	NORMAL_MAP_DEPTH = street ? 0.96 : 0.48;
}
