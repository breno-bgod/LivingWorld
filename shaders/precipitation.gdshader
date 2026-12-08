// Adapted from Simple Rain/Snow Shader by mo32167 (CC0 1.0).
// https://godotshaders.com/shader/simple-rain-snow-shader/
shader_type canvas_item;
render_mode unshaded;

uniform float effect_time;
uniform float amount : hint_range(0.0, 1.0);
uniform float snow : hint_range(0.0, 1.0);
uniform float wind;
uniform float daylight;

float weather_hash(float x) {
	return fract(sin(x * 18.34) * 51.78);
}

// One candidate per column in each layer avoids looping over every drop per pixel.
float weather_layer(vec2 uv, float columns, float speed, float seed) {
	float drift = mix(0.0, sin(uv.y * 12.0 + effect_time + seed) * 0.005, snow);
	float x = (uv.x - uv.y * wind + drift) * columns;
	float id = floor(x) + seed;
	float phase = weather_hash(id);
	float y = fract(uv.y - effect_time * speed * mix(0.65, 1.35, phase) + phase);
	float width = abs(fract(x) - 0.5);
	float column = 1.0 - smoothstep(mix(0.05, 0.10, snow), mix(0.19, 0.29, snow), width);
	float streak = smoothstep(1.0 - mix(0.062, 0.009, snow), 1.0, y);
	float flake = 1.0 - smoothstep(0.001, 0.005, abs(y - 0.5));
	return column * mix(streak, flake, snow) * step(weather_hash(id + 67.0), amount);
}

void fragment() {
	float near_layer = weather_layer(UV, 112.0, mix(1.25, 0.19, snow), 21.0);
	float far_layer = weather_layer(UV, 184.0, mix(0.78, 0.10, snow), 97.0);
	vec3 tint = mix(vec3(0.42, 0.55, 0.66), vec3(0.85, 0.92, 0.97), max(daylight, snow));
	COLOR = vec4(tint, (near_layer * 0.40 + far_layer * 0.22) * smoothstep(0.02, 0.35, amount));
}
