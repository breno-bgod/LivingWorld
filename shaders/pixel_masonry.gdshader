shader_type spatial;
render_mode diffuse_toon, specular_disabled;
#include "res://shaders/pixel_palette.gdshaderinc"
uniform vec4 stone_color : source_color=vec4(.51,.45,.37,1.0);
uniform vec4 mortar_color : source_color=vec4(.32,.30,.26,1.0);
uniform int surface_kind=0;
varying vec3 world_pos;
varying vec3 local_normal;
float stone_hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;local_normal=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz);}
void fragment(){
	vec3 n=abs(local_normal);
	vec2 plane=n.y>.65?world_pos.xz:(n.x>n.z?world_pos.zy:world_pos.xy);
	plane=(floor(plane*24.0)+.5)/24.0;
	vec2 size=surface_kind==1?vec2(.90,.19):vec2(.40,.22);
	vec2 row=plane/size;
	row.x+=mod(floor(row.y),2.0)*.5;
	vec2 id=floor(row),f=fract(row);
	float joint=step(.10,min(f.y,1.0-f.y));
	joint*=step(surface_kind==1?.025:.055,min(f.x,1.0-f.x));
	float shade=.79+floor(stone_hash(id)*5.0)*.085;
	float top=step(.76,f.y)*.085;
	vec3 color=mix(mortar_color.rgb,stone_color.rgb*(shade+top),joint);
	ALBEDO=lw_pixel_palette(color);
	ROUGHNESS=.98;
}
