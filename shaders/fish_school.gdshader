shader_type spatial;
render_mode cull_disabled,diffuse_lambert,specular_schlick_ggx;
uniform float world_time=0.0;
varying vec3 body_color;
void vertex() {
	VERTEX.x+=sin(world_time*8.0+float(INSTANCE_ID)*.73+VERTEX.z*8.0)*UV.y*.095;
	body_color=COLOR.rgb;
}
void fragment() {
	ALBEDO=body_color;
	ROUGHNESS=.45;
	SPECULAR=.48;
}
