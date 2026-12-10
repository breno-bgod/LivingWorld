// Procedural world-space overlay inspired by the supplied CanvasItem technique.
// No external textures. UV.x is vegetation potential, UV.y is signed water depth
// at zero offset, and UV2.x is the local hydrology response.
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;
#include "res://shaders/pixel_palette.gdshaderinc"

// World-space moving cloud patches adapted from thatisuday (CC0 1.0).
// Slope-based snow coverage adapted from rrh (CC0 1.0).
uniform float cloud_shadow_strength = 0.0;
uniform float cloud_time = 0.0;
uniform float snow_cover = 0.0;
uniform vec2 village_center = vec2(512.0, 533.0);
uniform float pattern_scale : hint_range(0.2, 4.0) = 1.0;
uniform float pixel_size : hint_range(0.03, 0.5) = 0.085;
uniform float overlay_strength : hint_range(0.0, 1.0) = 0.78;
uniform float water_offset = 0.0;
uniform sampler2D contact_ao_texture : filter_linear, repeat_disable;
uniform vec2 contact_ao_origin=vec2(0.0);
uniform float contact_ao_strength=0.0;
uniform float tide_offset = 0.0;
uniform vec2 seed_offset = vec2(0.0);
uniform vec3 sand_color : source_color = vec3(0.66, 0.65, 0.47);
uniform vec3 bed_color : source_color = vec3(0.45, 0.49, 0.35);

group_uniforms rain;
uniform float rain_amount : hint_range(0.0, 1.0) = 0.0;
uniform float soil_wetness : hint_range(0.0, 1.0) = 0.0;
uniform float rain_time = 0.0;
uniform int rain_quality : hint_range(0, 2) = 1;
uniform vec2 rain_center = vec2(0.0);
uniform float rain_visible : hint_range(0.0, 1.0) = 1.0;
uniform float ring_size : hint_range(0.05, 0.5) = 0.45;
uniform float ring_width : hint_range(0.003, 0.06) = 0.018;
uniform float ring_normal_strength : hint_range(0.0, 6.0) = 3.0;
uniform float ring_glow : hint_range(0.0, 0.5) = 0.10;
group_uniforms puddles;
uniform float puddle_storage : hint_range(0.0, 1.0) = 0.0;
uniform float puddle_amount : hint_range(0.0, 1.0) = 0.58;
uniform float puddle_scale : hint_range(0.05, 2.0) = 0.43;
uniform float puddle_edge : hint_range(0.01, 0.25) = 0.075;
uniform float puddle_enabled : hint_range(0.0, 1.0) = 1.0;
uniform vec3 puddle_water_color : source_color = vec3(0.09, 0.13, 0.13);
uniform vec3 puddle_sky_color : source_color = vec3(0.49, 0.61, 0.72);
uniform float sky_reflection : hint_range(0.0, 2.0) = 0.8;
uniform float puddle_daylight : hint_range(0.0, 1.0) = 1.0;
group_uniforms;

varying vec2 ground_xz;
varying vec3 ground_base;
varying float vegetation_potential;
varying float base_depth;
varying float flood_factor;
varying float basin_potential;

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

// Rain Ripples on Ground and Wet Floor Overlay with Puddles for Godot 4,
// adapted for Living World. Both original shaders by gennai.
// MIT License. Copyright (c) 2026 gennai (https://gennai.itch.io)
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

// Wet Floor Overlay adaptation: a stable world-space field of irregular pools.
// Three octaves instead of four; all noise is procedural.
float puddle_field(vec2 p) {
	return (noise2(p)*0.5 + noise2(p*2.03+vec2(11.7))*0.25
		+noise2(p*4.12+vec2(35.4))*0.125)/0.875;
}

vec2 rr_hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

void rr_ring(float d, float r, float w, float amp, vec2 dir, inout vec2 grad, inout float mask) {
	float x = (d-r)/max(w,0.001);
	if (abs(x)<3.0) {
		float envelope = exp(-x*x)*amp;
		grad -= dir*x*envelope;
		mask += envelope;
	}
}

