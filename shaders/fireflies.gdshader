// Fireflies Shader (Drifting Blinking Lights) for Godot 4
// MIT License. Copyright (c) 2026 gennai (https://gennai.itch.io)
//
// Soft glowing fireflies that wander and blink, with no particle system. Put it on a
// MultiMeshInstance3D whose mesh is a QuadMesh of about 0.1 x 0.1, set the shader as Material
// Override, and scatter 40 to 200 instances through the area. Each instance gets its own
// wander path, speed and blink rhythm from its position, so they never move together. The
// quads always face the camera.
//
// drift_radius is how far each one wanders from where you put it. blink_speed and
// blink_sharpness control the rhythm: sharp makes short flashes with dark gaps, soft makes
// them breathe. size scales the glow. Values of intensity above 1 bloom when Glow is on. It
// is additive, so it needs a dark scene. No textures, and it looks the same in Forward+,
// Mobile and Compatibility. Remember to raise the MultiMeshInstance3D's extra cull margin
// by the drift radius so none of them pop out at the edge of the screen.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float effect_time;

group_uniforms motion;
// How far each firefly wanders from its spot, in metres.
uniform float drift_radius : hint_range(0.0, 4.0) = 0.8;
uniform float drift_speed : hint_range(0.0, 3.0) = 0.6;

group_uniforms blink;
uniform float blink_speed : hint_range(0.0, 6.0) = 1.4;
// 0 = a slow steady breath, 1 = short sharp flashes.
uniform float blink_sharpness : hint_range(0.0, 1.0) = 0.6;
// Lowest brightness between blinks.
uniform float min_glow : hint_range(0.0, 1.0) = 0.0;

group_uniforms look;
uniform vec4 color : source_color = vec4(0.75, 1.0, 0.25, 1.0);
uniform vec4 color_core : source_color = vec4(1.0, 1.0, 0.8, 1.0);
// Size of the glow, in metres.
uniform float size : hint_range(0.01, 1.0) = 0.22;
uniform float intensity : hint_range(0.0, 8.0) = 3.0;

varying float v_blink;

float ff_hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float a = ff_hash(o);
	float b = ff_hash(o + 17.3);
	float c = ff_hash(o + 41.9);
	float t = effect_time * drift_speed;
	vec3 d = vec3(sin(t * (0.6 + a) + c * 30.0) + 0.5 * sin(t * 1.7 + b * 20.0),
			0.6 * sin(t * (0.5 + b) + a * 25.0),
			cos(t * (0.55 + c) + b * 35.0) + 0.5 * sin(t * 1.3 + a * 15.0));
	vec3 centre = o + d * drift_radius * 0.6;
	mat4 bb = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(centre, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * bb;
	VERTEX *= size * 10.0;
	float s = 0.5 + 0.5 * sin(effect_time * blink_speed * (0.6 + a * 0.8) * 6.2832 * 0.5 + c * 60.0);
	s = mix(s, pow(s, 6.0), blink_sharpness);
	v_blink = mix(min_glow, 1.0, s);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float glow = exp(-r * r * 5.0);
	float core = exp(-r * r * 40.0);
	vec3 c = color.rgb * glow + color_core.rgb * core;
	float k = v_blink * smoothstep(1.0, 0.7, r);
	ALBEDO = c * intensity * k;
	ALPHA = clamp((glow + core) * k, 0.0, 1.0);
}
