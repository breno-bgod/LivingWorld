// Olime Road A4.1 — chao anime: mesmo blend por splat da v2, com rampa toon,
// paleta saturada por camada, normais suavizadas e AO de contraste reduzido.
// Camadas: grama (base) / terra (splat R) / areia (splat G) / ladrilho (splat B) / rocha (splat A).
// Splat RGBA gerado por script a partir dos campos de layout (estrada, margem, pad) —
// nunca pintado a mao. Blend: pesos do splat + quebra por ruido em 2 escalas + height-blend.
// Novidades vs PoC: canal A (rocha), faixa de areia umida junto a linha d'agua,
// nucleo compactado da estrada, variacao larga de tom da grama, AO mestre por camada.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;

uniform sampler2D splat : filter_linear, repeat_disable;
uniform vec2 patch_origin = vec2(-20.0, -20.0);
uniform vec2 patch_size = vec2(40.0, 40.0);
uniform float uv_scale = 0.5;
uniform float blend_sharpness : hint_range(1.0, 40.0) = 14.0;
uniform float noise_breakup : hint_range(0.0, 1.0) = 0.55;
uniform float water_level = -0.12;
uniform float wet_band : hint_range(0.01, 1.0) = 0.22;
// paleta anime por camada (multiplicadores sobre os albedos repintados)
uniform vec3 tint_grama : source_color = vec3(0.93, 1.03, 0.87);
uniform vec3 tint_terra : source_color = vec3(1.06, 1.0, 0.90);
uniform vec3 tint_areia : source_color = vec3(1.03, 1.02, 0.95);
uniform vec3 tint_ladrilho : source_color = vec3(1.04, 1.0, 0.94);
uniform vec3 tint_rocha : source_color = vec3(1.04, 1.00, 0.96);
uniform vec3 shadow_tint : source_color = vec3(0.58, 0.50, 0.42);
uniform float band_softness : hint_range(0.01, 0.4) = 0.12;

uniform sampler2D grama_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D rocha_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rocha_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D rocha_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D rocha_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D rocha_ao : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying vec3 wnormal;

float hash2(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * 0.1031);
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}
float noise2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x),
		mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// triplanar simples (XZ dominante no chao; mistura XY/ZY por inclinacao)
vec4 tri(sampler2D t, vec3 p, vec3 n, float s) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec4 xz = texture(t, p.xz * s);
	vec4 xy = texture(t, p.xy * s);
	vec4 zy = texture(t, p.zy * s);
	return xz * w.y + xy * w.z + zy * w.x;
}

