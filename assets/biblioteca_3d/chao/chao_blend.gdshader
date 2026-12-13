// Olime Road A3 — PoC do sistema de chao com blend (prova; sistema completo A4/A5).
// Camadas: grama (base) / terra (splat R) / areia (splat G) / ladrilho (splat B, rua).
// Blend: pesos do splat + quebra por ruido procedural + height-blend pelos mapas de altura.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D splat : filter_linear, repeat_disable;
uniform vec2 patch_origin = vec2(-20.0, -20.0);
uniform vec2 patch_size = vec2(40.0, 40.0);
uniform float uv_scale = 0.5;
uniform float blend_sharpness : hint_range(1.0, 40.0) = 14.0;
uniform float noise_breakup : hint_range(0.0, 1.0) = 0.55;

uniform sampler2D grama_albedo : filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_albedo : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_albedo : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_albedo : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_height : filter_linear_mipmap, repeat_enable;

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
	vec3 sp = texture(splat, suv).rgb;
	float nz = noise2(wpos.xz * 1.7) * 0.6 + noise2(wpos.xz * 5.3) * 0.4;
	// pesos: grama base, terra R, areia G, ladrilho B; ruido quebra as bordas
	vec4 w = vec4(1.0, sp.r, sp.g, sp.b);
	w.yzw += (nz - 0.5) * noise_breakup * step(0.02, sp);
	w.x -= max(max(sp.r, sp.g), sp.b) * 0.85;
	w = clamp(w, 0.0, 1.0);
	// height-blend
	float h0 = tri(grama_height, wpos, n, uv_scale).r;
	float h1 = tri(terra_height, wpos, n, uv_scale).r;
	float h2 = tri(areia_height, wpos, n, uv_scale).r;
	float h3 = tri(ladrilho_height, wpos, n, uv_scale).r;
	vec4 d = vec4(w.x + h0, w.y + h1, w.z + h2, w.w + h3);
	float mx = max(max(d.x, d.y), max(d.z, d.w));
	vec4 bw = max(d - mx + 1.0 / blend_sharpness, 0.0);
	bw /= max(bw.x + bw.y + bw.z + bw.w, 0.0001);
	vec3 alb = tri(grama_albedo, wpos, n, uv_scale).rgb * bw.x
		+ tri(terra_albedo, wpos, n, uv_scale).rgb * bw.y
		+ tri(areia_albedo, wpos, n, uv_scale).rgb * bw.z
		+ tri(ladrilho_albedo, wpos, n, uv_scale).rgb * bw.w;
	vec3 nrm = tri(grama_normal, wpos, n, uv_scale).rgb * bw.x
		+ tri(terra_normal, wpos, n, uv_scale).rgb * bw.y
		+ tri(areia_normal, wpos, n, uv_scale).rgb * bw.z
		+ tri(ladrilho_normal, wpos, n, uv_scale).rgb * bw.w;
	float rgh = tri(grama_rough, wpos, n, uv_scale).r * bw.x
		+ tri(terra_rough, wpos, n, uv_scale).r * bw.y
		+ tri(areia_rough, wpos, n, uv_scale).r * bw.z
		+ tri(ladrilho_rough, wpos, n, uv_scale).r * bw.w;
	ALBEDO = alb;
	NORMAL_MAP = nrm;
	ROUGHNESS = rgh;
	METALLIC = 0.0;
}
