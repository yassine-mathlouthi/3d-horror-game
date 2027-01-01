// LESED PSX lit shader (Godot 4.3+, all renderers).
// Vertex snapping (wobble), affine texture mapping (warp), nearest filtering, PSX-style vertex fog.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_disable;
uniform vec4 albedo_color : source_color = vec4(1.0);
// > 0 makes the surface glow with its own texture (LEDs, bulbs, displays).
uniform float emission_strength : hint_range(0.0, 4.0) = 0.0;
// Vertex grid in screen pixels. Lower = more wobble. 0 turns snapping off.
uniform vec2 snap_resolution = vec2(320.0, 240.0);
// 1 = full PS1 texture warp, 0 = perspective-correct.
uniform float affine_strength : hint_range(0.0, 1.0) = 1.0;
uniform vec4 fog_color : source_color = vec4(0.02, 0.02, 0.03, 1.0);
uniform float fog_start = 3.0;
uniform float fog_end = 14.0;

varying vec3 affine_uv;
varying float fog_amount;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip = PROJECTION_MATRIX * view_pos;
	if (snap_resolution.x > 0.0 && clip.w > 0.0) {
		vec2 half_res = snap_resolution * 0.5;
		clip.xy = floor(clip.xy / clip.w * half_res + 0.5) / half_res * clip.w;
	}
	POSITION = clip;
	affine_uv = vec3(UV * clip.w, clip.w);
	fog_amount = clamp((-view_pos.z - fog_start) / max(fog_end - fog_start, 0.001), 0.0, 1.0);
}

void fragment() {
	vec2 uv = mix(UV, affine_uv.xy / affine_uv.z, affine_strength);
	vec4 tex = texture(albedo_texture, uv) * albedo_color;
	ALBEDO = tex.rgb * (1.0 - fog_amount);
	EMISSION = mix(tex.rgb * emission_strength, fog_color.rgb, fog_amount);
}
