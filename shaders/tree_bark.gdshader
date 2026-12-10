shader_type spatial;
render_mode diffuse_toon, specular_disabled;
#include "res://shaders/pixel_palette.gdshaderinc"
uniform vec4 bark_color : source_color = vec4(.32,.23,.15,1.0);
varying vec3 bark_pos;
void vertex(){bark_pos=VERTEX;}
void fragment(){
	// Low-cost bark furrows use local geometry, not extra texture fetches.
	float groove=sin(UV.x*75.398+sin(UV.y*10.0)*1.4+sin(UV.y*23.0)*.42);
	float fine=sin(UV.x*182.21+sin(UV.y*36.0)*.55);
	float tone=.83+groove*.095+fine*.025;
	ALBEDO=lw_pixel_palette(bark_color.rgb*(floor(tone*6.0+.5)/6.0));
	ROUGHNESS=.98;
}
