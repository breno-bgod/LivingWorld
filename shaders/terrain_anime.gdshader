// Olime Road A5 — terreno anime do mundo real (1024x1024).
// Blend por splat-atlas (2048², 2 px/m; R=terra G=areia B=ladrilho A=rocha,
// grama = base) gerado dos campos do terrain.gd + height-blend + quebra por
// ruido ("mato comido misturado com terra"). Preserva os sistemas dinamicos
// do terrain_cover.gdshader: profundidade/margem viva (offsets de agua),
// trafego de pes, chuva (aneis), pocas, neve, sombra de nuvem e AO de contato
// — mesmos nomes de uniform para world.gd/contact_ao/landscape_effects.
// Luz: rampa toon anime (3 bandas, sombra quente) com glint por rugosidade
// para o brilho das pocas. UV.x = potencial de vegetacao, UV.y = profundidade
// assinada em offset zero, UV2.x = fator hidrologico, UV2.y = bacia de poca.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D splat_atlas : filter_linear, repeat_disable;
uniform float ground_extent = 1024.0;
uniform float uv_scale = 0.5;
uniform float blend_sharpness : hint_range(1.0, 40.0) = 14.0;
uniform float noise_breakup : hint_range(0.0, 1.0) = 0.55;
uniform vec2 seed_offset = vec2(0.0);
uniform vec2 village_center = vec2(512.0, 533.0);
uniform bool inherited_village_lanes = true;
uniform float water_offset = 0.0;
uniform float tide_offset = 0.0;
uniform sampler2D ground_traffic : filter_linear, repeat_disable;
uniform vec3 shadow_tint : source_color = vec3(0.58, 0.50, 0.42);
uniform float band_softness : hint_range(0.01, 0.4) = 0.12;
uniform vec3 tint_grama : source_color = vec3(0.93, 1.03, 0.87);
uniform vec3 tint_terra : source_color = vec3(1.06, 1.0, 0.90);
uniform vec3 tint_areia : source_color = vec3(1.03, 1.02, 0.95);
uniform vec3 tint_ladrilho : source_color = vec3(1.04, 1.0, 0.94);
uniform vec3 tint_rocha : source_color = vec3(1.04, 1.00, 0.96);

uniform sampler2D grama_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D terra_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D ladrilho_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D rocha_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rocha_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D rocha_height : filter_linear_mipmap, repeat_enable;
uniform sampler2D rocha_ao : filter_linear_mipmap, repeat_enable;

uniform float cloud_shadow_strength = 0.0;
uniform float cloud_time = 0.0;
uniform float snow_cover = 0.0;
uniform sampler2D contact_ao_texture : filter_linear, repeat_disable;
uniform vec2 contact_ao_origin = vec2(0.0);
uniform float contact_ao_strength = 0.0;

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
varying float ground_y;
varying float vegetation_potential;
varying float base_depth;
varying float flood_factor;
varying float basin_potential;
varying vec3 wnormal;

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

// Rain rings adapted from terrain_cover (gennai MIT, see that file).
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
	vec3 world_ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ground_xz = world_ground.xz;
	ground_y = world_ground.y;
	ground_base = COLOR.rgb;
	vegetation_potential = UV.x;
	base_depth = UV.y;
	flood_factor = UV2.x;
	basin_potential = UV2.y;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// XZ planar for flat layers; triplanar only for rock (steep faces).
vec4 samp_xz(sampler2D t, vec3 p, float s) {
	return texture(t, p.xz * s);
}
vec4 samp_tri(sampler2D t, vec3 p, vec3 n, float s) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(t, p.xz * s) * w.y + texture(t, p.xy * s) * w.z + texture(t, p.zy * s) * w.x;
}

