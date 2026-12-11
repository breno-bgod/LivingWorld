shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled;
#include "res://shaders/character_wet.gdshaderinc"
#include "res://shaders/pixel_palette.gdshaderinc"

uniform vec4 base_color : source_color = vec4(1.0);
uniform bool use_mesh_colors = false;
uniform int material_part = 0;
uniform float wetness = 0.0;
uniform float rain_exposure = 1.0;
uniform float rain_amount = 0.0;
uniform float weather_time = 0.0;
uniform float wet_detail = 1.0;
uniform float wet_daylight = 1.0;
uniform vec3 actor_origin = vec3(0.0);
varying vec3 relative_position;

void vertex() {
	relative_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz-actor_origin;
}
void fragment() {
	vec3 color=base_color.rgb*(use_mesh_colors ? COLOR.rgb : vec3(1.0));
	float rough=0.92;
	float spec=0.08;
	vec3 n=normalize(NORMAL);
	vec3 glow=vec3(0.0);
	float detail=wet_detail*(1.0-smoothstep(0.025,0.12,length(fwidth(relative_position))));
	cw_surface(material_part,relative_position,n,VIEW,INV_VIEW_MATRIX,VIEW_MATRIX,
		wetness,rain_exposure,rain_amount,weather_time,detail,wet_daylight,color,rough,spec,n,glow);
	ALBEDO=lw_pixel_palette(color);
	ROUGHNESS=rough;
	SPECULAR=spec;
	NORMAL=n;
	EMISSION=glow*.32;
}
