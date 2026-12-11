// Atlas selection and trampling adapted from the user's supplied shader.
// Retains the prior wind concept (gennai, Grass Wind Shader, MIT).
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;
#include "res://shaders/pixel_palette.gdshaderinc"

uniform sampler2D main_texture : source_color, filter_nearest, repeat_disable;
uniform vec2 texture_count = vec2(4.0, 4.0);
uniform float tile_pixels = 48.0;
uniform float world_time = 0.0;
uniform float wind_strength : hint_range(0.0, 1.5) = 0.55;
uniform vec2 vegetation_wind = vec2(0.55, 0.19);
uniform vec3 leaf_light_direction=vec3(0.0,1.0,0.0);
uniform vec3 leaf_light_color : source_color=vec3(1.0,.9,.6);
uniform float leaf_light_energy=0.0;
uniform vec3 player_position;
uniform float player_active = 1.0;
// xz position, ground height, remaining strength
uniform vec4 trail_0 = vec4(0.0);
uniform vec4 trail_1 = vec4(0.0);
uniform vec4 trail_2 = vec4(0.0);
uniform vec4 trail_3 = vec4(0.0);

varying vec2 atlas_uv;
varying vec3 blade_color;
varying float blade_h;
varying float gust;

float hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),f.x),
		mix(hash2(i+vec2(0.0,1.0)),hash2(i+vec2(1.0,1.0)),f.x),f.y);
}
vec3 pressure_at(vec3 root, vec4 point) {
	vec2 d = root.xz - point.xy;
	float dist = length(d);
	float pressure = (1.0-smoothstep(0.15,1.05,dist))
		*(1.0-smoothstep(0.5,1.6,abs(root.y-point.z)))*point.w;
	return vec3(d/max(dist,0.12)*pressure,pressure);
}
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float h = clamp(UV.y,0.0,1.0);
	float wind_speed = length(vegetation_wind);
	vec2 wd = vegetation_wind / max(wind_speed,0.001);
	float phase = INSTANCE_CUSTOM.z * 6.283185;
	// Use the ambient wind to carry gust fronts across neighboring clumps.
	vec2 front = root.xz * 0.13 - vegetation_wind * world_time * 0.48;
	gust = smoothstep(0.24, 0.82, noise2(front));
	float flutter = sin(world_time * 3.6 + phase + gust * 2.8);
	float sway = (0.12 + gust * 0.50) * wind_strength * wind_speed;
	vec2 crosswind = vec2(-wd.y, wd.x);
	vec2 bend = wd * sway + crosswind * flutter * wind_strength * wind_speed * (0.025 + gust * 0.08);
	vec3 push = pressure_at(root,vec4(player_position.xz,player_position.y,player_active));
	vec3 p0 = pressure_at(root,trail_0);
	vec3 p1 = pressure_at(root,trail_1);
	vec3 p2 = pressure_at(root,trail_2);
	vec3 p3 = pressure_at(root,trail_3);
	if (p0.z > push.z) { push = p0; }
	if (p1.z > push.z) { push = p1; }
	if (p2.z > push.z) { push = p2; }
	if (p3.z > push.z) { push = p3; }
	float press = clamp(push.z,0.0,1.0);
	vec2 away = push.xy + wd*0.12*press;
	vec2 off = (bend*(1.0-press*0.72)+away*0.47)*h*h;
	VERTEX.y *= 1.0-press*0.72*h;
	VERTEX += inverse(mat3(MODEL_MATRIX))*vec3(off.x,0.0,off.y);
	// Instance custom channels select cells independently of vegetation tint.
	vec2 tile = clamp(floor(INSTANCE_CUSTOM.xy*texture_count),vec2(0.0),texture_count-vec2(1.0));
	vec2 local_uv = vec2(UV.x,1.0-UV.y);
	atlas_uv = (tile + mix(vec2(0.5/tile_pixels),vec2(1.0-0.5/tile_pixels),local_uv))/texture_count;
	blade_h = h;
	blade_color = COLOR.rgb;
}
void fragment() {
	vec4 texel = texture(main_texture,atlas_uv);
	if (texel.a < 0.5) { discard; }
	vec3 tint = mix(vec3(.67,.77,.60),blade_color*1.24,.66);
	ALBEDO = clamp(texel.rgb*tint*(0.87+blade_h*0.20)+vec3(.012,.022,.008)*gust*blade_h,vec3(0.0),vec3(1.0));
	vec3 world_n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz);
	float transmit=pow(max(0.0,dot(-world_n,leaf_light_direction)),2.0)*blade_h;
	EMISSION=ALBEDO*leaf_light_color*transmit*leaf_light_energy*.16;
	ALBEDO=lw_pixel_palette(ALBEDO);
	ROUGHNESS = 0.95;
}
