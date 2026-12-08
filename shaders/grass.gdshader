// Adapted wind concept: gennai, Grass Wind Shader (MIT), 2026.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float world_time = 0.;
uniform float wind_strength = .55;
uniform float storm = 0.;
uniform vec3 player_position;
varying float blade_h;
varying float gust;
varying vec3 blade_color;
float hash2(vec2 p){vec3 p3=fract(vec3(p.xyx)*.1031);p3+=dot(p3,p3.yzx+33.33);return fract((p3.x+p3.y)*p3.z);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.,1.)),f.x),f.y);}
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 float h=UV.y;
 vec2 wd=normalize(vec2(1.,.35));
 gust=noise2(root.xz*.10-wd*world_time*1.6);
 float bend=(.12+gust)*wind_strength*(1.+storm*1.5)+sin(world_time*6.+hash2(root.xz)*40.)*.08;
 vec2 delta=root.xz-player_position.xz;
 float near=1.-smoothstep(.1,1.1,length(delta));
 vec2 push=delta/max(length(delta),.01)*near*.55;
 vec2 off=(wd*bend+push)*h*h;
 VERTEX+=inverse(mat3(MODEL_MATRIX))*vec3(off.x,-dot(off,off)*.35,off.y);
 blade_h=h;
 blade_color=COLOR.rgb;
}
void fragment(){
 ALBEDO=mix(vec3(.055,.18,.055),blade_color,blade_h)+vec3(.09,.14,.03)*gust*blade_h;
 ROUGHNESS=.9;
}
