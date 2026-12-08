shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform float world_time=0.0;
uniform float storm=0.0;
float hash21(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*0.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment() {
	float speed=1.3+storm*0.6;
	vec2 p=vec2(UV.x*33.0,UV.y*13.0-world_time*speed);
	float streak=sin(p.x*1.6+sin(p.y*.9)*.75)*.5+.5;
	float grain=hash21(floor(p*vec2(1.0,3.0)));
	float foam=smoothstep(.45,.88,streak*.70+grain*.30);
	float foot=smoothstep(.72,1.0,UV.y);
	float edge=smoothstep(0.0,.12,UV.x)*(1.0-smoothstep(.88,1.0,UV.x));
	ALBEDO=mix(vec3(.28,.57,.62),vec3(.85,.93,.91),clamp(foam*.72+foot*.42,0.0,1.0));
	ALPHA=edge*(.26+foam*.44+foot*.20);
}
