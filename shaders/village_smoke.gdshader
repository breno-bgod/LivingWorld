// Smoke Column Shader (Rising Billboard Smoke) for Godot 4
// MIT License. Copyright (c) 2026 gennai (https://gennai.itch.io)
//
// A column of smoke on one quad that turns to face the camera and stays upright. Put it on a
// MeshInstance3D with a QuadMesh of about 2 x 3 as Material Override, with the bottom edge
// at the source (a chimney, a campfire, a wreck, a smoke grenade). The smoke rises from the
// bottom, swirls, widens and thins out toward the top. Overlap two or three quads with
// different seeds for a fuller plume.
//
// It is lit by a made-up light: light_direction decides which side of every puff is bright, so
// the smoke has volume without reading scene lights. ember_color adds a warm glow at the
// base, like a fire underneath (set ember_strength to 0 for plain smoke). speed, turbulence
// and spread control how it moves. density sets how solid it looks. No textures, and it looks
// the same in Forward+, Mobile and Compatibility.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float effect_time;

group_uniforms motion;
// Speed the smoke rises.
uniform float speed : hint_range(0.0, 3.0) = 0.7;
// How much the smoke swirls sideways.
uniform float turbulence : hint_range(0.0, 2.0) = 1.0;
// How much the column widens going up.
uniform float spread : hint_range(0.0, 2.0) = 0.9;
// Width of the column at the bottom, as a fraction of the quad width.
uniform float width : hint_range(0.1, 1.0) = 0.4;
// Changes the pattern so two columns do not match.
uniform float seed : hint_range(0.0, 100.0) = 0.0;

group_uniforms look;
// How solid the smoke is. Lower is thinner.
uniform float density : hint_range(0.1, 3.0) = 1.4;
// Size of the puffs. Higher is finer.
uniform float puff_scale : hint_range(0.5, 4.0) = 1.6;
uniform vec4 color_dark : source_color = vec4(0.04, 0.045, 0.055, 1.0);
uniform vec4 color_light : source_color = vec4(0.55, 0.57, 0.62, 1.0);
// Direction of the made-up light on the quad (x right, y up).
uniform vec2 light_direction = vec2(-0.6, 0.8);
// Warm glow at the base, like a fire below.
uniform vec4 ember_color : source_color = vec4(1.0, 0.4, 0.08, 1.0);
uniform float ember_strength : hint_range(0.0, 4.0) = 1.5;
// Fades the smoke out when the camera comes close, in metres. 0 = off.
uniform float near_fade : hint_range(0.0, 3.0) = 0.5;

varying float v_dist;

float sm_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float sm_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sm_hash(i), sm_hash(i + vec2(1.0, 0.0)), f.x),
			mix(sm_hash(i + vec2(0.0, 1.0)), sm_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float sm_fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int o = 0; o < 4; o++) {
		s += sm_noise(p) * a;
		p = p * 2.02 + 13.7;
		a *= 0.5;
	}
	return s / 0.9375;
}

void vertex() {
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 right = normalize(cross(up, INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = cross(right, up);
	mat4 bb = mat4(vec4(right * length(MODEL_MATRIX[0].xyz), 0.0),
			vec4(up * length(MODEL_MATRIX[1].xyz), 0.0),
			vec4(fwd * length(MODEL_MATRIX[2].xyz), 0.0),
			MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * bb;
	v_dist = length((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - INV_VIEW_MATRIX[3].xyz);
}

float sm_field(vec2 uv, float t, float s) {
	// uv.x is -1..1 across the quad, uv.y is 0 at the bottom and 1 at the top.
	vec2 q = vec2(uv.x * puff_scale * 1.3 + s, uv.y * puff_scale * 1.6 - t);
	vec2 w = vec2(sm_fbm(q * 0.8 + vec2(0.0, 3.0)), sm_fbm(q * 0.8 + vec2(8.0, -t * 0.4)));
	q += (w - 0.5) * 1.6 * turbulence;
	float n = sm_fbm(q);
	float half_w = width * (0.6 + uv.y * spread * 1.1) + 0.03;
	float lateral = 1.0 - abs(uv.x + (w.x - 0.5) * 0.4 * uv.y * turbulence) / half_w;
	float vert = smoothstep(0.0, 0.06, uv.y) * (1.0 - smoothstep(0.55, 1.0, uv.y));
	return clamp((n * 1.25 - 0.18 + lateral * 0.8 - 0.55) * 1.6, 0.0, 1.0) * vert;
}

void fragment() {
	vec2 uv = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float t = effect_time * speed;
	float s = seed * 1.31;
	float d = sm_field(uv, t, s);
	vec2 l = normalize(light_direction + vec2(0.0001)) * 0.08;
	float d2 = sm_field(uv + l, t, s);
	float lit = clamp(0.55 + (d - d2) * 5.0, 0.0, 1.0);
	vec3 col = mix(color_dark.rgb, color_light.rgb, lit * (0.4 + 0.6 * d));
	float ember = exp(-uv.y * 5.0) * ember_strength * smoothstep(0.0, 1.0, d * 1.5);
	col += ember_color.rgb * ember;
	float nf = near_fade > 0.0 ? clamp((v_dist - near_fade) / near_fade, 0.0, 1.0) : 1.0;
	ALBEDO = col;
	ALPHA = clamp(d * density, 0.0, 1.0) * nf;
}
