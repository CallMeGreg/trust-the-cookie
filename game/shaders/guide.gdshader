shader_type canvas_item;
// The room goes dark except for up to four things, each with a gold edge. `k` fades it in, `beat` makes the edges breathe.

uniform vec4 hole_a = vec4(0.0);
uniform vec4 hole_b = vec4(0.0);
uniform vec4 hole_c = vec4(0.0);
uniform vec4 hole_d = vec4(0.0);
uniform vec2 box_size = vec2(100.0);
uniform float k = 0.0;
uniform float beat = 0.0;

const float RADIUS = 11.0;

float outside(vec2 p, vec4 r) {
	if (r.z <= 0.0) {
		return 1e5;
	}
	vec2 q = abs(p - r.xy - r.zw * 0.5) - r.zw * 0.5 + RADIUS;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - RADIUS;
}

void fragment() {
	vec2 p = UV * box_size;
	float d = min(min(outside(p, hole_a), outside(p, hole_b)), min(outside(p, hole_c), outside(p, hole_d)));
	float dark = smoothstep(-0.6, 0.6, d) * 0.78;
	float edge = 1.0 - smoothstep(0.7, 1.7, abs(d - 0.6));
	float glow = smoothstep(-0.5, 0.5, d) * exp(-max(d, 0.0) / (7.0 + 5.0 * beat)) * (0.3 + 0.3 * beat);
	float gold = clamp(edge + glow, 0.0, 1.0);
	vec3 color = mix(vec3(0.03, 0.01, 0.005), vec3(0.98, 0.76, 0.34), gold / max(gold + dark * (1.0 - gold), 0.001));
	COLOR = vec4(color, (gold + dark * (1.0 - gold)) * k);
}
