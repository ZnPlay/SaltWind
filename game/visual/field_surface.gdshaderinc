#include "res://game/maps/daylight.gdshaderinc"

// One opaque surface per joint. Alpha selects woven fabric, hide, worn metal,
// coated glass, printing or a diode. The texture carries three scan channels.
uniform sampler2D weave : repeat_enable, filter_linear_mipmap;
uniform sampler2D stamps : repeat_disable, filter_linear_mipmap;
#ifdef FITTED_GLOVE
uniform sampler2D tailoring : repeat_disable, filter_linear_mipmap;
#endif
#ifdef MOVING_MAGAZINE
instance uniform vec3 magazine_shift = vec3(0.0);
instance uniform vec2 bolt_turn = vec2(1.0, 0.0);
instance uniform vec3 bolt_shift = vec3(0.0);
#endif
varying vec3 world;
varying vec3 orientation;
varying vec4 dye;

void vertex() {
#ifdef MOVING_MAGAZINE
	// X marks the magazine. Y rotates and translates the SR-5 handle.
	VERTEX += UV2.x * magazine_shift;
	if (UV2.y > 0.5) {
		mat2 turn = mat2(bolt_turn, vec2(-bolt_turn.y, bolt_turn.x));
		VERTEX.xy = turn * VERTEX.xy;
		VERTEX += bolt_shift;
		NORMAL.xy = turn * NORMAL.xy;
	}
#endif
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	orientation = MODEL_NORMAL_MATRIX * NORMAL;
	dye = COLOR;
}

void fragment() {
	vec3 n = normalize(orientation);
	float a = dye.a;
	vec3 pigment = dye.rgb;
	vec3 fiber = texture(weave,UV,-0.42).rgb;
	float spec = 0.024;
	float coarse = (fiber.r-0.91)*1.84 + (fiber.g-0.51)*0.63;
	float grazing = 1.0 - clamp(dot(NORMAL,VIEW),0.,1.);
	float edge = grazing*grazing;
	if (a < 0.23) {
		if (a > 0.10) {
			pigment *= texture(stamps,UV).rgb;
		}
		coarse = 0.0;
	} else if (a < 0.41) {
		spec = 0.40;
		coarse = (fiber.b-0.45)*0.28;
		pigment += vec3(0.13,0.18,0.20) * max(n.y+0.29,0.);
	} else if (a < 0.64) {
		// Chips catch light on grazing edges. Keep broad receiver panels
		// quiet and use the same sample for roughness and finish.
		coarse = (fiber.g-0.51)*1.02;
		float wear = smoothstep(0.65,0.84,fiber.g);
		spec = clamp(0.16 + coarse*0.46 + wear*0.12,0.08,0.42);
		pigment += vec3(0.23,0.21,0.18) * (0.31 + 0.69*edge) * wear;
	} else if (a < 0.88) {
		spec = 0.076;
#ifdef FITTED_GLOVE
		float leather = texture(tailoring,UV2).r;
		pigment *= 1.56 * leather;
		spec = 0.038 + 0.115 * leather;
		coarse = (fiber.b-0.45)*1.24 + (fiber.r-0.91)*0.32;
#else
		coarse = (fiber.b-0.45)*1.36;
#endif
	} else if (a < 0.96) {
		float dye_strip = smoothstep(0.535,0.562,fiber.g);
		float dark = 1. - smoothstep(0.405,0.43,fiber.b);
		coarse = 0.60 * coarse + 0.085*dye_strip - dark*0.12;
		pigment += vec3(0.014,0.013,0.011) * dye_strip;
	}
	float clear = sunlight(world);
	vec3 v = normalize(CAMERA_POSITION_WORLD-world);
	float h = max(dot(n,normalize(v+DAY)),0.0);
	float sheen = h*h;
	sheen *= sheen;
	sheen *= sheen;
	sheen *= sheen;
	float sky = max(0.0,n.y*0.56+0.44);
	vec3 rim = vec3(0.79,0.88,1.0) * (0.12 + sky) * (0.09 + 0.62*edge);
	vec3 polished = (rim + clear * sheen * vec3(1.45,1.32,1.05))*spec;
	vec3 tone = pigment * (1.0+coarse)*afternoon(n,clear) + polished;
	if (a < 0.10) tone = pigment * 1.28;
	ALBEDO = display_to_scene(tone);
}
