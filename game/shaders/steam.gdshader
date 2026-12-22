shader_type canvas_item;
// Two thin ribbons of steam. `t` is stepped by script.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float t = 0.0;

void fragment() {
	float up = 1.0 - UV.y;
	float bend = (texture(noise, vec2(0.2, UV.y * 0.55 + t * 0.09)).r - 0.5) * 0.5 * up;
	float bend2 = (texture(noise, vec2(0.7, UV.y * 0.6 + t * 0.075)).r - 0.5) * 0.55 * up;
	float a = exp(-pow((UV.x - 0.42 - bend) * (15.0 - up * 7.0), 2.0));
	float b = exp(-pow((UV.x - 0.6 - bend2) * (17.0 - up * 9.0), 2.0)) * 0.7;
	float body = texture(noise, vec2(UV.x * 0.7, UV.y * 0.5 + t * 0.12)).r;
	float fade = smoothstep(0.0, 0.16, up) * (1.0 - smoothstep(0.35, 0.98, up));
	COLOR = vec4(vec3(1.0, 0.95, 0.88), (a + b) * fade * smoothstep(0.2, 0.8, body) * 0.3);
}
