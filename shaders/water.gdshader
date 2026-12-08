shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float world_time = 0.0;
uniform float storm = 0.0;
uniform float water_clarity = 1.1;
uniform float daylight = 1.0;
varying vec2 world_xz;
varying float water_depth;
void vertex(){
 world_xz=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
 water_depth=UV.x;
 VERTEX.y+=sin(dot(world_xz,vec2(1.2,.65))-world_time*1.8)*.035*smoothstep(0.,.65,water_depth)*(1.+storm*2.);
}
void fragment(){
 float d=max(water_depth,0.0);
 float a=dot(world_xz,vec2(1.2,.65))-world_time*1.8;
 float b=dot(world_xz,vec2(-.8,1.85))-world_time*2.4;
 float wet=smoothstep(0.,.45,d);
 vec3 n=normalize(vec3(-cos(a)*.10*(1.+storm),1.,-cos(b)*.12*(1.+storm)));
 float f=.0204+.9796*pow(1.-clamp(dot(n,vec3(.5,.707,.5)),0.,1.),5.);
 float absorption=1.-exp(-d/(2.6*water_clarity));
 vec3 c=mix(vec3(.29,.60,.48),vec3(.035,.23,.28),absorption);
 c=mix(c,vec3(.55,.73,.79),f*.6*wet);
 float foam=(1.-smoothstep(.04,.43+storm*.25,d))*smoothstep(.25,.85,sin(a*.7+sin(b))*.5+.5)*wet;
 float caustic=pow(max(0.,sin(a+sin(b))*sin(b+cos(a))),6.)*exp(-d*.9);
 c+=vec3(.13,.20,.11)*caustic*wet;
 c=mix(c,vec3(.83,.90,.84),foam*.42);
 c+=pow(max(0.,sin(a)*.5+.5),16.)*.04*wet;
 ALBEDO=c*mix(.35,1.,daylight);
 ALPHA=clamp(.10+absorption*.89+foam*.25,0.,.98);
}
