shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D art_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 art_tint : source_color = vec4(1.0);
uniform bool plant_motion = false;
uniform vec2 wind = vec2(0.0);
uniform vec3 player_position = vec3(-10000.0,0.0,-10000.0);
uniform float world_time = 0.0;
uniform vec3 scene_tint : source_color = vec3(0.84,0.86,0.82);
uniform bool clean_edges = true;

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
	// Cutout sprites retain their painted lighting. Weather and time of day
	// are applied once through scene_tint, rather than diffuse + ambient.
	if (pixel.a < .58) { discard; }
	// Suppress light matte contamination only on the outer edge. Do not
	// remove white plaster, clouds, flowers or other opaque interior detail.
	if (clean_edges && min(pixel.r,min(pixel.g,pixel.b)) > .67) {
		vec2 step_uv = 1.5 / vec2(textureSize(art_texture,0));
		vec4 a = texture(art_texture,UV+vec2(step_uv.x,0.0));
		vec4 b = texture(art_texture,UV-vec2(step_uv.x,0.0));
		vec4 c = texture(art_texture,UV+vec2(0.0,step_uv.y));
		vec4 d = texture(art_texture,UV-vec2(0.0,step_uv.y));
		float edge = min(min(a.a,b.a),min(c.a,d.a));
		if (edge < .45) {
			vec3 sum = vec3(0.0);
			float weight = 0.0;
			if (a.a>.85 && min(a.r,min(a.g,a.b))<.67) { sum+=a.rgb; weight+=1.0; }
			if (b.a>.85 && min(b.r,min(b.g,b.b))<.67) { sum+=b.rgb; weight+=1.0; }
			if (c.a>.85 && min(c.r,min(c.g,c.b))<.67) { sum+=c.rgb; weight+=1.0; }
			if (d.a>.85 && min(d.r,min(d.g,d.b))<.67) { sum+=d.rgb; weight+=1.0; }
			if (weight>0.0) { pixel.rgb=mix(pixel.rgb,sum/weight,.88); }
			else if (pixel.a<.94) { discard; }
		}
	}
	ALBEDO = pixel.rgb * art_tint.rgb * scene_tint;
	ALPHA = pixel.a;
	ALPHA_SCISSOR_THRESHOLD = .58;
}
