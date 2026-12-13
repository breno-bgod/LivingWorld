// Olime Road A4 — sistema de chao com blend (evolucao da PoC A3 chao_blend.gdshader).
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

uniform sampler2D grama_albedo : filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_albedo : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_albedo : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_albedo : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D rocha_albedo : filter_linear_mipmap, repeat_enable;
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
	float nz_fine = noise2(wpos.xz * 11.0);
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
	vec3 alb = tri(grama_albedo, wpos, n, uv_scale).rgb * b0
		+ tri(terra_albedo, wpos, n, uv_scale).rgb * b1
		+ tri(areia_albedo, wpos, n, uv_scale).rgb * b2
		+ tri(ladrilho_albedo, wpos, n, uv_scale).rgb * b3
		+ tri(rocha_albedo, wpos, n, uv_scale).rgb * b4;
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
	// variacao larga de tom da grama (quebra repeticao do mestre)
	float gvar = 0.88 + noise2(wpos.xz * 0.23) * 0.24;
	alb *= mix(1.0, gvar, b0);
	// nucleo compactado da estrada: terra escurece onde o splat R e forte
	float core = smoothstep(0.55, 0.95, sp.r) * b1;
	alb *= 1.0 - core * 0.18;
	rgh = mix(rgh, 0.92, core * 0.5);
	// faixa de areia umida junto a linha d'agua: escurece e baixa a rugosidade
	float wet = smoothstep(water_level + wet_band, water_level + 0.02, wpos.y) * b2;
	alb *= 1.0 - wet * 0.32;
	rgh = mix(rgh, 0.35, wet * 0.75);
	// grao fino sobre tudo (micro-variacao, evita leitura "plastica")
	alb *= 0.97 + nz_fine * 0.06;
	ALBEDO = alb;
	NORMAL_MAP = nrm;
	ROUGHNESS = rgh;
	METALLIC = 0.0;
	AO = ao;
	AO_LIGHT_AFFECT = 0.6;
}
