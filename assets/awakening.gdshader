shader_type canvas_item;
uniform sampler2D view : hint_screen_texture, repeat_disable, filter_linear;
uniform float awake : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = SCREEN_UV - 0.5;
	float focus = 1.0 - awake;
	vec2 blur = SCREEN_PIXEL_SIZE * 8.0 * focus;
	vec3 scene = texture(view, SCREEN_UV).rgb;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		scene += texture(view, SCREEN_UV + vec2(cos(a), sin(a)) * blur).rgb;
	}
	float blink = 0.24 * exp(-pow(abs(awake - 0.38) * 24.0, 2.0));
	float lid = abs(p.y) + p.x * p.x * focus + blink;
	float opening = awake * 0.86;
	float light = 1.0 - smoothstep(opening - 0.15, opening, lid);
	COLOR = vec4(scene / 9.0 * light * (1.0 - focus * 0.6), 1.0);
}
