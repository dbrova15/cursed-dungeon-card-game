shader_type spatial;

uniform vec4 bone_color : source_color = vec4(0.62, 0.566, 0.48, 1.0);
uniform vec4 pale_bone : source_color = vec4(0.73, 0.674, 0.567, 1.0);
uniform vec4 aged_bone : source_color = vec4(0.48, 0.402, 0.309, 1.0);
uniform vec4 dark_recess : source_color = vec4(0.148, 0.106, 0.070, 1.0);

varying vec3 bone_position;

float cell_value(vec3 cell) {
	vec3 key = fract(cell * 0.1031);
	key += dot(key, key.yzx + 33.33);
	return fract((key.x + key.y) * key.z);
}

float soft_noise(vec3 point) {
	vec3 cell = floor(point);
	vec3 part = fract(point);
	part = part * part * (3.0 - 2.0 * part);
	vec2 near_plane = vec2(
		mix(cell_value(cell), cell_value(cell + vec3(1, 0, 0)), part.x),
		mix(cell_value(cell + vec3(0, 1, 0)), cell_value(cell + vec3(1, 1, 0)), part.x)
	);
	vec2 far_plane = vec2(
		mix(cell_value(cell + vec3(0, 0, 1)), cell_value(cell + vec3(1, 0, 1)), part.x),
		mix(cell_value(cell + vec3(0, 1, 1)), cell_value(cell + vec3(1, 1, 1)), part.x)
	);
	return mix(mix(near_plane.x, near_plane.y, part.y), mix(far_plane.x, far_plane.y, part.y), part.z);
}

void vertex() {
	bone_position = VERTEX;
}

void fragment() {
	vec3 p = bone_position;
	vec3 axis_distance = abs(p);
	float near_edge = max(min(axis_distance.x, axis_distance.y), max(min(axis_distance.y, axis_distance.z), min(axis_distance.x, axis_distance.z)));
	float weathering = soft_noise(p * 3.6 + vec3(1.6, 4.2, 11.5));
	float streaks = soft_noise(vec3(p.x + p.y * 0.4, p.y, p.z - p.y * 0.35) * vec3(17.0, 3.1, 13.0) + 2.1);
	float mottling = soft_noise(p * 11.0 - vec3(2.7, 4.2, 15.8));
	float worn_edge = smoothstep(0.485, 0.54, near_edge) * (0.32 + 0.53 * weathering);

	vec3 bone = mix(bone_color.rgb, aged_bone.rgb, smoothstep(0.33, 0.79, weathering * 0.78 + mottling * 0.22) * 0.83);
	bone = mix(bone, pale_bone.rgb, worn_edge);
	bone *= 0.91 + 0.12 * mottling + 0.14 * streaks;

	float recess = clamp(UV.x, 0.0, 1.0);
	vec3 deposit = dark_recess.rgb * (0.80 + mottling * 0.31);
	ALBEDO = mix(bone, deposit, recess);
	AO = mix(1.0, 0.67, recess);
	ROUGHNESS = mix(0.81 - worn_edge * 0.17, 0.91, recess);
	SPECULAR = mix(0.29, 0.18, recess);
}
