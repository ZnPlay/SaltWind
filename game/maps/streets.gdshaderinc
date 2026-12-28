#include "res://game/maps/daylight.gdshaderinc"
uniform sampler2D lime : repeat_enable, filter_linear_mipmap;
uniform sampler2D plaster : repeat_enable, filter_linear_mipmap;
uniform sampler2D setts : repeat_enable, filter_linear_mipmap;
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform sampler2D district : repeat_disable, filter_linear_mipmap;
#ifdef RELIEF
uniform sampler2D lime_normal : repeat_enable, filter_linear_mipmap;
uniform sampler2D sett_normal : repeat_enable, filter_linear_mipmap;
#endif
varying vec3 world;
// Flat masonry faces share a normal across all vertices. On Low the
// sky and sun factors can be interpolated instead of rebuilt per pixel.
varying vec3 surface;
varying vec3 tint;

void vertex() {
	world = VERTEX;
	surface = vec3(NORMAL.y, light_factors(NORMAL));
	tint = COLOR.rgb;
}

void fragment() {
	vec3 paint;
	float lit;
	if (surface.x > 0.99) {
		vec2 spot = (world.xz + vec2(0.0, 20.0)) / vec2(112.0, 120.0);
		vec4 wear = texture(district, spot);
		lit = wear.a;
		vec2 uv = UV / 3.42;
#ifdef RELIEF
		vec3 blocks = texture(setts, uv, -0.72).rgb;
		vec3 grit = texture(dust, UV / 3.84, -0.46).rgb;
#else
		// Let derivatives select the native mip on bandwidth-limited GPUs.
		vec3 blocks = texture(setts, uv).rgb;
		vec3 grit = texture(dust, UV / 3.84).rgb;
#endif
		float path = smoothstep(0.32, 0.67, wear.r + (grit.g - 0.48) * 1.24);
		paint = mix(blocks * vec3(1.06,1.065,1.10), grit * 1.14, path);
		paint *= (0.52 + 0.48 * wear.g) * (0.84 + wear.b * 0.30);
#ifdef RELIEF
		NORMAL_MAP = texture(sett_normal, uv).rgb;
		NORMAL_MAP_DEPTH = 0.68 * (1.0 - path);
		ROUGHNESS = mix(0.76, 0.91, path);
#endif
	} else {
		// Grime near the roofline and spalled lime along the ground. Two
		// different repeat lengths break up large uniform bays.
#ifndef RELIEF
		lit = sunlight(world);
#endif
		vec2 uv = UV / 2.62;
		vec3 render = texture(plaster, UV * vec2(0.178, 0.16)).rgb;
		vec3 chips = texture(lime, uv).rgb;
		float streak = render.r - render.b;
		float y = world.y + (render.g - 0.52) * 2.3;
		float salt = 1.0 - smoothstep(0.05, 1.30, y);
		float roof = smoothstep(3.98, 5.16, y);
		float weather = smoothstep(0.20,0.74, chips.g - render.g + 0.27);
		vec3 wall = mix(render * 1.33, chips * 0.95, 0.25 + 0.36 * salt + 0.23 * weather);
		paint = wall * tint * (1.14 - 0.23 * salt - 0.17 * roof - streak * 0.27);
#ifdef RELIEF
		NORMAL_MAP = texture(lime_normal, uv).rgb;
		NORMAL_MAP_DEPTH = 0.32 + salt * 0.35;
		ROUGHNESS = 0.92;
#endif
	}
#ifdef RELIEF
	ALBEDO = display_to_scene(paint);
#else
	ALBEDO = display_to_scene(paint * afternoon_light(surface.yz, lit));
#endif
}
