// PLACEHOLDER de patch de grama (A4 chao) — o worker de vegetacao substitui
// malha+shader pelos definitivos. Contrato preservado: uniform pusher_pos
// (posicao mundial do PUSHER_TEST/personagem) + raio de abertura; o patch
// abre/dobra para longe do pusher. Vento procedural por fase de posicao.
shader_type spatial;
render_mode diffuse_lambert, cull_disabled;

uniform vec3 pusher_pos = vec3(0.0, -10.0, 0.0);
uniform float pusher_radius = 1.3;
uniform float pusher_strength = 0.85;
uniform vec3 base_color : source_color = vec3(0.16, 0.30, 0.12);
uniform vec3 tip_color : source_color = vec3(0.28, 0.42, 0.19);

varying float v_shade;

float hash2(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * 0.1031);
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend_w = clamp(VERTEX.y * 2.2, 0.0, 1.0); // so a parte alta dobra
	// vento: fase pela posicao da instancia (MODEL_MATRIX inclui o transform do MultiMesh)
	float phase = hash2(MODEL_MATRIX[3].xz * 3.7) * 6.2831;
	float sway = sin(TIME * 1.6 + phase + wpos.x * 0.35 + wpos.z * 0.22) * 0.05;
	VERTEX.x += sway * bend_w;
	VERTEX.z += sway * 0.6 * bend_w;
	// abertura pelo pusher: empurra para longe no plano XZ e achata
	vec2 to_v = wpos.xz - pusher_pos.xz;
	float dist = length(to_v);
	float push = smoothstep(pusher_radius, 0.15, dist) * pusher_strength;
	vec2 dir = dist > 0.001 ? to_v / dist : vec2(1.0, 0.0);
	vec3 pushed = wpos;
	pushed.xz += dir * push * bend_w * 0.9;
	pushed.y -= push * bend_w * 0.28;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(pushed, 1.0)).xyz;
	v_shade = 0.6 + hash2(MODEL_MATRIX[3].xz * 9.1) * 0.3;
}

void fragment() {
	// listras verticais tipo laminas com recorte alfa
	float stripes = sin(UV.x * 160.0) * 0.5 + 0.5;
	float blade = smoothstep(0.25, 0.55, stripes + (UV.y - 0.5) * 0.35);
	if (UV.y < 0.92 && blade < 0.35) {
		discard;
	}
	vec3 col = mix(base_color, tip_color, UV.y) * v_shade;
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
