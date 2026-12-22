shader_type canvas_item;
// Weather and light on top of a still painting: rain, drifting fog, a far flash of lightning and a neon sign that is never
// quite steady. `t` is stepped by script about twelve times a second.

uniform sampler2D streaks : filter_linear_mipmap, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform float rain = 0.0;
uniform float fog = 0.0;
uniform float flash = 0.0;
uniform float neon = 0.0;
uniform vec4 neon_box = vec4(0.0);
uniform vec3 neon_color : source_color = vec3(0.25, 1.0, 0.62);
uniform float glow = 0.0;
uniform vec4 glow_box = vec4(0.0);
uniform vec3 glow_color : source_color = vec3(1.0, 0.74, 0.36);
uniform vec4 rain_box = vec4(0.0, 0.0, 1.0, 1.0);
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

void fragment() {
	vec2 uv = (UV - 0.5) * cover + 0.5 + shift;
	vec3 color = texture(TEXTURE, uv).rgb;
	vec2 p = uv * vec2(aspect, 1.0);
	float inside = step(rain_box.x, uv.x) * step(uv.x, rain_box.x + rain_box.z) * step(rain_box.y, uv.y) * step(uv.y, rain_box.y + rain_box.w);
	float near = texture(streaks, p * 1.35 + vec2(t * 0.1, -t * 1.5)).r;
	float far = texture(streaks, p * 2.6 + vec2(t * 0.07 + 0.31, -t * 1.05)).r;
	color += (near * 0.2 + far * 0.11) * rain * inside * vec3(0.82, 0.88, 1.0);
	float drift = texture(clouds, p * 0.55 + vec2(t * 0.012, 0.0)).r * 0.6 + texture(clouds, p * 1.1 - vec2(t * 0.019, 0.1)).r * 0.4;
	color = mix(color, vec3(0.55, 0.52, 0.5), fog * smoothstep(0.3, 0.85, drift) * smoothstep(0.05, 0.75, uv.y) * 0.5);
	color += color * flash * vec3(0.9, 0.95, 1.25) * (1.0 - uv.y * 0.6);
	color += neon_color * pool(uv, neon_box, 1.5) * neon;
	color += glow_color * pool(uv, glow_box, 0.9) * glow;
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