void fragment() {
	vec3 n = normalize(wnormal);
	vec2 suv = (wpos.xz - patch_origin) / patch_size;
	vec4 sp = texture(splat, suv);
	// quebra por ruido em 2 escalas: bordas organicas ("mato comido misturado com terra")
	float nz = noise2(wpos.xz * 1.7) * 0.6 + noise2(wpos.xz * 5.3) * 0.4;
	// pesos: grama base, terra R, areia G, ladrilho B, rocha A
	vec4 w4 = vec4(1.0, sp.r, sp.g, sp.b);
	float w_rocha = sp.a;
	w4.yzw += (nz - 0.5) * noise_breakup * step(0.02, sp.rgb);
	w_rocha += (nz - 0.5) * noise_breakup * step(0.02, sp.a);
	w4.x -= max(max(sp.r, sp.g), max(sp.b, sp.a)) * 0.85;
	// rocha tambem por inclinacao (encostas do patch ondulado)
	float slope = 1.0 - n.y;
	w_rocha += smoothstep(0.18, 0.45, slope) * 0.8;
	w4 = clamp(w4, 0.0, 1.0);
	w_rocha = clamp(w_rocha, 0.0, 1.0);
	// height-blend (a camada mais alta vence nas transicoes, sem costura dura)
	float h0 = tri(grama_height, wpos, n, uv_scale).r;
	float h1 = tri(terra_height, wpos, n, uv_scale).r;
	float h2 = tri(areia_height, wpos, n, uv_scale).r;
	float h3 = tri(ladrilho_height, wpos, n, uv_scale).r;
	float h4 = tri(rocha_height, wpos, n, uv_scale).r;
	float d0 = w4.x + h0;
	float d1 = w4.y + h1;
	float d2 = w4.z + h2;
	float d3 = w4.w + h3;
	float d4 = w_rocha + h4;
	float mx = max(max(d0, d1), max(d2, max(d3, d4)));
	float inv = 1.0 / blend_sharpness;
	float b0 = max(d0 - mx + inv, 0.0);
	float b1 = max(d1 - mx + inv, 0.0);
	float b2 = max(d2 - mx + inv, 0.0);
	float b3 = max(d3 - mx + inv, 0.0);
	float b4 = max(d4 - mx + inv, 0.0);
	float bsum = max(b0 + b1 + b2 + b3 + b4, 0.0001);
	b0 /= bsum; b1 /= bsum; b2 /= bsum; b3 /= bsum; b4 /= bsum;
	vec3 alb = tri(grama_albedo, wpos, n, uv_scale).rgb * tint_grama * b0
		+ tri(terra_albedo, wpos, n, uv_scale).rgb * tint_terra * b1
		+ tri(areia_albedo, wpos, n, uv_scale).rgb * tint_areia * b2
		+ tri(ladrilho_albedo, wpos, n, uv_scale).rgb * tint_ladrilho * b3
		+ tri(rocha_albedo, wpos, n, uv_scale).rgb * tint_rocha * b4;
	vec3 nrm = tri(grama_normal, wpos, n, uv_scale).rgb * b0
		+ tri(terra_normal, wpos, n, uv_scale).rgb * b1
		+ tri(areia_normal, wpos, n, uv_scale).rgb * b2
		+ tri(ladrilho_normal, wpos, n, uv_scale).rgb * b3
		+ tri(rocha_normal, wpos, n, uv_scale).rgb * b4;
	float rgh = tri(grama_rough, wpos, n, uv_scale).r * b0
		+ tri(terra_rough, wpos, n, uv_scale).r * b1
		+ tri(areia_rough, wpos, n, uv_scale).r * b2
		+ tri(ladrilho_rough, wpos, n, uv_scale).r * b3
		+ tri(rocha_rough, wpos, n, uv_scale).r * b4;
	float ao = tri(grama_ao, wpos, n, uv_scale).r * b0
		+ tri(terra_ao, wpos, n, uv_scale).r * b1
		+ tri(areia_ao, wpos, n, uv_scale).r * b2
		+ tri(ladrilho_ao, wpos, n, uv_scale).r * b3
		+ tri(rocha_ao, wpos, n, uv_scale).r * b4;
	// variacao larga da grama em manchas amarelo-verde (painterly, sem grao fino)
	float gpatch = smoothstep(0.42, 0.72, noise2(wpos.xz * 0.16));
	vec3 gcol = mix(vec3(0.92, 1.02, 0.86), vec3(1.16, 1.20, 0.78), gpatch);
	alb *= mix(vec3(1.0), gcol, b0);
	// nucleo da estrada: terra quente levemente mais clara/compactada
	float core = smoothstep(0.55, 0.95, sp.r) * b1;
	alb *= 1.0 + core * 0.05;
	rgh = mix(rgh, 0.95, core * 0.5);
	// areia umida: escurece pouco (areia anime continua clara)
	float wet = smoothstep(water_level + wet_band, water_level + 0.02, wpos.y) * b2;
	alb *= 1.0 - wet * 0.16;
	rgh = mix(rgh, 0.5, wet * 0.6);
	alb *= 0.985 + noise2(wpos.xz * 9.0) * 0.03;
	ALBEDO = alb;
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), nrm, 0.55);
	ROUGHNESS = mix(0.95, rgh, 0.25);
	METALLIC = 0.0;
	AO = mix(1.0, ao, 0.55);
	AO_LIGHT_AFFECT = 0.35;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float b1 = smoothstep(0.30 - band_softness, 0.30 + band_softness, ndl);
	float b2 = smoothstep(0.66 - band_softness, 0.66 + band_softness, ndl);
	float band = mix(mix(0.0, 0.72, b1), 1.0, b2);
	vec3 ramp = mix(shadow_tint, vec3(1.0), band);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * ramp * 0.9;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 48.0) * 0.15 * 0.2 * band;
}
