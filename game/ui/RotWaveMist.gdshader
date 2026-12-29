shader_type canvas_item;
render_mode unshaded;

uniform vec4 shadow_color : source_color = vec4(0.31, 0.33, 0.21, 1.0);
uniform vec4 mist_color : source_color = vec4(0.69, 0.71, 0.47, 1.0);
uniform float density : hint_range(0.15, 1.0) = 0.93;

// Координати оновлюються разом із картами; фаза зупиняється під час паузи.
uniform float source_x = 0.80;
uniform float impact_x = 0.48;
uniform float progress = 0.0;
uniform bool contacting = false;
uniform int outcome = 0;

float grain(vec2 p) {
	vec3 seed = fract(vec3(p.xyx) * 0.1031);
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.x + seed.y) * seed.z);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 weight = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(i + vec2(1, 0)), weight.x),
		mix(grain(i + vec2(0, 1)), grain(i + vec2(1, 1)), weight.x), weight.y);
}

float fog_density(vec2 p) {
	return cloud(p) * 0.57 + cloud(p * 2.07 + vec2(13.4, 7.1)) * 0.30
		+ cloud(p * 3.89 + vec2(5.2, 11.0)) * 0.13;
}

float profile(float y, float center, float spread) {
	return 1.0 - smoothstep(spread * 0.18, spread, abs(y - center));
}

void fragment() {
	vec2 uv = UV;
	float t = progress;
	float drift = contacting ? 1.0 + t : t;
	vec2 flow = vec2(uv.x * 8.1 + drift * 2.8, uv.y * 5.8 - drift * 0.60);
	float broad = cloud(flow * 0.59);
	float wisps = fog_density(flow + vec2(0.0, (broad - 0.5) * 1.35));
	float contour = uv.y + (broad - 0.5) * 0.20;
	float opacity;
	if (!contacting) {
		float front = mix(source_x - 0.09, impact_x - 0.025, pow(t, 0.98));
		float stream = smoothstep(front - 0.035, front + 0.12, uv.x + (broad - 0.5) * 0.06);
		float height = mix(0.18, 0.36, t);
		opacity = stream * profile(contour, 0.59, height) * smoothstep(0.0, 0.22, t);
	} else {
		float retreat = smoothstep(0.02, 0.91, t);
		float breaking = 1.0 - smoothstep(0.16, 0.96, t);
		// Щільний край підіймається вздовж щита й відступає до джерела.
		float edge = impact_x + 0.16 * retreat;
		float rebound = smoothstep(edge - 0.032, edge + 0.084, uv.x + (broad - 0.5) * 0.05);
		float roll = profile(contour, 0.59 - 0.22 * retreat, 0.32 + 0.10 * retreat);
		if (outcome != 0) {
			float curl = profile(uv.x, edge + 0.07, 0.14) * profile(contour, 0.46 - 0.21 * retreat, 0.24);
			roll = max(roll, curl * 1.45);
		}
		opacity = rebound * roll * breaking * (outcome == 0 ? 0.50 : 1.27);
		if (outcome != 2) {
			float leak = outcome == 1 ? 0.82 : 1.0;
			float front = mix(impact_x - 0.04, 0.06, smoothstep(0.0, 0.73, t));
			float spill = smoothstep(front - 0.055, front + 0.14, uv.x);
			float floor_band = profile(contour, outcome == 1 ? 0.73 : 0.61,
				(outcome == 1 ? 0.24 : 0.36) + 0.05 * retreat);
			opacity += leak * spill * floor_band * (1.0 - smoothstep(0.38, 1.0, t));
		}
	}
	float mask = (1.0 - smoothstep(source_x - 0.04, source_x + 0.17, uv.x))
		* smoothstep(0.0, 0.07, uv.x) * smoothstep(0.0, 0.11, uv.y)
		* (1.0 - smoothstep(0.83, 1.0, uv.y));
	float textured = opacity * smoothstep(0.11, 0.69, wisps) * mask;
	vec3 tint = mix(shadow_color.rgb, mist_color.rgb, smoothstep(0.23, 0.73, wisps));
	COLOR = vec4(tint, clamp(textured * density, 0.0, 0.79));
}
