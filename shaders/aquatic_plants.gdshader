shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float world_time=0.0;
uniform float storm=0.0;
varying vec3 blade_color;
varying float tip_weight;
void vertex() {
	vec3 root=MODEL_MATRIX[3].xyz;
	float h=UV.y;
	float sway=sin(root.x*.31+root.z*.23-world_time*1.6);
	vec3 off=vec3(.12*sway,0.0,.16+.10*sway)*(1.0+storm*.8)*h*h;
	VERTEX+=inverse(mat3(MODEL_MATRIX))*off;
	blade_color=COLOR.rgb;
	tip_weight=h;
}
void fragment() {
	ALBEDO=blade_color*mix(.66,1.15,tip_weight);
	ROUGHNESS=.9;
}
