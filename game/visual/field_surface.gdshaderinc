#include "res://game/maps/daylight.gdshaderinc"

// One opaque surface per joint. Alpha selects woven fabric, hide, worn metal,
// coated glass, printing or a diode. The texture carries three scan channels.
uniform sampler2D weave : repeat_enable, filter_linear_mipmap;
uniform sampler2D stamps : repeat_disable, filter_linear_mipmap;
#ifdef FITTED_GLOVE
uniform sampler2D tailoring : repeat_disable, filter_linear_mipmap;
#endif
varying vec3 world;
varying vec3 orientation;
varying vec4 dye;

void vertex() {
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
	float coarse = (fiber.r-0.91)*2.6 + (fiber.g-0.51)*0.83;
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
		coarse = (fiber.g-0.51)*1.63;
		spec = clamp(0.19 + coarse*0.71,0.085,0.48);
		pigment += vec3(0.27,0.25,0.21)*smoothstep(0.625,0.82,fiber.g);
	} else if (a < 0.88) {
		spec = 0.076;
#ifdef FITTED_GLOVE
		float leather = texture(tailoring,UV2).r;
		pigment *= 1.59 * leather;
		spec *= 1.40 - leather;
#endif
		coarse = (fiber.b-0.45)*1.58;
	} else if (a < 0.96) {
		float dye_strip = smoothstep(0.535,0.562,fiber.g);
		float dark = 1. - smoothstep(0.405,0.43,fiber.b);
		coarse = 0.62 * coarse + 0.14*dye_strip - dark*0.15;
		pigment += vec3(0.026,0.023,0.019) * dye_strip;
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
