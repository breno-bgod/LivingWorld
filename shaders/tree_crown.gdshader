shader_type spatial;
render_mode diffuse_toon, specular_disabled;
#include "res://shaders/pixel_palette.gdshaderinc"

uniform vec4 leaf_color : source_color = vec4(.33, .46, .27, 1.0);
uniform bool small_plant = false;
uniform vec2 plant_wind = vec2(0.0);
uniform float plant_clock = 0.0;
varying vec3 crown_position;
varying float top_light;

float leaf_hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * .1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float leaf_patches(vec2 point) {
	vec2 cell = floor(point);
	vec2 uv = fract(point);
	uv = uv * uv * (3.0 - 2.0 * uv);
	return mix(
		mix(leaf_hash(cell), leaf_hash(cell + vec2(1.0, 0.0)), uv.x),
		mix(leaf_hash(cell + vec2(0.0, 1.0)), leaf_hash(cell + vec2(1.0, 1.0)), uv.x),
		uv.y
	);
}

void vertex() {
	crown_position = VERTEX;
	top_light = smoothstep(-.25, .95, NORMAL.y);
	if (small_plant) {
		vec3 origin = MODEL_MATRIX[3].xyz;
		float wave = sin(plant_clock * 2.1 + dot(origin.xz, vec2(.43,.71)));
		float bend = clamp(VERTEX.y,0.0,1.0);
		vec3 wind = vec3(plant_wind.x, 0.0, plant_wind.y);
		VERTEX += inverse(mat3(MODEL_MATRIX)) * wind * (.034 + wave * .022) * bend * bend;
	}
}

void fragment() {
	vec2 coordinates = crown_position.xz + vec2(.37, -.63) * crown_position.y;
	float large_patch = smoothstep(.26, .72, leaf_patches(coordinates * 3.2));
	float fine_patch = smoothstep(.48, .77, leaf_patches(coordinates * 17.0));
	vec3 base = leaf_color.rgb * (.66 + .25 * top_light + .18 * large_patch);
	vec3 lit = vec3(.12, .13, .044) * (fine_patch * .48 + large_patch * .52) * top_light;
	ALBEDO = lw_pixel_palette(base + lit);
	ROUGHNESS = .94;
}
