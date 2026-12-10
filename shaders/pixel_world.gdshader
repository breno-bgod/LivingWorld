shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene_image : hint_screen_texture, filter_nearest, repeat_disable;
uniform float virtual_height=360.0;
uniform float palette_strength : hint_range(0.0,1.0)=.38;
#include "res://shaders/pixel_palette.gdshaderinc"
void fragment(){
	// Integer display pixels shared by terrain, sprites, geometry and effects.
	// Menus and HUD are drawn in a later CanvasLayer.
	vec2 resolution=1.0/SCREEN_PIXEL_SIZE;
	float block=max(1.0,floor(resolution.y/virtual_height+.5));
	vec2 sample_uv=(floor(SCREEN_UV*resolution/block)*block+vec2(block*.5))/resolution;
	vec3 color=texture(scene_image,clamp(sample_uv,vec2(0.0),vec2(1.0))).rgb;
	COLOR=vec4(mix(color,lw_pixel_palette(color),palette_strength),1.0);
}
