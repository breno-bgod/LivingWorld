// VAT technique inspired by shadecore_dev; independent implementation for
// Living World's procedurally generated character mesh. No external assets.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D vertex_animation : filter_nearest, repeat_disable;
uniform sampler2D normal_animation : filter_nearest, repeat_disable;
uniform int frames_per_clip = 12;
uniform int clip_count = 7;
varying vec3 body_color;

void vertex() {
	// No float bit-packing: compatible with reduced custom-data precision.
	int current = clamp(int(floor(INSTANCE_CUSTOM.r*float(clip_count))),0,clip_count-1);
	int previous = clamp(int(floor(INSTANCE_CUSTOM.g*float(clip_count))),0,clip_count-1);
	float phase = fract(max(INSTANCE_CUSTOM.b,0.0));
	float sample_frame = phase*float(frames_per_clip);
	int f0 = int(floor(sample_frame));
	int f1 = (f0+1)%frames_per_clip;
	float t = fract(sample_frame);
	int row = VERTEX_ID;
	ivec2 uv0 = ivec2(current*frames_per_clip+f0,row);
	ivec2 uv1 = ivec2(current*frames_per_clip+f1,row);
	vec3 p = mix(texelFetch(vertex_animation,uv0,0).rgb,
		texelFetch(vertex_animation,uv1,0).rgb,t);
	vec3 n = mix(texelFetch(normal_animation,uv0,0).rgb,
		texelFetch(normal_animation,uv1,0).rgb,t);
	float blend = smoothstep(0.0,1.0,clamp(INSTANCE_CUSTOM.a,0.0,1.0));
	if (current!=previous && blend<0.999) {
		ivec2 old0 = ivec2(previous*frames_per_clip+f0,row);
		ivec2 old1 = ivec2(previous*frames_per_clip+f1,row);
		vec3 old_p = mix(texelFetch(vertex_animation,old0,0).rgb,
			texelFetch(vertex_animation,old1,0).rgb,t);
		vec3 old_n = mix(texelFetch(normal_animation,old0,0).rgb,
			texelFetch(normal_animation,old1,0).rgb,t);
		p = mix(old_p,p,blend);
		n = mix(old_n,n,blend);
	}
	VERTEX = p;
	NORMAL = length(n)>0.001 ? normalize(n) : vec3(0.0,1.0,0.0);
	int part = int(round(UV2.x));
	body_color = COLOR.rgb;
	if (part==1) { body_color=vec3(0.84,0.64,0.44); }
	else if (part==2) { body_color=mix(vec3(0.20,0.13,0.08),vec3(0.64,0.64,0.61),step(0.5,COLOR.a)); }
	else if (part==3) { body_color=vec3(0.08,0.10,0.09); }
	else if (part==4) { body_color=vec3(0.20,0.24,0.27); }
	else if (part==5) { body_color=vec3(0.23,0.16,0.11); }
	else if (part==6) { body_color=vec3(0.47,0.29,0.14); }
	else if (part==7) { body_color=vec3(0.65,0.67,0.68); }
}
void fragment() {
	ALBEDO=body_color;
	ROUGHNESS=0.92;
}
