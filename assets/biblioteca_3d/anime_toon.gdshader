// Olime Road A4.1 — Shader toon anime compartilhado (familia unica, coesao VIS-01).
// Bandas de luz 2-3 degraus com terminador suave, sombra quente (nunca preto
// cinzento), rim sutil e luz de topo. AO assado entra com contraste reduzido
// (grounding suave); normal map com influencia suavizada (relevo pintado).
// Compativel com Compatibility/Mobile (moto g04s) e Forward+.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform float normal_strength : hint_range(0.0, 1.0) = 0.45;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.5;
uniform float roughness_flat : hint_range(0.0, 1.0) = 0.9;
uniform float metallic_amount : hint_range(0.0, 1.0) = 0.0;
uniform float spec_amount : hint_range(0.0, 1.0) = 0.15;
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.0;
uniform bool use_triplanar = false;
uniform bool ao_on_uv2 = false;
uniform float triplanar_scale : hint_range(0.05, 4.0) = 0.5;
// rampa toon
uniform vec3 shadow_tint : source_color = vec3(0.60, 0.47, 0.43);
uniform float band_shadow_end : hint_range(0.0, 1.0) = 0.32;
uniform float band_mid_end : hint_range(0.0, 1.0) = 0.68;
uniform float band_softness : hint_range(0.01, 0.4) = 0.09;
uniform float mid_level : hint_range(0.0, 1.0) = 0.72;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.18;
uniform vec3 rim_color : source_color = vec3(1.0, 0.95, 0.80);
uniform float top_light_strength : hint_range(0.0, 1.0) = 0.12;
uniform vec3 top_light_color : source_color = vec3(1.0, 0.98, 0.82);
// A5: fade de copa perto do jogador (camera top-down nao pode esconder o
// personagem sob a copa). fade_radius=0 desliga; dither por pixel.
uniform vec2 fade_center = vec2(0.0);
uniform float fade_radius : hint_range(0.0, 12.0) = 0.0;
uniform float fade_min_y = 0.0;

varying vec3 wpos;
varying vec3 wnormal;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec4 tri_sample(sampler2D t, vec3 p, vec3 n, float s) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	return texture(t, p.xz * s) * w.y + texture(t, p.xy * s) * w.z + texture(t, p.zy * s) * w.x;
}

void fragment() {
	if (fade_radius > 0.01 && wpos.y > fade_min_y) {
		float fd = distance(wpos.xz, fade_center);
		float keep = smoothstep(fade_radius * 0.5, fade_radius, fd);
		float dither = fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453);
		if (dither > keep) discard;
	}
	vec3 wn = normalize(wnormal);
	vec4 alb;
	vec3 nrm;
	float ao;
	float rgh;
	if (use_triplanar) {
		alb = tri_sample(albedo_tex, wpos, wn, triplanar_scale);
		nrm = tri_sample(normal_tex, wpos, wn, triplanar_scale).rgb;
		ao = tri_sample(ao_tex, wpos, wn, triplanar_scale).r;
		rgh = tri_sample(rough_tex, wpos, wn, triplanar_scale).r;
	} else {
		// importador glTF do Godot poe o texcoord do baseColor no canal UV;
		// o canal UV2 (quando existe) e o UV de bake (AO).
		alb = texture(albedo_tex, UV);
		nrm = texture(normal_tex, UV).rgb;
		ao = texture(ao_tex, ao_on_uv2 ? UV2 : UV).r;
		rgh = texture(rough_tex, UV).r;
	}
	alb *= albedo_tint;
	if (alpha_scissor > 0.001 && alb.a < alpha_scissor) discard;
	ALBEDO = alb.rgb;
	ALPHA = alb.a;
	// scissor sempre ativo: mantem o material na passagem opaca (sem ALPHA
	// "solto" as malhas GLB somem na fila transparente no Compatibility)
	ALPHA_SCISSOR_THRESHOLD = max(alpha_scissor, 0.001);
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = normal_strength;
	AO = mix(1.0, ao, ao_strength);
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = mix(roughness_flat, rgh, 0.25);
	METALLIC = metallic_amount;
	SPECULAR = mix(spec_amount, 0.5, metallic_amount);
	// rim sutil + luz de topo (faces voltadas p/ cima ganham brilho quente)
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float top = clamp(wn.y, 0.0, 1.0);
	EMISSION = rim_color * rim * rim_strength * 0.35
		+ top_light_color * top * top * top_light_strength * 0.15;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float b1 = smoothstep(band_shadow_end - band_softness, band_shadow_end + band_softness, ndl);
	float b2 = smoothstep(band_mid_end - band_softness, band_mid_end + band_softness, ndl);
	float band = mix(mix(0.0, mid_level, b1), 1.0, b2);
	vec3 ramp = mix(shadow_tint, vec3(1.0), band);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * ramp * 0.9;
	// especular minimo e controlado (metal anime: brilho curto)
	vec3 hv = normalize(LIGHT + VIEW);
	float spec = pow(clamp(dot(NORMAL, hv), 0.0, 1.0), 48.0) * mix(spec_amount, 0.5, metallic_amount) * 0.35;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec * band;
}
