shader_type canvas_item;
// Screen changes: the lamp dims toward the upper left and comes back up. k = 0 open, 1 closed.
uniform float k = 0.0;
uniform vec2 aspect = vec2(1.0);
uniform bool plain = false;  // reduce motion: an even fade
uniform vec3 shade : source_color = vec3(0.055, 0.02, 0.013);

void fragment() {
	float d = length((UV - vec2(0.3, 0.24)) * aspect);
	float edge = mix(1.9, -0.7, k);
	COLOR = vec4(shade, plain ? k : smoothstep(edge, edge + 0.7, d));
}
