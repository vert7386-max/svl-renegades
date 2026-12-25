shader_type spatial;
render_mode cull_back;

uniform vec4 base_color : source_color = vec4(0.015, 0.015, 0.03, 1.0);
uniform vec4 glow_a : source_color = vec4(0.93, 0.44, 0.65, 1.0);
uniform vec4 glow_b : source_color = vec4(0.0, 0.9, 0.66, 1.0);
uniform vec4 label_color : source_color = vec4(0.75, 0.12, 0.42, 1.0);
uniform float label_radius = 3.4;
uniform float disc_radius = 23.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float r = length(wpos.xz);
	float groove = 0.5 + 0.5 * sin(r * 70.0);
	float band = smoothstep(label_radius + 0.5, label_radius + 0.7, r) * (1.0 - smoothstep(disc_radius - 1.6, disc_radius - 1.4, r));

	// Track gaps: thin glowing rings between "songs".
	float t = min(min(abs(r - 8.0), abs(r - 13.5)), abs(r - 18.5));
	float gap = smoothstep(0.14, 0.0, t) * band;

	// Beat pulse radiating outward from the label.
	float wave = smoothstep(0.88, 1.0, sin(r * 0.8 - TIME * 3.0) * 0.5 + 0.5) * band;

	vec3 alb = mix(base_color.rgb, base_color.rgb * 2.2, groove * band);
	vec3 emi = glow_a.rgb * wave * 0.7 + glow_b.rgb * gap * 1.4;

	if (r < label_radius) {
		alb = label_color.rgb;
		emi = label_color.rgb * 0.3;
		// spindle hole
		if (r < 0.22) {
			alb = vec3(0.02);
			emi = vec3(0.0);
		}
	}
	float label_edge = smoothstep(0.1, 0.0, abs(r - label_radius));
	emi += glow_b.rgb * label_edge * 1.6;

	ALBEDO = alb;
	METALLIC = 0.7;
	ROUGHNESS = mix(0.08, 0.38, groove * band);
	EMISSION = emi;
}
