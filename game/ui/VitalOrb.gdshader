shader_type canvas_item;

uniform float fill_ratio : hint_range(0.0, 1.0) = 1.0;
uniform vec4 liquid_tint : source_color = vec4(0.91, 0.045, 0.065, 1.0);
uniform float wave_speed : hint_range(0.0, 2.0) = 0.55;
uniform float wave_amplitude : hint_range(0.0, 0.08) = 0.045;

float reflection(vec2 position, vec2 center, vec2 radius) {
	vec2 distance_from_center = (position - center) / radius;
	return exp(-2.0 * dot(distance_from_center, distance_from_center));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float glass_edge = 0.87;
	vec2 interior = p / glass_edge;
	float depth = sqrt(max(0.0, 1.0 - dot(interior, interior)));
	vec3 normal = normalize(vec3(interior, depth));
	float light = clamp(dot(normal, normalize(vec3(-0.45, -0.58, 0.90))), 0.0, 1.0);

	float near_surface = smoothstep(0.0, 0.04, fill_ratio) * (1.0 - smoothstep(0.96, 1.0, fill_ratio));
	float phase = TIME * wave_speed;
	float crest = 0.75 * sin(5.0 * p.x - phase) + 0.25 * sin(8.0 * p.x + phase * 0.7);
	float surface_y = mix(0.94, -0.94, fill_ratio) - 0.085 * p.x * p.x + crest * wave_amplitude * near_surface;
	float filled = smoothstep(surface_y - 0.012, surface_y + 0.015, p.y);
	float surface_line = reflection(vec2(0.0, p.y), vec2(0.0, surface_y), vec2(1.0, 0.035));
	float texture_ripple = sin(14.0 * p.x + 29.0 * p.y + sin(17.0 * p.x - phase)) * 0.016;
	float glow = reflection(p, vec2(0.05, 0.33), vec2(0.62, 0.66));
	vec3 liquid = liquid_tint.rgb * (0.12 + 0.49 * light + 0.22 * glow + texture_ripple);
	liquid += vec3(0.32, 0.055, 0.030) * surface_line * near_surface;
	vec3 glass = mix(vec3(0.025, 0.016, 0.025), vec3(0.14, 0.075, 0.09), light * depth);
	vec3 interior_color = mix(glass, liquid, filled);

	float upper_glint = reflection(p, vec2(-0.34, -0.45), vec2(0.29, 0.14));
	float clear_glint = reflection(p, vec2(-0.40, -0.51), vec2(0.12, 0.05));
	float lower_glint = reflection(p, vec2(0.37, 0.46), vec2(0.20, 0.11));
	float fresnel = pow(1.0 - depth, 3.0);
	interior_color += vec3(0.85, 0.60, 0.49) * (0.30 * upper_glint + 0.55 * clear_glint);
	interior_color += vec3(0.43, 0.19, 0.16) * (0.45 * lower_glint + 0.12 * fresnel);

	float bevel = smoothstep(0.88, 0.925, radius) * (1.0 - smoothstep(0.94, 0.98, radius));
	vec3 rim = mix(vec3(0.055, 0.040, 0.034), vec3(0.43, 0.36, 0.27), bevel * (0.52 + 0.45 * light));
	vec3 color = mix(interior_color, rim, smoothstep(0.864, 0.883, radius));
	COLOR = vec4(color, 1.0 - smoothstep(0.97, 1.0, radius));
}
