shader_type canvas_item;
// The table under one warm lamp. `mood` blends the light of a meal: window light by day, lamp and neon by night.
// `t` is stepped by script about twelve times a second: painted motion, and far cheaper than redrawing every frame.

uniform sampler2D lamp_mask : filter_linear, repeat_disable;
uniform sampler2D window_mask : filter_linear, repeat_disable;
uniform sampler2D streaks : filter_linear_mipmap, repeat_enable;
uniform vec3 ambient = vec3(0.42, 0.34, 0.32);
uniform vec3 lamp : source_color = vec3(1.0, 0.68, 0.3);
uniform float lamp_power = 1.0;
uniform vec3 window : source_color = vec3(0.7, 0.78, 0.86);
uniform float window_power = 0.0;
uniform vec3 neon : source_color = vec3(0.2, 0.9, 0.6);
uniform float neon_power = 0.0;
uniform float rain = 0.0;
uniform float dip = 0.0;
uniform float t = 0.0;
uniform vec2 cover = vec2(1.0);
uniform vec2 aspect = vec2(1.0);

void fragment() {
	vec2 uv = (UV - 0.5) * cover + 0.5;
	vec3 wood = texture(TEXTURE, uv).rgb;
	float grey = dot(wood, vec3(0.3, 0.59, 0.11));
	wood = mix(vec3(grey), wood, 0.6) * vec3(0.94, 0.98, 0.78);  // the painting is redder than the approved table
	float lamp_light = texture(lamp_mask, UV).r;
	float win = texture(window_mask, UV).r;
	vec2 flow = UV * aspect * vec2(1.6, 1.1) + vec2(0.0, -t * 0.55);
	float wet = texture(streaks, flow).r * 0.6 + texture(streaks, flow * 1.7 + vec2(0.37, -t * 0.4)).r * 0.4;
	win *= 1.0 - rain * wet * 0.55;
	vec2 far = (UV - vec2(1.02, -0.02)) * aspect;
	float sign_glow = exp(-dot(far, far) * 2.6);
	vec3 light = ambient + lamp * lamp_light * lamp_power * 2.1 + window * win * window_power * 2.0;
	light += neon * sign_glow * neon_power;
	vec3 color = wood * light;
	color += lamp * pow(lamp_light, 3.0) * grey * lamp_power * 0.55;
	vec2 edge = (UV - vec2(0.44, 0.42)) * vec2(1.02, 0.94);
	color *= 1.0 - smoothstep(0.26, 0.9, length(edge)) * 0.62;
	color *= 1.0 - dip;
	COLOR = vec4(color, 1.0);
}
