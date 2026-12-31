shader_type canvas_item;
render_mode unshaded;

uniform sampler2D portrait : source_color, filter_linear, repeat_disable;
uniform bool signal_lost = false;

float noise(vec2 p) {
	return fract(52.982 * fract(dot(p, vec2(0.06711, 0.005837))));
}

void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 uv = (UV - vec2(0.73, 0.45)) * vec2(aspect * 0.7914, 1.0) * 0.82
		+ vec2(0.425, 0.47);
	float frame = floor(TIME * 12.0);
	float tear = step(0.994, noise(vec2(floor(FRAGCOORD.y / 6.0), frame)));
	uv.x += tear * 0.005;
	vec3 face = texture(portrait, uv).rgb;
	float red = max(face.r - face.g, 0.0);
	vec3 silver = vec3(0.68, 0.8, 0.81) * pow(face.g, 2.1);
	vec3 crimson = vec3(0.83, 0.035, 0.018) * pow(red, 2.3);
	if (signal_lost) {
		silver *= vec3(1.15, 0.32, 0.28);
		vec2 eye = (uv - vec2(0.428, 0.47)) * vec2(1.0, 2.5);
		crimson += vec3(1.0, 0.08, 0.025) * exp(-38.0 * length(eye));
	}
	float mask = smoothstep(0.29, 0.68, UV.x) * smoothstep(0.0, 0.18, uv.x);
	mask *= 1.0 - smoothstep(0.19, 0.68, length(uv - vec2(0.425, 0.47)));
	mask *= smoothstep(0.0, 0.14, uv.y) * (1.0 - smoothstep(0.7, 1.0, uv.y));
	float scan = 0.92 + 0.08 * cos(FRAGCOORD.y * 2.094);
	if (signal_lost) {
		mask *= smoothstep(0.75, 1.35, aspect);
	}
	float grain = noise(FRAGCOORD.xy + frame) - 0.5;
	vec3 base = vec3(0.025, 0.033, 0.038);
	COLOR = vec4(base + (silver + crimson) * mask * scan + grain * (0.03 + mask * 0.07), 1.0);
}
