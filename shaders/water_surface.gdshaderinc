#include "res://shaders/pixel_palette.gdshaderinc"
uniform float world_time = 0.0;
uniform float storm = 0.0;
// The gameplay water model sends the same profile used for buoyancy.
uniform vec4 swell_profile;
uniform vec4 cross_profile;
uniform vec4 wave_timing;
uniform vec4 ripple_profile;
uniform vec2 ripple_speed;
uniform vec2 wave_direction_a;
uniform vec2 wave_direction_b;
uniform float rain_amount = 0.0;
uniform float sediment_load : hint_range(0.0,1.0) = 0.0;
uniform vec3 wake_position = vec3(0.0);
uniform float wake_strength = 0.0;
uniform float water_clarity : hint_range(0.2, 3.0) = 1.1;
uniform float daylight = 1.0;
uniform float solar_visibility = 1.0;
uniform vec3 moon_direction=vec3(0.0,1.0,0.0);
uniform float moon_visibility=0.0;
uniform vec3 sun_direction = vec3(0.45,0.70,0.55);
uniform vec3 horizon_color : source_color = vec3(0.55,0.68,0.70);
uniform vec3 zenith_color : source_color = vec3(0.15,0.37,0.68);
uniform vec3 sun_color : source_color = vec3(1.0,0.91,0.75);
uniform int water_quality : hint_range(0, 2) = 1;
uniform vec2 water_observer = vec2(512.0);
uniform float overview = 0.0;
uniform sampler2D reflection_texture : filter_linear, repeat_disable;
uniform float reflection_enabled = 0.0;
uniform float reflection_level = 0.0;
varying float surface_level;

varying vec2 world_xz;
varying float water_depth;
varying float marine;
varying float river_weight;
varying float vertex_wave;

float hash21(vec2 p) {
	vec3 h=fract(vec3(p.xyx)*0.1031);
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}

// x = displacement, yz = analytical gradient in world XZ.
vec3 wave(vec2 p,vec2 dir,float k,float amp,float speed,float chop) {
	float a=dot(p,dir)*k-world_time*speed;
	float s=sin(a);
	float c=cos(a);
	float h=s+chop*(s*s-0.5);
	float dh=(1.0+2.0*chop*s)*c;
	return vec3(h*amp,dir*k*amp*dh);
}

vec3 wave_field(vec2 p,float sea,float river,float detail) {
	float wind=1.0+storm*1.9;
	vec3 w=wave(p,wave_direction_a,mix(swell_profile.x,swell_profile.y,sea),mix(swell_profile.z,swell_profile.w,sea)*wind,wave_timing.x,wave_timing.z*sea);
	w+=wave(p,wave_direction_b,mix(cross_profile.x,cross_profile.y,sea),mix(cross_profile.z,cross_profile.w,sea)*wind,wave_timing.y,wave_timing.w*sea);
	w+=wave(p,vec2(0.0,1.0),ripple_profile.x,mix(ripple_profile.y,ripple_profile.z,river)*wind,mix(ripple_speed.x,ripple_speed.y,river),ripple_profile.w);
	if (detail>0.001) {
		w+=wave(p,vec2(0.6,-0.8),3.9,mix(0.012,0.028,sea)*wind*detail,2.8,0.08);
		w+=wave(p,vec2(-0.8,-0.6),6.4,0.009*wind*detail,3.5,0.0);
	}
	return w;
}

vec3 reflected_sky(vec3 ray) {
	float up=clamp(ray.y,0.0,1.0);
	float haze=pow(1.0-up,3.0);
	vec3 c=mix(zenith_color,horizon_color,haze);
	float mu=max(dot(normalize(ray),normalize(sun_direction)),0.0);
	// Broad blue-sky phase plus a forward sun lobe, rather than hundreds of
	// atmospheric optical-depth integration samples per pixel.
	float rayleigh=0.75+0.25*mu*mu;
	float glow=pow(mu,12.0)*0.19+pow(mu,180.0)*0.55;
	c*=rayleigh;
	c+=sun_color*glow*solar_visibility*(1.0-storm*0.85);
	c+=vec3(.50,.66,.94)*pow(max(dot(normalize(ray),normalize(moon_direction)),0.0),48.0)*moon_visibility*.35;
	vec3 overcast=mix(horizon_color,vec3(0.32,0.39,0.44),0.65);
	return mix(c,overcast,storm*0.48)*mix(0.28,1.0,daylight);
}

