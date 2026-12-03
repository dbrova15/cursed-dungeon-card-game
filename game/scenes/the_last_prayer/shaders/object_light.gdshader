shader_type canvas_item;
render_mode unshaded;

uniform float base_tone = 0.9;
uniform float response = 0.45;
uniform float fire_energy = 0.0;
uniform vec2 light_origin = vec2(1865.0, 574.0);
uniform vec2 falloff = vec2(350.0, 420.0);

varying vec2 scene_point;

void vertex() {
	scene_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 dist = (scene_point - light_origin) / falloff;
	float weight = 1.0 - smoothstep(0.15, 1.0, length(dist));
	COLOR.rgb *= base_tone + vec3(1.0, 0.56, 0.27) * weight * fire_energy * response;
}
