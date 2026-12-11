// Common luminance ramp, preserving hue.
vec3 lw_pixel_palette(vec3 color) {
	color=clamp(color,vec3(0.0),vec3(1.0));
	float y=dot(color,vec3(.299,.587,.114));
	float shade=floor(y*24.0+.5)/24.0;
	vec3 tone=mix(color,vec3(y),.08);
	return clamp(tone*(shade+.035)/(y+.035),vec3(0.0),vec3(1.0));
}
