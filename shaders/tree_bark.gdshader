shader_type spatial;
render_mode diffuse_toon, specular_disabled;
#include "res://shaders/pixel_palette.gdshaderinc"

uniform vec4 bark_color : source_color = vec4(.32,.23,.15,1.0);
uniform bool cut_ends = false;
varying vec3 bark_pos;
varying float end_face;

void vertex() {
	bark_pos = VERTEX;
	end_face = abs(NORMAL.y);
}

void fragment() {
	float groove = sin(UV.x * 75.398 + sin(UV.y * 10.0) * 1.4 + sin(UV.y * 23.0) * .42);
	float fine = sin(UV.x * 182.21 + sin(UV.y * 36.0) * .55);
	float tone = .90 + groove * .085 + fine * .043;
	vec3 color = bark_color.rgb * mix(tone, floor(tone * 16.0 + .5) / 16.0, .4);
	if (cut_ends && end_face > .99) {
		vec2 p = bark_pos.xz + vec2(.025, -.014);
		float distance_to_center = length(p);
		float rings = sin(distance_to_center * 100.0 + sin(atan(p.y, p.x) * 4.0) * .78);
		vec3 cut = mix(bark_color.rgb, vec3(.76, .57, .32), .69);
		color = cut * (1.0 - smoothstep(.17, .86, rings) * .20);
	}
	ALBEDO = lw_pixel_palette(color);
	ROUGHNESS = .98;
}