// Work in metres, retain stable world-space drop positions.
// A constant cell size prevents drops jumping when rainfall changes.
vec3 rain_rings(vec2 position, float pixel_footprint) {
	float cell = 0.78;
	vec2 p = (position+seed_offset*1.7)/cell;
	vec2 base = floor(p);
	vec2 grad = vec2(0.0);
	float mask = 0.0;
	for (int j=-1; j<=1; j++) {
		for (int i=-1; i<=1; i++) {
			vec2 id = base+vec2(float(i),float(j));
			vec2 rnd = rr_hash2(id);
			float rnd3 = hash2(id+vec2(17.0));
			float phase = rain_time*0.5 + rnd.x*7.0+rnd3*3.0;
			float life = fract(phase);
			float enable_drop = smoothstep(rnd3-0.12,rnd3+0.12,rain_amount);
			vec2 off = (p-(id+vec2(0.1)+0.8*rnd))*cell;
			float d = length(off);
			if (enable_drop>0.001 && d<ring_size+0.16) {
				float size = ring_size*(0.25+0.75*rnd.y*rnd.y*rnd.y);
				float radius = size*(1.0-(1.0-life)*(1.0-life));
				float physical_width = ring_width*(1.0-0.5*life);
				float w = max(physical_width,pixel_footprint*0.65);
				float amp = pow(1.0-life,1.5)*enable_drop*min(1.0,physical_width/w);
				vec2 dir = off/max(d,0.0001);
				rr_ring(d,radius,w,amp,dir,grad,mask);
				rr_ring(d,radius*0.78,w,amp*0.55,dir,grad,mask);
				if (rain_quality>1) {
					rr_ring(d,radius*0.58,w,amp*0.30,dir,grad,mask);
				}
			}
		}
	}
	return vec3(grad,mask);
}

void vertex() {
	ground_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	ground_base = COLOR.rgb;
	vegetation_potential = UV.x;
	base_depth = UV.y;
	flood_factor = UV2.x;
	basin_potential = UV2.y;
}

float village_path(vec2 p) {
	vec2 q = p - village_center;
	float street = (1.0-smoothstep(1.25, 2.1, abs(q.x))) * (1.0-smoothstep(19.0,27.0,abs(q.y)));
	float lanes = 1.0-smoothstep(0.85,1.65,abs(mod(q.y+5.0,10.0)-5.0));
	lanes *= (1.0-smoothstep(7.5,12.5,abs(q.x))) * (1.0-smoothstep(12.0,14.0,abs(q.y)));
	float square = 1.0-smoothstep(3.2,4.5,length(q));
	return max(square, max(street, lanes));
}

