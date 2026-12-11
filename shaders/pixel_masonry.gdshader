shader_type spatial;
render_mode diffuse_toon, specular_disabled;
#include "res://shaders/pixel_palette.gdshaderinc"
#include "res://shaders/livingworld_surface_patterns.gdshaderinc"
uniform vec4 stone_color : source_color=vec4(.51,.45,.37,1.0);
uniform vec4 mortar_color : source_color=vec4(.32,.30,.26,1.0);
uniform int surface_kind=0;
varying vec3 world_pos;
varying vec3 local_normal;
varying vec3 mesh_pos;
varying vec3 mesh_normal;
float stone_hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;local_normal=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz);mesh_pos=VERTEX;mesh_normal=NORMAL;}
void fragment(){
	vec3 n=abs(local_normal);
	vec2 plane=n.y>.65?world_pos.xz:(n.x>n.z?world_pos.zy:world_pos.xy);
	plane=(floor(plane*24.0)+.5)/24.0;
	vec2 size=surface_kind==1?vec2(.90,.19):vec2(.40,.22);
	vec2 row=plane/size;
	row.x+=mod(floor(row.y),2.0)*.5;
	vec2 id=floor(row),f=fract(row);
	float age = stone_hash(id);
	float joint = lw_rounded_block(f,vec2(.31,.28 + age * .04),.15,.025);
	float shade = .87 + age * .19;
	float bevel = lw_rounded_block(f-vec2(.012,-.028),vec2(.27,.265),.125,.024);
	vec3 color = mix(mortar_color.rgb, stone_color.rgb * shade * mix(.85,1.02,bevel), joint);
	if (surface_kind == 1) {
		float seam = smoothstep(.014,.051,min(f.y,1.0-f.y)) * smoothstep(.013,.044,min(f.x,1.0-f.x));
		float fibres = sin(f.y*63.0 + sin(f.x*7.0 + age*6.0)*1.3);
		float grain = smoothstep(.60,.96,fibres)*.09;
		color = mix(mortar_color.rgb,stone_color.rgb * (shade - grain),seam);
	}
	if (surface_kind==2) {
		vec2 uv=(floor(mesh_pos.xz*32.0)+.5)/32.0;
		vec2 row=uv/vec2(.29,.36);
		row.x+=mod(floor(row.y),2.0)*.5;
		vec2 tile=fract(row);
		float edge = lw_rounded_block(tile, vec2(.37,.30), .112,.022);
		float shade=.88+stone_hash(floor(row))*.15+smoothstep(.68,.90,tile.y)*.055;
		color=mix(mortar_color.rgb,stone_color.rgb*shade,edge);
	} else if (surface_kind==3) {
		vec3 n2=abs(mesh_normal);
		vec2 uv=n2.x>n2.z?mesh_pos.zy:mesh_pos.xy;
		uv=(floor(uv*28.0)+.5)/28.0;
		vec2 tile=fract(uv/vec2(1.25,1.55));
		float timber = 1.0 - smoothstep(.028,.058,min(tile.x,1.0-tile.x)) * smoothstep(.035,.063,min(tile.y,1.0-tile.y));
		float fleck=stone_hash(floor(uv*6.2));
		vec3 plaster=stone_color.rgb*(.94+fleck*.10);
		vec3 beam=vec3(.42,.29,.205)*(.94+.09*fleck);
		color=mix(plaster,beam,timber*.88);
	}
	ALBEDO=lw_pixel_palette(color);
	ROUGHNESS=.98;
}
