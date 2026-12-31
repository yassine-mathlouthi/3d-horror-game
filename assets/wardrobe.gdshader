shader_type canvas_item;
render_mode unshaded;

void fragment() {
	float gap = abs(fract((UV.y - 0.5) * 13.0 + 0.5) - 0.5);
	float slit = 1.0 - smoothstep(0.21, 0.25, gap);
	slit *= 1.0 - smoothstep(0.165, 0.18, abs(UV.y - 0.5));
	slit *= 1.0 - smoothstep(0.28, 0.42, abs(UV.x - 0.5));
	COLOR = vec4(0.014, 0.01, 0.008, 1.0 - slit * 0.94);
}