void vertex() {
	vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_xz=wp.xz;
	surface_level=wp.y;
	water_depth=max(UV.x,0.0);
	marine=clamp(UV.y,0.0,1.0);
	river_weight=clamp(UV2.x,0.0,1.0);
	float edge=smoothstep(0.0,mix(0.65,2.1,marine),water_depth);
	// The hydrology mesh is coarse: keep displacement restrained to avoid
	// opening holes at the clipped shoreline or altering gameplay depth.
	float h=wave_field(world_xz,marine,river_weight,0.0).x;
	vertex_wave=clamp(h,-0.28,0.28)*edge*0.48;
	VERTEX.y+=vertex_wave;
}

void fragment() {
	float d=max(water_depth,0.0);
	float sea=clamp(marine,0.0,1.0);
	float river=clamp(river_weight,0.0,1.0);
	float edge=smoothstep(0.0,mix(0.65,2.1,sea),d);
	float footprint=length(fwidth(world_xz));
	float nearby=1.0-smoothstep(24.0,55.0,length(world_xz-water_observer));
	float detail=(1.0-smoothstep(0.08,0.34,footprint))*(1.0-overview);
	detail*=water_quality>0?1.0:0.0;
	vec3 eye=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz);
	vec2 p=(floor(world_xz*12.0)+.5)/12.0;
	// Three bounded local ray steps approximate the intersection with the
	// wave height field, solely for surface shading in Detailed mode.
	// Uses the actual orthographic camera view; never moves the shoreline.
	if (water_quality==2 && sea>0.3 && nearby>0.01 && detail>0.01 && eye.y>0.15) {
		vec2 along=eye.xz/max(eye.y,0.25);
		float offset=0.0;
		for (int step_index=0;step_index<3;step_index++) {
			float h=wave_field(world_xz+along*offset,sea,river,0.0).x*edge;
			offset=clamp(h-vertex_wave,-0.55,0.55);
		}
		p+=along*offset*nearby*detail;
	}
	vec3 wf=wave_field(p,sea,river,detail);
	vec2 slope=wf.yz*edge*(1.0-overview*0.65);
	vec3 n=normalize(vec3(-slope.x,1.0,-slope.y));
	float fresnel=0.0204+0.9796*pow(1.0-clamp(dot(n,eye),0.0,1.0),5.0);
	vec3 refl=reflect(-eye,n);
	vec3 sky=reflected_sky(refl);
	// Mirroring the camera across a horizontal plane reverses its horizontal
	// handedness; flip X when sampling its transparent object render target.
	if (reflection_enabled>0.5 && overview<0.5 && river<0.1) {
		float plane_mask=(1.0-smoothstep(.12,.48,abs(surface_level-reflection_level)))*nearby;
		if (plane_mask>0.01) {
			vec2 uv=vec2(1.0-SCREEN_UV.x,SCREEN_UV.y)+slope*.009;
			if (uv.x>0.0 && uv.x<1.0 && uv.y>0.0 && uv.y<1.0) {
				vec4 objects=texture(reflection_texture,uv);
				vec3 base_reflection = sky;
				sky=mix(sky,mix(objects.rgb,base_reflection, .22),objects.a*plane_mask*.69*(1.0-storm*.4));
			}
		}
	}
	vec3 light=normalize(sun_direction);
	float turbidity=clamp(sediment_load*mix(.90,.38,sea),0.0,1.0);
	float absorption=1.0-exp(-d/(mix(2.6,4.0,sea)*water_clarity*mix(1.0,.42,turbidity)));
	vec3 shallow=mix(vec3(.30,.61,.54),vec3(.31,.59,.63),sea);
	vec3 deep=mix(vec3(.09,.32,.38),vec3(.058,.22,.35),sea);
	vec3 base=mix(shallow,deep,absorption)*mix(0.25,1.0,daylight);
	base=mix(base,vec3(.26,.24,.13)*mix(.25,1.0,daylight),turbidity*.65);
	base*=mix(1.0,0.72,storm);
	vec3 color=mix(base,sky,clamp((0.12+fresnel*0.82)*edge,0.0,0.95));
	// Fine crests and shallow caustic highlights are independent of the mesh.
	float a=dot(p,vec2(1.2,0.65))-world_time*1.8;
	float b=dot(p,vec2(-0.8,1.85))-world_time*2.4;
	float coast=(1.0-smoothstep(0.08,0.7+storm*0.35,d))*smoothstep(0.02,0.16,d);
	float foam_line=smoothstep(0.25,0.87,sin(a*0.7+sin(b))*0.5+0.5);
	float crest=smoothstep(0.24,0.47,wf.x)*sea*smoothstep(0.5,1.0,storm+0.25)*edge;
	float foam=clamp(coast*foam_line*mix(0.55,0.95,sea)+crest*0.7,0.0,1.0);
	float caustic=pow(max(0.0,sin(a+sin(b))*sin(b+cos(a))),6.0)*exp(-d*0.9);
	color+=vec3(0.10,0.16,0.10)*caustic*edge*detail*solar_visibility;
	float glint=step(.94,dot(refl,light))*solar_visibility*.55;
	color+=sun_color*glint*.24*edge*(1.0-storm*0.65);
	color+=vec3(.57,.72,1.0)*pow(max(dot(refl,normalize(moon_direction)),0.0),65.0)*moon_visibility*.65*edge;
	color=mix(color,vec3(.84,.92,.87)*mix(0.28,1.0,daylight),foam*0.65);
	// Cheap rain-impact ripple on nearby water, separate from terrain ripples.
	if (rain_amount>0.02 && nearby*detail>0.01) {
		vec2 cell=p*2.2;
		vec2 id=floor(cell);
		float phase=fract(world_time*0.9+hash21(id));
		float r=length(fract(cell)-vec2(0.5));
		float ring=(1.0-smoothstep(0.014,0.065,abs(r-phase*0.43)))*(1.0-phase);
		color+=vec3(0.16,0.23,0.26)*ring*rain_amount*nearby*detail*edge;
	}
	if (wake_strength>0.005 && detail>0.01) {
		float dist=length(world_xz-wake_position.xz);
		float wake=(1.0-smoothstep(.25,2.2,dist))*wake_strength*edge;
		float rings=pow(max(0.0,sin(dist*16.0-world_time*8.0)),5.0);
		color+=vec3(.18,.23,.25)*wake*rings;
	}
	float haze=smoothstep(55.0,370.0,length(world_xz-water_observer))*0.26*(1.0-overview);
	color=mix(color,horizon_color*mix(0.28,1.0,daylight),haze);
	color=lw_pixel_palette(color);
#ifdef WATER_WITH_SHADOWS
	// Retain analytical reflection and water color as an emission baseline;
	// a smaller directional component uses the engine's actual shadow attenuation.
	vec3 surface_color=clamp(color,vec3(0.0),vec3(1.0));
	float direct=clamp(solar_visibility+moon_visibility,0.0,1.0);
	ALBEDO=surface_color;
	EMISSION=surface_color*(1.0-.45*direct);
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
#else
	ALBEDO=clamp(color,vec3(0.0),vec3(1.0));
#endif
	ALPHA=clamp(0.08+absorption*0.92+foam*0.45+fresnel*edge*0.18,0.0,0.99);
}

#ifdef WATER_WITH_SHADOWS
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT+=LIGHT_COLOR*(ATTENUATION*.45/PI);
	} else {
		DIFFUSE_LIGHT+=LIGHT_COLOR*(ATTENUATION*.12/PI)*max(dot(NORMAL,LIGHT),0.0);
	}
}
#endif
