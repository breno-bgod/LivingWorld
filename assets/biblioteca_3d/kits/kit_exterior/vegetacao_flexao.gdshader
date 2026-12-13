// Olime Road A4 — Vegetation parting/bend shader (grass + brush patches).
//
// CONTRACT (A5/A8 integration):
//   Who writes pushers: gameplay code (player, NPCs, animals) each frame writes
//   up to 8 pusher slots on the shared ShaderMaterial(s). Slot layout (vec4):
//     xy = pusher world XZ position (metres)
//     z  = pusher radius (metres, falloff reaches 0 at this distance)
//     w  = strength 0..1 (0 = inactive slot)
//   Unused slots must have w = 0.
//   Scaling path: 8 uniform slots cover the pilot + near-field gameplay. For
//   A5/A8 crowds, replace the uniform array with a small data texture
//   (e.g. 64x1 RGBAF, one texel per pusher) sampled in the vertex shader;
//   the bend math below stays identical. Documented in the asset tech sheets.
//   Perf: 8 distance tests + 1 sin per vertex; no per-frame CPU cost beyond
//   writing the uniform array once per frame. MultiMesh instances share the
//   material, so one uniform write bends every instance.
//
// Bend model: displacement away from pusher, magnitude proportional to
// smoothstep falloff by distance x (height factor)^2 so tips bend most and
// bases stay planted. Recovery is stateless (bend follows pusher distance);
// a small TIME wobble scaled by recent bend gives a springy settle. Wind sway
// is a secondary low-amplitude term sharing world position phase.
// A4.1: mesma dobra, sombreamento toon anime (bandas + sombra quente verde)
// e pontas mais claras (amarelo-verde) p/ leitura de copa/grama em camadas.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform vec4 pushers[8];
uniform float bend_strength : hint_range(0.0, 2.0) = 1.0;   // 1.0 grass, 0.3 brush
uniform float max_bend : hint_range(0.0, 1.5) = 0.55;       // metres at full strength
uniform float bend_height_ref : hint_range(0.1, 3.0) = 0.5; // local Y of "full tip"
uniform float wind_strength : hint_range(0.0, 0.3) = 0.05;
uniform float wind_speed : hint_range(0.0, 5.0) = 1.6;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.45; // 0 = opaque material
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform vec3 shadow_tint : source_color = vec3(0.40, 0.52, 0.32);
uniform float band_shadow_end : hint_range(0.0, 1.0) = 0.30;
uniform float band_mid_end : hint_range(0.0, 1.0) = 0.66;
uniform float band_softness : hint_range(0.01, 0.4) = 0.10;
uniform float tip_light : hint_range(0.0, 1.0) = 0.35;

varying float v_bend;
varying float v_hf;
varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float hf = clamp(VERTEX.y / bend_height_ref, 0.0, 1.0);
	float hf2 = hf * hf;
	vec2 offset = vec2(0.0);
	float total_bend = 0.0;
	for (int i = 0; i < 8; i++) {
		vec4 p = pushers[i];
		if (p.w <= 0.001) continue;
		vec2 delta = world_pos.xz - p.xy;
		float dist = length(delta);
		float fall = smoothstep(p.z, 0.0, dist) * p.w;
		if (fall <= 0.001) continue;
		vec2 dir = dist > 0.001 ? delta / dist : vec2(1.0, 0.0);
		offset += dir * fall * max_bend * bend_strength * hf2;
		total_bend += fall;
	}
	// springy settle wobble while recently bent + gentle wind sway
	float wobble = sin(TIME * 7.0 + world_pos.x * 2.1 + world_pos.z * 1.7) * 0.06 * clamp(total_bend, 0.0, 1.0);
	offset += vec2(wobble) * hf2;
	offset.x += sin(TIME * wind_speed + world_pos.x * 0.8 + world_pos.z * 0.6) * wind_strength * hf2;
	offset.y += cos(TIME * wind_speed * 0.83 + world_pos.z * 0.9) * wind_strength * 0.6 * hf2;
	float droop = clamp(total_bend, 0.0, 1.0) * max_bend * bend_strength * hf2 * 0.35;
	vec3 bent_world = world_pos + vec3(offset.x, -droop, offset.y);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(bent_world, 1.0)).xyz;
	v_bend = clamp(total_bend, 0.0, 1.0);
	v_hf = hf;
}

void fragment() {
	vec4 alb = texture(albedo_tex, UV) * albedo_tint * v_tint;
	if (alpha_scissor > 0.001 && alb.a < alpha_scissor) discard;
	// pontas puxam p/ amarelo-verde (camada de luz da copa/grama anime)
	alb.rgb = mix(alb.rgb, alb.rgb * vec3(1.18, 1.22, 0.82), v_hf * tip_light);
	ALBEDO = alb.rgb;
	ALPHA = alb.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = 0.35;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float b1 = smoothstep(band_shadow_end - band_softness, band_shadow_end + band_softness, ndl);
	float b2 = smoothstep(band_mid_end - band_softness, band_mid_end + band_softness, ndl);
	float band = mix(mix(0.0, 0.7, b1), 1.0, b2);
	vec3 ramp = mix(shadow_tint, vec3(1.0), band);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * ramp * 0.9;
}
