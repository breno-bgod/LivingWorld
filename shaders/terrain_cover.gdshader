// Procedural world-space overlay inspired by the supplied CanvasItem technique.
// No external textures. UV.x is vegetation potential, UV.y is signed water depth
// at zero offset, and UV2.x is the local hydrology response.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform float pattern_scale : hint_range(0.2, 4.0) = 1.0;
uniform float pixel_size : hint_range(0.03, 0.5) = 0.12;
uniform float overlay_strength : hint_range(0.0, 1.0) = 0.78;
uniform float water_offset = 0.0;
uniform vec2 seed_offset = vec2(0.0);
uniform vec3 sand_color : source_color = vec3(0.66, 0.65, 0.47);
uniform vec3 bed_color : source_color = vec3(0.45, 0.49, 0.35);

varying vec2 ground_xz;
varying vec3 ground_base;
varying float vegetation_potential;
varying float base_depth;
varying float flood_factor;

float hash2(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * 0.1031);
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
		mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	ground_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	ground_base = COLOR.rgb;
	vegetation_potential = UV.x;
	base_depth = UV.y;
	flood_factor = UV2.x;
}

void fragment() {
	float depth = base_depth + flood_factor * water_offset;
	float shore = smoothstep(-2.2, 0.1, depth);
	float land = 1.0 - smoothstep(-2.6, -0.2, depth);

	// Anchor the pattern to the world, not to individual mesh triangles or camera.
	// Fade the finest detail at distance to reduce aliasing in the overview.
	vec2 p = ground_xz * pattern_scale + seed_offset;
	float footprint = length(fwidth(p));
	float detail = 1.0 - smoothstep(pixel_size * 0.65, pixel_size * 3.0, footprint);
	vec2 pixel_p = (floor(p / pixel_size) + vec2(0.5)) * pixel_size;
	vec2 sample_p = mix(p, pixel_p, detail);
	float patch = noise2(p * 0.38);
	float clump = mix(0.5, noise2(sample_p * 2.4), detail);
	float grain = mix(0.5, hash2(floor(pixel_p / pixel_size)), detail * 0.65);
	float mask = smoothstep(0.28, 0.66,
		vegetation_potential * 0.65 + patch * 0.30 + clump * 0.22);
	mask *= land * overlay_strength;

	vec3 leafy = ground_base * mix(0.78, 1.18, clump);
	leafy = mix(leafy, ground_base * vec3(0.89, 1.10, 0.80), patch * 0.42);
	leafy *= mix(0.93, 1.07, grain);
	vec3 dry_ground = mix(ground_base, leafy, mask);

	vec3 sand = mix(sand_color, bed_color, smoothstep(0.0, 3.0, depth));
	sand *= mix(0.90, 1.10, mix(patch, clump, 0.45));
	ALBEDO = clamp(mix(dry_ground, sand, shore), vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.95;
}
