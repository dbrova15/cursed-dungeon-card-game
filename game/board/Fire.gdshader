shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

instance uniform float phase = 0.0;
uniform vec3 amber : source_color = vec3(1.0, 0.29, 0.055);
uniform vec3 core : source_color = vec3(1.0, 0.8, 0.37);
uniform float flame_height : hint_range(0.2, 1.0) = 0.60;
uniform float spark_brightness : hint_range(0.0, 2.0) = 1.35;

float hash(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

float tongue(vec2 point, float center, float width, float height, float t) {
	float v = point.y / height;
	float bend = v * (sin(t * 3.2 + v * 5.4) * 0.095 + cos(t * 4.8 - v * 9.0) * 0.055);
	float edge = width * pow(max(1.0 - v, 0.0), 0.73);
	float distance_to_edge = abs(point.x - mix(center, center * 0.45, v) - bend) - edge;
	return (1.0 - smoothstep(-0.022, 0.021, distance_to_edge))
		* smoothstep(0.0, 0.11, v) * (1.0 - smoothstep(0.85, 1.0, v));
}

void fragment() {
	float t = TIME + phase;
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float f = 0.0;
	float h = 0.0;
	for (int i = 0; i < 5; i++) {
		float index = float(i);
		float sway = t + index * 2.57;
		float height = flame_height * (0.60 + 0.42 * hash(index + 1.0) + 0.18 * sin(sway * 3.6));
		float center = (index - 2.0) * 0.095;
		f += tongue(p, center, 0.081, height, sway) * 0.44;
		h += tongue(p, center, 0.049, height * 0.73, sway) * 0.43;
	}
	float sparks = 0.0;
	for (int j = 0; j < 8; j++) {
		float index = float(j);
		float time = t * (0.41 + 0.13 * hash(index + 2.0)) + index * 0.62;
		float age = fract(time);
		float seed = index + floor(time) * 13.13;
		vec2 spark = vec2((hash(seed) - 0.5) * (0.26 + age * 0.48) + 0.045 * sin(t * 3.9 + index), 0.25 + age * 0.73);
		float radius = (0.010 + hash(seed + 5.0) * 0.006) * (1.0 - 0.54 * age);
		sparks += (1.0 - smoothstep(radius * 0.22, radius, length((p - spark) * vec2(1.0, 0.88))))
			* sin(age * 3.14159) * spark_brightness;
	}
	float aura = exp(-length(vec2(p.x * 4.7, (p.y - 0.25) * 3.8)) * 4.0) * 0.16;
	ALBEDO = mix(amber, core, clamp(h * 1.65 + sparks, 0.0, 1.0));
	ALPHA = clamp(f + sparks + aura, 0.0, 1.0);
}
