shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

uniform vec4 outline_color : source_color = vec4(0.02, 0.01, 0.06, 1.0);
// Screen-space width in NDC units (2.0 = full screen height) so lines keep constant thickness.
uniform float outline_width = 0.0042;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 view_n = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
	vec2 dir = (PROJECTION_MATRIX * vec4(view_n, 0.0)).xy;
	if (length(dir) > 0.0001) {
		dir = normalize(dir);
		clip.xy += dir * outline_width * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
