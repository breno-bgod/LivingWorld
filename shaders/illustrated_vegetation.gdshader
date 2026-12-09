shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D art_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 art_tint : source_color = vec4(1.0);
uniform bool plant_motion = false;
uniform vec2 wind = vec2(0.0);
uniform vec3 player_position = vec3(-10000.0,0.0,-10000.0);
uniform float world_time = 0.0;

void vertex() {
	if (plant_motion) {
		vec3 origin = MODEL_MATRIX[3].xyz;
		float tip = clamp(1.0-UV.y,0.0,1.0);
		float phase = dot(origin.xz,vec2(.42,.31));
		float breeze = sin(world_time*2.2+phase)*.035;
		float force = clamp(dot(wind,vec2(.707,-.707)),-2.0,2.0)*.035;
		vec2 away = origin.xz-player_position.xz;
		float nearby = 1.0-smoothstep(.25,1.65,length(away));
		float push = clamp(dot(away,vec2(.707,-.707)),-1.0,1.0)*nearby*.21;
		VERTEX.x += (breeze+force+push)*tip;
		VERTEX.y -= nearby*.10*tip;
	}
}

void fragment() {
	vec4 pixel = texture(art_texture,UV);
	ALBEDO = pixel.rgb * art_tint.rgb;
	ALPHA = pixel.a;
	ALPHA_SCISSOR_THRESHOLD = .48;
	ROUGHNESS = .95;
}
