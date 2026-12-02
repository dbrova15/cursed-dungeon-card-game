shader_type spatial;
render_mode cull_disabled;

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(52.17, 183.1))) * 43758.5453);
}

void fragment() {
	vec2 p = UV * 13.0;
	vec2 cell = floor(p);
	float distance_near = 5.0;
	float distance_far = 5.0;
	float coal = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 offset = vec2(float(x), float(y));
			vec2 id = cell + offset;
			vec2 center = offset + vec2(hash(id), hash(id + 9.0));
			float distance_to_center = length(center - fract(p));
			if (distance_to_center < distance_near) {
				distance_far = distance_near;
				distance_near = distance_to_center;
				coal = hash(id + 21.2);
			} else {
				distance_far = min(distance_far, distance_to_center);
			}
		}
	}
	float crack = 1.0 - smoothstep(0.01, 0.13, distance_far - distance_near);
	float glow = crack * (0.28 + coal * 0.51) * (0.85 + sin(TIME * 5.1 + coal * 14.9) * 0.15);
	ALBEDO = mix(vec3(0.09, 0.047, 0.024), vec3(0.21, 0.09, 0.021), coal);
	ROUGHNESS = 0.96;
	EMISSION = vec3(0.96, 0.19, 0.022) * glow;
}
