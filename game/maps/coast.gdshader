shader_type sky;

// Sun-bleached horizon, dry upper air and long, still bands of cloud.
// No time uniform, so the radiance texture stays cached.
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 zenith : source_color = vec3(0.18, 0.48, 0.68);
uniform vec3 haze : source_color = vec3(0.98, 0.88, 0.72);
uniform vec3 azure : source_color = vec3(0.52, 0.77, 0.85);
uniform vec3 foam : source_color = vec3(1.0, 0.96, 0.85);

void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 air = mix(haze, azure, smoothstep(-0.045, 0.21, h));
	air = mix(air, zenith, smoothstep(0.08, 0.83, h));
	vec2 uv = EYEDIR.xz * vec2(0.24, 0.46) / (h + 0.14);
	float mist = texture(cloud, uv).r + 0.33 * texture(cloud, uv * 2.3).r;
	float veil = smoothstep(0.99, 1.19, mist) * smoothstep(0.075, 0.34, h);
	air = mix(air, foam, 0.49 * veil);
	if (LIGHT0_ENABLED) {
		float facing = max(0.0, dot(EYEDIR, LIGHT0_DIRECTION));
		air += foam * (0.46 * pow(facing, 14.0) + 0.68 * pow(facing, 170.0));
		air = mix(air, foam * 3.0, smoothstep(0.99964, 0.99976, facing));
	}
	COLOR = air;
}
