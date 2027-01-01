// LESED CRT screen (Godot 4.3+). Plays a sprite-sheet channel (4x2 frames of 128x96 by default)
// with scanlines, vignette and flicker. Unshaded: the screen is its own light.
shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D frames : source_color, filter_nearest, repeat_disable;
uniform int hframes = 4;
uniform int vframes = 2;
uniform float fps = 8.0;
uniform bool playing = true;
uniform int frame_offset = 0;
uniform float brightness : hint_range(0.0, 2.0) = 1.0;
uniform float scanlines : hint_range(0.0, 1.0) = 0.25;
uniform float line_count = 48.0;
uniform float vignette : hint_range(0.0, 1.0) = 0.45;
uniform float flicker : hint_range(0.0, 0.3) = 0.04;
uniform vec2 snap_resolution = vec2(320.0, 240.0);
// >= 0 freezes the clock at this time (for cutscenes and captures); -1 uses the engine TIME.
uniform float time_override = -1.0;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (snap_resolution.x > 0.0 && clip.w > 0.0) {
		vec2 half_res = snap_resolution * 0.5;
		clip.xy = floor(clip.xy / clip.w * half_res + 0.5) / half_res * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	int total = max(hframes * vframes, 1);
	float t = time_override >= 0.0 ? time_override : TIME;
	int f = playing ? int(floor(t * fps)) : 0;
	f = (f + frame_offset) % total;
	vec2 cell = vec2(float(f % hframes), float(f / hframes));
	vec2 uv = (cell + clamp(UV, vec2(0.001), vec2(0.999))) / vec2(float(hframes), float(vframes));
	vec3 c = texture(frames, uv).rgb;
	c *= 1.0 - scanlines * step(0.5, fract(UV.y * line_count));
	vec2 d = UV - 0.5;
	c *= 1.0 - vignette * dot(d, d) * 2.4;
	float n = fract(sin(floor(t * 24.0) * 12.9898) * 43758.5453);
	c *= brightness * (1.0 - flicker * n);
	ALBEDO = c;
}