void fragment() {
	vec3 n = normalize(wnormal);
	vec3 wpos = vec3(ground_xz.x, ground_y, ground_xz.y);
	float depth = base_depth + flood_factor * water_offset + (1.0-flood_factor)*tide_offset;
	float land = 1.0 - smoothstep(-2.6, -0.2, depth);

	vec4 sp = texture(splat_atlas, ground_xz / ground_extent);
	float nz = noise2(ground_xz * 1.7 + seed_offset) * 0.6 + noise2(ground_xz * 5.3) * 0.4;
	// Live shoreline: sand follows the moving water level, splat gives the base.
	float shore_live = smoothstep(-0.7, -0.08, depth);
	float w_sand = max(sp.g, shore_live);
	vec4 w4 = vec4(1.0, sp.r, w_sand, sp.b);
	float w_rocha = sp.a;
	w4.yzw += (nz - 0.5) * noise_breakup * step(0.02, sp.rgb);
	w_rocha += (nz - 0.5) * noise_breakup * step(0.02, sp.a);
	// Foot traffic wears grass into dirt dynamically (existing system).
	float wear = texture(ground_traffic, ground_xz / ground_extent).r;
	float traffic = smoothstep(.09, .74, wear);
	w4.y = max(w4.y, traffic * land);
	float slope = 1.0 - abs(n.y);
	w_rocha += smoothstep(0.20, 0.48, slope) * 0.85;
	w4.x -= max(max(w4.y, w4.z), max(w4.w, w_rocha)) * 0.85;
	w4 = clamp(w4, 0.0, 1.0);
	w_rocha = clamp(w_rocha, 0.0, 1.0);

	float h0 = samp_xz(grama_height, wpos, uv_scale).r;
	float h1 = samp_xz(terra_height, wpos, uv_scale).r;
	float h2 = samp_xz(areia_height, wpos, uv_scale).r;
	float h3 = samp_xz(ladrilho_height, wpos, uv_scale).r;
	float h4 = samp_tri(rocha_height, wpos, n, uv_scale).r;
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

	vec3 alb = samp_xz(grama_albedo, wpos, uv_scale).rgb * tint_grama * b0
		+ samp_xz(terra_albedo, wpos, uv_scale).rgb * tint_terra * b1
		+ samp_xz(areia_albedo, wpos, uv_scale).rgb * tint_areia * b2
		+ samp_xz(ladrilho_albedo, wpos, uv_scale).rgb * tint_ladrilho * b3
		+ samp_tri(rocha_albedo, wpos, n, uv_scale).rgb * tint_rocha * b4;
	vec3 nrm = samp_xz(grama_normal, wpos, uv_scale).rgb * b0
		+ samp_xz(terra_normal, wpos, uv_scale).rgb * b1
		+ samp_xz(areia_normal, wpos, uv_scale).rgb * b2
		+ samp_xz(ladrilho_normal, wpos, uv_scale).rgb * b3
		+ samp_tri(rocha_normal, wpos, n, uv_scale).rgb * b4;
	float ao = samp_xz(grama_ao, wpos, uv_scale).r * b0
		+ samp_xz(terra_ao, wpos, uv_scale).r * b1
		+ samp_xz(areia_ao, wpos, uv_scale).r * b2
		+ samp_xz(ladrilho_ao, wpos, uv_scale).r * b3
		+ samp_tri(rocha_ao, wpos, n, uv_scale).r * b4;

	// Biome hue variation from the vertex field (dry grass reads paler).
	alb *= mix(vec3(1.0), ground_base * 1.85, 0.30 * b0);
	// Painterly large-scale grass patches (yellow-green lights).
	float gpatch = smoothstep(0.42, 0.72, noise2(ground_xz * 0.16 + seed_offset));
	alb *= mix(vec3(1.0), mix(vec3(0.92, 1.02, 0.86), vec3(1.16, 1.20, 0.78), gpatch), b0);
	// Compacted road core.
	float core = smoothstep(0.55, 0.95, sp.r) * b1;
	alb *= 1.0 + core * 0.05;
	// Wet sand band follows live depth (anime sand stays light).
	float wet_sand = smoothstep(0.22, 0.02, depth) * b2;
	alb *= 1.0 - wet_sand * 0.16;
	alb *= 0.985 + noise2(ground_xz * 9.0) * 0.03;

	// Wet soil film + snow + cloud shadow (dynamic systems, as before).
	float exposed = 1.0-smoothstep(0.0,0.15,depth);
	float flatness = smoothstep(.65, .97, abs(n.y));
	float patch = noise2(ground_xz * .38 + seed_offset);
	float bare = mix(0.95,0.32,clamp(vegetation_potential * land * (1.0-max(b1, traffic)),0.0,1.0));
	float damp = soil_wetness*exposed*mix(0.50,1.0,patch)*mix(0.65,1.0,flatness);
	float wet_patch = damp*bare*flatness;
	vec3 film_color = alb * mix(1.0, .74, damp);
	float snow_mask = snow_cover * exposed * flatness * smoothstep(0.20, 0.68, patch);
	film_color = mix(film_color, vec3(0.82, 0.89, 0.94), snow_mask);
	if (cloud_shadow_strength > 0.001) {
		vec2 cloud_uv = ground_xz * vec2(0.035, 0.059) + vec2(-0.065, 0.029) * cloud_time;
		float cloud = smoothstep(0.35, 0.68, noise2(cloud_uv));
		film_color *= 1.0 - cloud_shadow_strength * cloud;
	}

	// Puddles (same gates as terrain_cover).
	float puddle = 0.0;
	float storage = clamp(puddle_storage,0.0,1.0);
	float level_ground = smoothstep(0.91,0.995,abs(n.y));
	float dry_land = 1.0-smoothstep(-0.18,0.02,depth);
	float puddle_gate = level_ground*dry_land*puddle_enabled*(1.0-snow_mask);
	float puddle_detail = 1.0-smoothstep(0.6,2.0,length(fwidth(ground_xz)));
	if (storage>0.03 && puddle_gate>0.005 && puddle_detail>0.005) {
		vec2 pool_uv = (ground_xz+seed_offset*13.0)*puddle_scale;
		float field = puddle_field(pool_uv);
		field += basin_potential*0.15;
		float threshold = mix(1.08,0.82-puddle_amount*0.52,
			smoothstep(0.08,0.92,storage));
		puddle = smoothstep(threshold,threshold+puddle_edge,field)
			*smoothstep(0.06,0.60,storage)*puddle_gate*puddle_detail
			*mix(1.0,0.62,vegetation_potential);
	}
	vec3 pool_color = mix(film_color,puddle_water_color,0.48);
	ALBEDO = mix(film_color,pool_color,puddle);
	ROUGHNESS = mix(mix(.95,.56,wet_patch),.19,puddle);
	SPECULAR = mix(mix(.07,.31,wet_patch),.63,puddle);
	vec3 surface_normal = normalize(mix(n,vec3(0.0,1.0,0.0),puddle*0.85));
	NORMAL = normalize((VIEW_MATRIX*vec4(surface_normal,0.0)).xyz);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), nrm, 0.55 * (1.0-puddle*0.85));
	float fresnel = 0.0204+0.9796*pow(1.0-clamp(dot(NORMAL,normalize(VIEW)),0.0,1.0),3.0);
	vec3 sky = puddle_sky_color*mix(0.18,1.0,puddle_daylight);
	vec3 emission_color = sky*sky_reflection*fresnel*puddle;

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
	AO = mix(1.0, ao, 0.55);
	AO_LIGHT_AFFECT = 0.35;
	if (contact_ao_strength>0.001) {
		vec2 ao_uv=(ground_xz-contact_ao_origin)/48.0;
		if (all(greaterThanEqual(ao_uv,vec2(0.0))) && all(lessThanEqual(ao_uv,vec2(1.0)))) {
			float border=smoothstep(0.0,.06,min(min(ao_uv.x,1.0-ao_uv.x),min(ao_uv.y,1.0-ao_uv.y)));
			float occlusion=texture(contact_ao_texture,ao_uv).r*contact_ao_strength*border*(1.0-puddle*.6);
			AO*=1.0-occlusion;
			ALBEDO*=1.0-occlusion*.25;
		}
	}
	EMISSION = emission_color*.4;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float b1 = smoothstep(0.30 - band_softness, 0.30 + band_softness, ndl);
	float b2 = smoothstep(0.66 - band_softness, 0.66 + band_softness, ndl);
	float band = mix(mix(0.0, 0.72, b1), 1.0, b2);
	vec3 ramp = mix(shadow_tint, vec3(1.0), band);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * ramp * 0.9;
	// Puddle/wet glint: tighter as roughness drops, gated by SPECULAR.
	vec3 h = normalize(LIGHT + VIEW);
	float glint = pow(clamp(dot(NORMAL, h), 0.0, 1.0), mix(10.0, 140.0, 1.0 - ROUGHNESS));
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * glint * SPECULAR_AMOUNT * band * 0.6;
}
