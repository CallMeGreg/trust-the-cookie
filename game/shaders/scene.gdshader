shader_type canvas_item;
// Weather and light on top of a still painting: rain, drifting fog, a far flash of lightning, a neon sign that is never
// quite steady and a fortune that shimmers. `t` is stepped by script, twelve times a second or a little more.

uniform sampler2D streaks : filter_linear_mipmap, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform sampler2D places : filter_linear, hint_default_white;  // red: where it rains, green: what shimmers
uniform float rain = 0.0;
uniform float shimmer = 0.0;
uniform vec4 paper = vec4(0.0, 0.0, 1.0, 1.0);  // the fortune, from the cookie to its free end
uniform float fog = 0.0;
uniform float flash = 0.0;
uniform float neon = 0.0;
uniform vec4 neon_box = vec4(0.0);
uniform vec3 neon_color : source_color = vec3(0.25, 1.0, 0.62);
uniform float glow = 0.0;
uniform vec4 glow_box = vec4(0.0);
uniform vec3 glow_color : source_color = vec3(1.0, 0.74, 0.36);
uniform float fade_left = 0.0;
uniform float fade_bottom = 0.0;
uniform float fade_top = 0.0;
uniform float t = 0.0;
uniform vec2 cover = vec2(1.0);
uniform vec2 shift = vec2(0.0);
uniform float aspect = 1.5;
uniform float radius = 0.0;
uniform vec2 box_size = vec2(100.0);

float pool(vec2 uv, vec4 b, float spread) {
	vec2 d = (uv - (b.xy + b.zw * 0.5)) / max(b.zw * spread, vec2(0.001));
	return exp(-dot(d, d) * 2.0);
}

float hump(float x) {
	return exp(-x * x);
}

// Light that wanders along the paper from the cookie to its end, slowly, and then leaves it alone for a moment.
vec3 shimmer_on(vec2 p) {
	vec2 from = paper.xy * vec2(aspect, 1.0);
	vec2 along = (paper.zw * vec2(aspect, 1.0)) - from;
	float at = dot(p - from, along) / dot(along, along);
	float sweep = fract(t / 7.0) * 2.0 - 0.45;
	float band = hump((at - sweep) / 0.18) + 0.5 * hump((at - sweep + 0.36) / 0.07);
	float fibers = texture(clouds, p * vec2(31.0, 37.0)).r;
	float glint = smoothstep(0.7, 1.0, texture(clouds, p * 53.0 + vec2(t * 0.05, -t * 0.03)).r);
	return vec3(1.0, 0.85, 0.5) * band * (0.34 + 0.16 * fibers + 0.5 * glint) - vec3(0.05, 0.08, 0.13);
}

void fragment() {
	vec2 uv = (UV - 0.5) * cover + 0.5 + shift;
	vec3 color = texture(TEXTURE, uv).rgb;
	vec2 p = uv * vec2(aspect, 1.0);
	vec2 place = texture(places, uv).rg;
	float near = texture(streaks, p * 1.35 + vec2(t * 0.1, -t * 1.5)).r;
	float far = texture(streaks, p * 2.6 + vec2(t * 0.07 + 0.31, -t * 1.05)).r;
	color += (near * 0.2 + far * 0.11) * rain * place.r * vec3(0.82, 0.88, 1.0);
	float drift = texture(clouds, p * 0.55 + vec2(t * 0.012, 0.0)).r * 0.6 + texture(clouds, p * 1.1 - vec2(t * 0.019, 0.1)).r * 0.4;
	color = mix(color, vec3(0.55, 0.52, 0.5), fog * smoothstep(0.3, 0.85, drift) * smoothstep(0.05, 0.75, uv.y) * 0.5);
	color += color * flash * vec3(0.9, 0.95, 1.25) * (1.0 - uv.y * 0.6);
	color += neon_color * pool(uv, neon_box, 1.5) * neon;
	color += glow_color * pool(uv, glow_box, 0.9) * glow;
	if (shimmer > 0.0) {
		color += shimmer_on(p) * place.g * shimmer;
	}
	color *= 1.0 - fade_left * (1.0 - smoothstep(0.0, 0.62, UV.x)) * 0.86;
	color *= 1.0 - fade_bottom * smoothstep(0.52, 0.92, UV.y) * 0.9;
	color *= 1.0 - fade_top * (1.0 - smoothstep(0.02, 0.42, UV.y)) * 0.62;
	float alpha = 1.0;
	if (radius > 0.0) {
		vec2 q = abs((UV - 0.5) * box_size) - box_size * 0.5 + radius;
		float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
		alpha = 1.0 - smoothstep(-0.8, 0.8, d);
	}
	COLOR = vec4(color, alpha);
}
