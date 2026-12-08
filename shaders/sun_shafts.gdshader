// Adapted from Fake God Rays (Light Shafts) for Godot 4.
// MIT License. Copyright (c) 2026 gennai (https://gennai.itch.io)
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;
uniform vec4 ray_color : source_color=vec4(1.0,.86,.6,1.0);
uniform float intensity=0.0;
uniform float seed=0.0;
uniform float world_time=0.0;
uniform float haze=0.0;
uniform int quality=1;
float gr_hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float gr_noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(gr_hash(i),gr_hash(i+vec2(1.0,0.0)),f.x),
		mix(gr_hash(i+vec2(0.0,1.0)),gr_hash(i+vec2(1.0,1.0)),f.x),f.y);
}
void fragment() {
	float along=clamp(UV.y,0.0,1.0);
	float u=(UV.x-.5)*2.0/mix(.18,1.0,along);
	float side=1.0-smoothstep(.48,1.0,abs(u));
	if (side<.005) { discard; }
	float x=u*3.5+seed*3.7;
	float t=world_time*.28;
	float n=gr_noise(vec2(x,t));
	if (quality>1) {
		n=n*.65+gr_noise(vec2(x*1.9+31.0-t*1.3,t*.7+5.0))*.35;
	}
	float bright=smoothstep(.45,.78,n);
	float len=pow(1.0-along,1.2)*smoothstep(0.0,.13,along);
	ALBEDO=ray_color.rgb;
	ALPHA=clamp(mix(.20,1.0,bright*bright)*side*len*intensity*(1.0-haze*.50),0.0,.65);
}
