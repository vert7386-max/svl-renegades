shader_type spatial;
render_mode cull_back, specular_disabled;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_tex = false;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 1.0;
uniform vec3 shade_tint : source_color = vec3(0.34, 0.30, 0.55);
uniform float band_edge = 0.06;
uniform float band_threshold = 0.18;

void fragment() {
	vec4 t = use_tex ? texture(albedo_tex, UV) : vec4(1.0);
	ALBEDO = albedo_color.rgb * t.rgb;
	ROUGHNESS = 1.0;
	EMISSION = emission_color.rgb * emission_energy;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) * ATTENUATION;
	float lit = smoothstep(band_threshold - band_edge, band_threshold + band_edge, ndl);
	// Hard 2-band cel shading: shadow band keeps a cool purple tint instead of going black.
	vec3 band = mix(shade_tint, vec3(1.0), lit);
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI * 0.9;
}
