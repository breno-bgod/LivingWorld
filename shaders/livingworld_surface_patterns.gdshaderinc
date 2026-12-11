// The terrain is sampled in metres. Small details soften with screen distance.
float lw_surface_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * .1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float lw_grass_mark(vec2 metres) {
	vec2 cell = floor(metres * 3.7);
	vec2 uv = fract(metres * 3.7) - vec2(.5);
	float phase = lw_surface_hash(cell);
	uv -= vec2(phase - .5, lw_surface_hash(cell + 19.0) - .5) * .24;
	float tip = clamp((uv.y + .29) * 1.65, 0.0, 1.0);
	float curve = mix(-.14, .16, phase) * tip * tip;
	float blade = 1.0 - smoothstep(.021, .062, abs(uv.x - curve) / max(.23, 1.0 - tip * .72));
	blade *= smoothstep(-.31, -.22, uv.y) * (1.0 - smoothstep(.19, .30, uv.y));
	float blade2 = 1.0 - smoothstep(.015, .049, abs(uv.x + .075 + uv.y * .65));
	blade2 *= smoothstep(-.23, -.14, uv.y) * (1.0 - smoothstep(.045, .155, uv.y));
	return max(blade, blade2 * .75) * smoothstep(.25, .67, phase);
}

float lw_rounded_block(vec2 f, vec2 inset, float radius, float feather) {
	vec2 q = abs(f - vec2(.5)) - inset;
	float signed_edge = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
	return 1.0 - smoothstep(-feather, feather, signed_edge);
}

vec3 lw_weathered_paving(vec2 metres, float detail) {
	vec2 coords = metres / vec2(.49, .41);
	float row = floor(coords.y);
	coords.x += mod(row, 2.0) * .5 + lw_surface_hash(vec2(row, 32.0)) * .32;
	vec2 id = floor(coords);
	vec2 f = fract(coords);
	float age = lw_surface_hash(id);
	float face = lw_rounded_block(f, vec2(.27, .24 + age * .04), .18, .027);
	float bevel = lw_rounded_block(f - vec2(.015, -.029), vec2(.24, .22 + age * .04), .14, .033);
	vec3 mortar = vec3(.49, .45, .35);
	vec3 stone = mix(vec3(.65,.65,.56), vec3(.85,.79,.64), age);
	vec3 block = mix(mortar, stone * mix(.82, 1.0, bevel), face);
	return mix(vec3(.72, .69, .56), block, detail);
}