void fragment() {
	float depth = base_depth + flood_factor * water_offset + (1.0-flood_factor)*tide_offset;
	float shore = smoothstep(-2.2, 0.1, depth);
	float land = 1.0 - smoothstep(-2.6, -0.2, depth);

	// Anchor the pattern to the world, not to individual mesh triangles or camera.
	// Fade the finest detail at distance to reduce aliasing in the overview.
	vec2 p = ground_xz * pattern_scale + seed_offset;
	float footprint = length(fwidth(p));
	float detail = 1.0 - smoothstep(pixel_size * 0.65, pixel_size * 3.0, footprint);
	vec2 pixel_p = (floor(p / pixel_size) + vec2(0.5)) * pixel_size;
	vec2 sample_p = mix(p, pixel_p, detail);
	float patch = floor(noise2(sample_p * 0.38)*5.0+.5)/5.0;
	float clump = mix(0.5, floor(noise2(sample_p * 2.4)*4.0+.5)/4.0, detail);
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
	vec3 dry_color = clamp(mix(dry_ground,sand,shore),vec3(0.0),vec3(1.0));
	float path = village_path(ground_xz) * (1.0-smoothstep(0.0,0.12,depth));
	vec3 dusty_clay = vec3(0.58,0.46,0.32) * mix(0.89,1.10,clump);
	dusty_clay *= mix(0.85,1.05,grain);
	// Small world-aligned clusters, never an overlay pasted over grass.
	vec2 tile=floor(ground_xz*12.0);
	vec2 group=floor(tile/vec2(4.0,3.0));
	float speck=hash2(group);
	float tuft=step(.68,speck)*step(.35,hash2(tile))*land*(1.0-path)*detail;
	dry_color*=1.0-tuft*.16;
	dry_color=mix(dry_color, dusty_clay, floor(path*5.0+.5)/5.0*.92);
	// Use the actual terrain normal, not the source shader's flat +Y floor.
	vec3 n_world = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz);
	float flatness = smoothstep(0.65,0.97,abs(n_world.y));
	float exposed = 1.0-smoothstep(0.0,0.15,depth);
	float bare = mix(0.95,0.32,clamp(vegetation_potential*land,0.0,1.0));
	float damp = soil_wetness*exposed*mix(0.50,1.0,patch)*mix(0.65,1.0,flatness);
	float wet_patch = damp*bare*flatness;
	// Keep the wet film even if the optional puddle effect is turned off.
	vec3 film_color = dry_color*mix(1.0,0.58,damp);
	float snow_mask = snow_cover * exposed * flatness * smoothstep(0.20, 0.68, patch);
	film_color = mix(film_color, vec3(0.78, 0.86, 0.91), snow_mask);
	if (cloud_shadow_strength > 0.001) {
		vec2 cloud_uv = ground_xz * vec2(0.035, 0.059) + vec2(-0.065, 0.029) * cloud_time;
		float cloud = smoothstep(0.35, 0.68, noise2(cloud_uv));
		film_color *= 1.0 - cloud_shadow_strength * cloud;
	}
	float puddle = 0.0;
	float storage = clamp(puddle_storage,0.0,1.0);
	// Pools favor nearly horizontal, exposed ground and existing depressions.
	// Avoid placing a separate water surface on the river/lake bed.
	float level_ground = smoothstep(0.91,0.995,abs(n_world.y));
	float dry_land = 1.0-smoothstep(-0.18,0.02,depth);
	float puddle_gate = level_ground*dry_land*puddle_enabled*(1.0-snow_mask);
	float puddle_detail = 1.0-smoothstep(0.6,2.0,length(fwidth(ground_xz)));
	if (storage>0.03 && puddle_gate>0.005 && puddle_detail>0.005) {
		vec2 pool_uv = (ground_xz+seed_offset*13.0)*puddle_scale;
		float field = puddle_field(pool_uv);
		// UV2.y is a coarse, terrain-derived depression hint, not a fluid solver.
		field += basin_potential*0.15;
		float threshold = mix(1.08,0.82-puddle_amount*0.52,
			smoothstep(0.08,0.92,storage));
		puddle = smoothstep(threshold,threshold+puddle_edge,field)
			*smoothstep(0.06,0.60,storage)*puddle_gate*puddle_detail
			*mix(1.0,0.62,vegetation_potential);
	}
	// Approximate a thin water film: retain some substrate color, flatten the
	// local reflection normal, and use an inexpensive analytic sky reflection.
	vec3 pool_color = mix(film_color,puddle_water_color,0.48);
	ALBEDO = lw_pixel_palette(mix(film_color,pool_color,puddle));
	ROUGHNESS = mix(mix(0.95,0.24,wet_patch),0.045,puddle);
	SPECULAR = mix(mix(0.08,0.75,wet_patch),0.92,puddle);
	vec3 surface_normal = normalize(mix(n_world,vec3(0.0,1.0,0.0),puddle*0.85));
	NORMAL = normalize((VIEW_MATRIX*vec4(surface_normal,0.0)).xyz);
	float fresnel = 0.0204+0.9796*pow(1.0-clamp(dot(NORMAL,normalize(VIEW)),0.0,1.0),3.0);
	vec3 sky = puddle_sky_color*mix(0.18,1.0,puddle_daylight);
	vec3 emission_color = sky*sky_reflection*fresnel*puddle;

	// Skip the nine-cell ring calculation when dry, zoomed out or far away.
	float rain_footprint = length(fwidth(ground_xz));
	float nearby = 1.0-smoothstep(14.0,23.0,length(ground_xz-rain_center));
	float readable = 1.0-smoothstep(0.08,0.22,rain_footprint);
	float weight = rain_amount*max(wet_patch,puddle*0.95)*rain_visible*nearby*readable;
	if (rain_quality>0 && weight>0.005) {
		vec3 rings = rain_rings(ground_xz,rain_footprint);
		vec3 perturb = vec3(-rings.x,0.0,-rings.y)*ring_normal_strength*0.35*weight;
		perturb -= surface_normal*dot(perturb,surface_normal);
		NORMAL = normalize((VIEW_MATRIX*vec4(normalize(surface_normal+perturb),0.0)).xyz);
		float ring = clamp(rings.z*1.5,0.0,1.0)*weight;
		ROUGHNESS = mix(ROUGHNESS,0.15,ring);
		SPECULAR = mix(SPECULAR,1.0,ring);
		emission_color += vec3(0.7,0.85,1.0)*ring_glow*ring;
	}
	if (contact_ao_strength>0.001) {
		vec2 ao_uv=(ground_xz-contact_ao_origin)/48.0;
		if (all(greaterThanEqual(ao_uv,vec2(0.0))) && all(lessThanEqual(ao_uv,vec2(1.0)))) {
			float border=smoothstep(0.0,.06,min(min(ao_uv.x,1.0-ao_uv.x),min(ao_uv.y,1.0-ao_uv.y)));
			float occlusion=texture(contact_ao_texture,ao_uv).r*contact_ao_strength*border*(1.0-puddle*.6);
			AO=1.0-occlusion;
			ALBEDO*=1.0-occlusion*.25;
		}
	}
	EMISSION = emission_color*.4;
}
