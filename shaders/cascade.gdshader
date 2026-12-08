// Procedural spatial adaptation of the user-supplied layered waterfall concept.
// No imported noise map, gradient texture, screen copy or sprite.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform float world_time=0.0;
uniform float storm=0.0;
uniform float daylight=1.0;
uniform float flow_strength : hint_range(0.0,2.0)=1.0;
uniform int quality : hint_range(0,2)=1;
uniform vec2 cascade_size=vec2(14.0,40.0);
uniform vec3 water_top : source_color=vec3(.21,.47,.54);
uniform vec3 water_bottom : source_color=vec3(.37,.65,.69);
uniform vec3 foam_color : source_color=vec3(.915,.965,.938);
uniform float noise_zoom : hint_range(.5,4.0)=1.7;
uniform float waterfall_speed : hint_range(.1,8.0)=2.5;
uniform float opacity_strength : hint_range(.3,1.0)=.90;
uniform float foam_threshold : hint_range(.3,.9)=.60;

float hash21(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
float flow_noise(vec2 p,float travel) {
	float n=noise2(p+vec2(46.2,-32.1-travel));
	if (quality>0) {
		float second=noise2(p+vec2(23.7+travel*.12,41.2-travel*.87));
		float third=noise2(p+vec2(-81.3-travel*.09,12.9-travel*1.14));
		n=(n+second+third)/3.0;
	}
	return n;
}
void fragment() {
	vec2 uv=clamp(UV,vec2(0.0),vec2(1.0));
	float depth=max(UV2.x,0.0);
	float slope=clamp(UV2.y,0.0,1.0);
	// Use approximate physical dimensions, not screen pixels. Stretch
	// along the fall to give elongated, independently flowing streams.
	vec2 p=uv*cascade_size*vec2(1.0,.16)*noise_zoom;
	float speed=waterfall_speed*(.60+flow_strength*.40+storm*.35+slope*.24);
	float travel=world_time*speed;
	float n=flow_noise(p,travel);
	if (quality==2) {
		n=mix(n,noise2(p*2.1+vec2(17.0,-travel*1.8)),.22);
	}
	// Fixed, physically sized edge bands, including a broad foamy foot.
	float top=exp(-uv.y*cascade_size.y/.6);
	float foot=exp(-(1.0-uv.y)*cascade_size.y/3.2);
	float left=exp(-uv.x*cascade_size.x/.65);
	float right=exp(-(1.0-uv.x)*cascade_size.x/.65);
	float side=max(left,right);
	float contact=(1.0-smoothstep(.10,.75,depth))*.20;
	float turbulence=n+top*.15+foot*.43+side*.26+contact+slope*.08+storm*.07;
	float aa=max(.018,min(.10,fwidth(n)*.85));
	vec3 color=mix(water_top,water_bottom,uv.y);
	color+=vec3(.07)*smoothstep(.47-aa,.47+aa,n);
	color+=vec3(.07)*smoothstep(.57-aa,.57+aa,n);
	float foam=smoothstep(foam_threshold-aa,foam_threshold+aa,turbulence);
	color=mix(color,foam_color,foam);
	// Irregular transparent gaps expose the existing river surface below.
	// The outer boundary fades continuously instead of using a hard discard.
	float opacity_noise=n+side*.52+top*.27+foot*.16;
	float gaps=1.0-smoothstep(opacity_strength-aa,opacity_strength+aa,opacity_noise);
	float border=smoothstep(0.0,.18,uv.x*cascade_size.x)
		*smoothstep(0.0,.18,(1.0-uv.x)*cascade_size.x)
		*smoothstep(0.0,.25,uv.y*cascade_size.y)
		*smoothstep(0.0,.6,(1.0-uv.y)*cascade_size.y);
	float wet=smoothstep(.06,.22,depth);
	ALBEDO=clamp(color*mix(.30,1.0,daylight),vec3(0.0),vec3(1.0));
	ALPHA=clamp(border*wet*gaps*mix(.40,.86,foam)*clamp(flow_strength,.15,1.0),0.0,.95);
}
