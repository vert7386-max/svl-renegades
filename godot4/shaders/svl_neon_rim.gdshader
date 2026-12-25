shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec4 rim_color : source_color = vec4(0.0, 0.9, 0.66, 1.0);
uniform float rim_power : hint_range(0.5, 8.0) = 2.8;
uniform float rim_intensity : hint_range(0.0, 3.0) = 0.85;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	ALBEDO = rim_color.rgb * rim_intensity * fresnel;
	ALPHA = clamp(fresnel * rim_color.a, 0.0, 1.0);
}
