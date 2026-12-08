// Depth-only screen-space outline adapted from the user's supplied concept.
// Godot 4.3+ reversed Z, GL Compatibility. No normal or color-buffer copy.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, blend_mix;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 ink_color : source_color = vec3(.10,.13,.14);
uniform vec3 mist_color : source_color = vec3(.65,.73,.77);
uniform float thickness : hint_range(1.0,4.0)=1.5;
uniform float intensity : hint_range(0.0,1.0)=.72;
uniform float edge_threshold : hint_range(.02,.5)=.10;
uniform float fog_amount=0.0;
uniform float fog_start=117.0;
uniform float fog_end=133.0;
uniform int quality : hint_range(1,2)=1;

void vertex() {
	// Reverse-Z near plane in Godot 4.3+. CPU bounds are set on the quad.
	POSITION=vec4(VERTEX.xy,1.0,1.0);
}

float linear_depth(vec2 uv,mat4 inv_proj) {
	float raw=texture(depth_texture,clamp(uv,vec2(0.0),vec2(1.0))).r;
	// OpenGL's NDC Z range is [-1,1], unlike the Forward+ renderer.
	vec3 ndc=vec3(uv*2.0-1.0,raw*2.0-1.0);
	vec4 p=inv_proj*vec4(ndc,1.0);
	return -p.z/max(abs(p.w),.000001);
}

float edge_pair(float center,float a,float b,float threshold) {
	// Second difference rejects a constant planar depth slope. This is
	// essential for the orthographic camera over broad sloped terrain.
	float curvature=abs(a+b-2.0*center);
	float jump=max(abs(a-center),abs(b-center));
	float response=min(curvature,jump);
	return smoothstep(threshold,threshold*2.5,response);
}

void fragment() {
	vec2 uv=SCREEN_UV;
	vec2 e=vec2(thickness)/VIEWPORT_SIZE;
	float d=linear_depth(uv,INV_PROJECTION_MATRIX);
	float threshold=edge_threshold;
	float l=linear_depth(uv-vec2(e.x,0.0),INV_PROJECTION_MATRIX);
	float r=linear_depth(uv+vec2(e.x,0.0),INV_PROJECTION_MATRIX);
	float u=linear_depth(uv-vec2(0.0,e.y),INV_PROJECTION_MATRIX);
	float b=linear_depth(uv+vec2(0.0,e.y),INV_PROJECTION_MATRIX);
	float edge=max(edge_pair(d,l,r,threshold),edge_pair(d,u,b,threshold));
	float nearest=min(d,min(min(l,r),min(u,b)));
	if (quality==2) {
		vec2 diag=e*.70710678;
		float a=linear_depth(uv-diag,INV_PROJECTION_MATRIX);
		float c=linear_depth(uv+diag,INV_PROJECTION_MATRIX);
		float f=linear_depth(uv+vec2(-diag.x,diag.y),INV_PROJECTION_MATRIX);
		float g=linear_depth(uv+vec2(diag.x,-diag.y),INV_PROJECTION_MATRIX);
		edge=max(edge,max(edge_pair(d,a,c,threshold),edge_pair(d,f,g,threshold)));
		nearest=min(nearest,min(min(a,c),min(f,g)));
	}
	float haze=smoothstep(fog_start,max(fog_start+.01,fog_end),nearest)*fog_amount;
	float opacity=edge*intensity*(1.0-haze*.95);
	if (opacity<.01) { discard; }
	ALBEDO=mix(ink_color,mist_color,haze);
	ALPHA=clamp(opacity,0.0,1.0);
}
