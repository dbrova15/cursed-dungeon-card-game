shader_type canvas_item;
render_mode unshaded;

uniform sampler2D fog_density : filter_linear, repeat_disable;
uniform float playhead : hint_range(0.0, 5.4, 0.01) = 0.0;
uniform bool foreground = false;

float lattice(vec2 point) {
	vec3 seed = fract(vec3(point.xyx) * 0.1031);
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.x + seed.y) * seed.z);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 weight = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	float top = mix(lattice(cell), lattice(cell + vec2(1.0, 0.0)), weight.x);
	float bottom = mix(lattice(cell + vec2(0.0, 1.0)), lattice(cell + vec2(1.0)), weight.x);
	return mix(top, bottom, weight.y);
}

float plume(vec2 uv, vec2 center, vec2 size, float mirror, vec2 warp) {
	vec2 local_uv = (uv - center) / size + vec2(warp.x * 0.06, warp.y * 0.15);
	local_uv.x *= mirror;
	local_uv += 0.5;
	// Use the soft density field authored for the catacomb mist.
	vec2 bounds_min = vec2(85.0 / 1024.0, 105.0 / 512.0);
	vec2 bounds_max = vec2(940.0 / 1024.0, 381.0 / 512.0);
	vec2 sample_uv = mix(bounds_min, bounds_max, clamp(local_uv, vec2(0.0), vec2(1.0)));
	return texture(fog_density, sample_uv).a * (255.0 / 123.0);
}

void fragment() {
	float t = playhead;
	float warp_x = value_noise(UV * 7.0 + vec2(-0.18, 0.57) * t + vec2(8.3, 10.1)) - 0.5;
	float warp_y = value_noise(UV * vec2(4.4, 7.6) + vec2(0.16, 0.62) * t) - 0.5;
	vec2 drifting = UV + vec2(warp_x * 0.061, t * 0.066 + warp_y * 0.072);
	float grain = 0.51 * value_noise(drifting * vec2(7.0, 12.0) + 13.0);
	grain += 0.29 * value_noise(drifting * vec2(15.0, 25.0) + 27.0);
	grain += 0.15 * value_noise(drifting * vec2(32.0, 46.0) + 41.0);
	grain += 0.05 * value_noise(drifting * vec2(68.0, 88.0) + 63.0);
	float detail = smoothstep(0.18, 0.79, grain);
	float fade = 1.0 - smoothstep(4.18, 5.25, t);

	if (foreground) {
		float rise = smoothstep(1.55, 4.55, t);
		float mist = plume(UV, vec2(0.51 + 0.16 * rise, 1.13 - 0.25 * rise),
			vec2(1.22, 0.49), -1.0, vec2(warp_x, warp_y));
		mist *= (0.35 + 0.74 * detail) * smoothstep(1.45, 3.90, t) * fade;
		mist *= smoothstep(0.52, 0.92, UV.y) * mix(0.42, 1.0, smoothstep(0.12, 0.36, abs(UV.x - 0.5)));
		COLOR = vec4(vec3(49.0, 65.0, 40.0) / 255.0, mist * 0.18);
	} else {
		float left_rise = smoothstep(0.52, 4.38, t);
		float right_rise = smoothstep(0.79, 4.62, t);
		float bank_rise = smoothstep(0.46, 3.57, t);
		float left = plume(UV, vec2(0.31 - 0.105 * left_rise, 1.01 - 0.45 * left_rise),
			vec2(0.78, 0.54 + 0.17 * left_rise), 1.0, vec2(warp_x, warp_y));
		float right = plume(UV, vec2(0.69 + 0.11 * right_rise, 1.10 - 0.46 * right_rise),
			vec2(0.73, 0.57 + 0.16 * right_rise), -1.0, vec2(warp_x, -warp_y));
		float bank = plume(UV, vec2(0.53 - 0.09 * bank_rise, 1.13 - 0.28 * bank_rise),
			vec2(1.25, 0.48), 1.0, vec2(-warp_x, warp_y));
		float density = (0.67 * left + 0.67 * right + 0.34 * bank);
		density *= (0.34 + 0.93 * detail) * smoothstep(0.49, 2.76, t);
		float mist = (1.0 - exp(-1.19 * density)) * fade;
		vec2 radius = (UV - vec2(0.50, 0.55)) / vec2(0.73, 0.74);
		float illumination = smoothstep(0.06, 1.29, t) * (1.0 - 0.53 * smoothstep(2.23, 4.84, t));
		illumination *= 1.0 - smoothstep(4.58, 5.25, t);
		float background = illumination * mix(0.20, 1.0, exp(-3.0 * dot(radius, radius)));
		vec3 color = vec3(4.0) + vec3(9.0, 9.0, 6.0) * background + vec3(59.0, 78.0, 49.0) * mist;
		float edge = smoothstep(0.0, 0.34, t) * (1.0 - smoothstep(4.92, 5.29, t));
		COLOR = vec4(color * edge / 255.0, 1.0);
	}
}
