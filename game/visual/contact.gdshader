shader_type spatial;
render_mode unshaded, depth_draw_never;

// Single ground card for both presets. On low, project a short soft silhouette
// along the baked sun direction, attenuated by the street's actual exposure.
uniform sampler2D district : repeat_disable, filter_linear_mipmap;
uniform float projection : hint_range(0,1) = 1.0;
varying vec2 offset;
varying float exposure;
varying float height;

void vertex() {
	vec2 origin = MODEL_MATRIX[3].xz;
	offset = VERTEX.xz;
	height = length(MODEL_MATRIX[2].xyz);
	exposure = textureLod(district, (origin + vec2(0.0, 20.0)) / vec2(112.0, 120.0), 1.0).a * projection;
}

void fragment() {
	float contact = 1.0 - smoothstep(0.15,0.405,length(vec2(offset.x,offset.y*height)));
	float d = offset.y;
	float r = 0.178 + 0.094 * smoothstep(0.45,0.93,d) - 0.119*smoothstep(1.24,1.52,d);
	float round_end = d - clamp(d,0.0,1.415);
	float cast = 1.0 - smoothstep(r-0.065,r+0.115,length(vec2(offset.x,round_end)));
	ALBEDO = OUTPUT_IS_SRGB ? vec3(0.07,0.066,0.070) : vec3(0.007);
	ALPHA = max(0.47*contact, exposure * cast * 0.38);
}
