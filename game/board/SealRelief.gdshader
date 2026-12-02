shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec3 patina : source_color = vec3(0.41, 0.36, 0.28);
uniform vec3 worn_edge : source_color = vec3(0.60, 0.52, 0.40);

varying vec3 cast_position;
varying vec3 cast_normal;

float fleck(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	cast_position = VERTEX;
	cast_normal = NORMAL;
}

void fragment() {
	float face = smoothstep(0.079, 0.137, cast_position.y);
	float incline = 1.0 - smoothstep(0.66, 0.93, cast_normal.y);
	float wear = 0.91 + fleck(floor(cast_position.xz * 39.0)) * 0.16;
	vec3 aged = patina * mix(0.61, 1.0, face);
	ALBEDO = mix(aged, worn_edge, incline * smoothstep(0.043, 0.097, cast_position.y) * 0.73) * wear;
	METALLIC = 0.22;
	ROUGHNESS = 0.78;
}
