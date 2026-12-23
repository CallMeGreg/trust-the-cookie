shader_type canvas_item;
// Steam over a cup: thin sheets that lean and curl, brighter along their folds, torn open and gone before they reach the top.
// Everything is read from noise that travels upward. `t` is stepped by script.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float strength = 0.34;
uniform float t = 0.0;

float hump(float x) {
	return exp(-x * x);
}

float sheet(vec2 uv, float up, float seed, float at, float width) {
	float rise = up * 0.62 - t * 0.085;
	float lean = (texture(noise, vec2(seed, rise * 0.4)).r - 0.5) * 0.9 + (texture(noise, vec2(seed + 0.41, rise * 1.1)).r - 0.5) * 0.2;
	float d = (uv.x - at - lean * smoothstep(0.0, 0.7, up)) / (width * (0.45 + 0.95 * up));
	float body = exp(-d * d * 1.6) * 0.5;
	float fold = hump((d - 0.75) * 3.4) + 0.75 * hump((d + 0.8) * 3.8);
	float torn = smoothstep(0.18, 0.72, texture(noise, vec2(d * 0.16 + seed * 3.0, rise * 1.1)).r);
	return (body + fold * 0.6) * torn;
}

void fragment() {
	float up = 1.0 - UV.y;
	float wisps = sheet(UV, up, 0.13, 0.44, 0.15) + sheet(UV, up, 0.57, 0.58, 0.11) * 0.8 + sheet(UV, up, 0.83, 0.5, 0.22) * 0.5;
	float ends = smoothstep(0.0, 0.14, up) * (1.0 - smoothstep(0.42, 0.98, up)) * smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	COLOR = vec4(vec3(1.0, 0.93, 0.84), min(wisps * ends * strength, 0.6));
}
