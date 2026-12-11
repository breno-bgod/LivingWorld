// Ground materials use metre-scale coordinates shared by all terrain sectors.
uniform sampler2D grass_dense : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_old_paving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_dusty_paving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_traffic : filter_linear, repeat_disable;
uniform float ground_extent = 1024.0;

// Mirrored repeats keep the image borders continuous. A second orientation
// breaks up the regular pattern through the middle of clearings.
vec3 sample_ground_art(sampler2D art, vec2 uv, vec2 dx, vec2 dy) {
	vec2 folded = 1.0 - abs(mod(uv, 2.0) - 1.0);
	return textureGrad(art, folded, dx, dy).rgb;
}

float art_luminance(vec3 color) {
	return dot(color, vec3(.299, .587, .114));
}

vec3 dense_grass_art(vec2 p, vec2 dx, vec2 dy, float blend) {
	// One clump in this photograph-sized swatch spans about 20–40 cm in world space.
	mat2 turn = mat2(vec2(.831, .556), vec2(-.556, .831));
	vec3 leaves = sample_ground_art(grass_dense, p / 3.35, dx / 3.35, dy / 3.35);
	vec3 alternate = sample_ground_art(grass_dense, turn * p / 3.85 + .37, turn * dx / 3.85, turn * dy / 3.85);
	vec3 art = mix(leaves, alternate, smoothstep(.34, .65, blend));
	float tone = smoothstep(.14, .61, art_luminance(art));
	vec3 shade = mix(vec3(.24, .34, .20), vec3(.57, .66, .36), tone);
	return mix(shade, art * vec3(1.0, 1.21, 1.04) + vec3(.08, .055, .085), .40);
}

vec3 old_paving_art(vec2 p, vec2 dx, vec2 dy) {
	vec3 image = sample_ground_art(grass_old_paving, p / 3.35 + .21, dx / 3.35, dy / 3.35);
	float tone = art_luminance(image);
	// Keep the lime source in the meadow palette without losing the stone edges.
	float stone = smoothstep(.155, .265, image.b - image.r * .17);
	vec3 leaves = mix(vec3(.29, .40, .23), vec3(.60, .67, .34), smoothstep(.31, .77, tone));
	vec3 slabs = mix(vec3(.36, .40, .33), vec3(.76, .74, .61), smoothstep(.40, .77, tone));
	return mix(leaves, slabs, stone);
}

vec3 dusty_paving_art(vec2 p, vec2 dx, vec2 dy) {
	vec3 image = sample_ground_art(grass_dusty_paving, p / 4.05 + .56, dx / 4.05, dy / 4.05);
	float tone = art_luminance(image);
	vec3 earth = mix(vec3(.38, .42, .26), vec3(.72, .63, .42), smoothstep(.30, .64, tone));
	vec3 art = image * vec3(1.22, 1.03, .93) + vec3(.11, .04, .035);
	return mix(earth, art, .64);
}
