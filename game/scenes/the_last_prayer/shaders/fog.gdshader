shader_type canvas_item;
render_mode unshaded;

uniform sampler2D gate_mask : filter_linear, repeat_disable;
uniform bool behind_gate = false;
uniform bool gate_probe = false;
uniform vec2 drift = vec2(0.027, 0.019);
uniform float phase = 0.0;
uniform float phase_rate = 0.22;
uniform float animation_time = 0.0;
uniform float motion = 0.0;

varying vec4 tint;
varying vec2 scene_point;

void vertex() {
	tint = COLOR;
	scene_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float t = animation_time * phase_rate;
	float horizontal = sin(t + phase + UV.y * 3.8) + 0.31 * sin(t * 1.47 + UV.y * 7.3);
	float vertical = sin(t * 0.81 + UV.x * 8.2 + phase);
	vec2 past = UV - vec2(horizontal, vertical) * drift * motion;
	float inside = step(0.0, past.x) * step(past.x, 1.0) * step(0.0, past.y) * step(past.y, 1.0);
	vec4 fog = texture(TEXTURE, clamp(past, vec2(0.0), vec2(1.0))) * tint;
	fog.a *= inside;
	if (behind_gate) {
		vec2 gate_uv = scene_point / vec2(2048.0, 1152.0);
		float opening = 1.0 - texture(gate_mask, gate_uv).r;
		fog.a *= opening;
		if (gate_probe) {
			fog = vec4(0.31, 0.76, 0.53, opening * inside * 0.66);
		}
	}
	COLOR = fog;
}
