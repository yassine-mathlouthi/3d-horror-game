shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D reflection : source_color, filter_linear, repeat_disable;
uniform float disturbance = 0.0;

void fragment() {
	vec2 uv = vec2(1.0 - UV.x, UV.y);
	float ripple = sin(uv.y * 48.0 + TIME * 7.0) * 0.016;
	ripple += sin(uv.y * 14.0 - TIME * 4.1) * 0.042;
	uv.x += disturbance * ripple;
	vec3 glass = texture(reflection, uv).rgb;
	vec3 ghost = texture(reflection, uv + vec2(0.09, -0.035)).rgb;
	glass = mix(glass, ghost.bgr, disturbance * 0.45);
	float edge = smoothstep(0.3, 0.75, length(UV - 0.5));
	ALBEDO = (glass * vec3(0.72, 0.84, 0.83) + vec3(0.022, 0.031, 0.031)) * (1.0 - edge * 0.8);
}
