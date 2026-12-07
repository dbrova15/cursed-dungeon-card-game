shader_type canvas_item;
render_mode unshaded;

uniform vec2 crop_origin = vec2(1781.0, 471.0);
uniform vec2 crop_extent = vec2(169.0, 140.0);
uniform float base_y = 588.0;
uniform float tip_y = 505.0;
uniform vec2 amplitude = vec2(5.8, 7.2);
uniform float animation_time = 0.0;
uniform float motion = 0.0;
uniform float flicker = 1.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 point = crop_origin + UV * crop_extent;
	float weight = 1.0 - smoothstep(tip_y, base_y, point.y);
	float phase = point.x * 0.072 - point.y * 0.052;
	float drift = 0.62 * sin(animation_time * 3.9 + phase)
		+ 0.38 * sin(animation_time * 2.21 - point.y * 0.097);
	float rise = 0.66 * sin(animation_time * 4.6 + phase)
		+ 0.34 * sin(animation_time * 7.05 + point.x * 0.143);
	vec2 uv = UV - vec2(drift, rise) * amplitude * weight * motion / crop_extent;
	vec4 fire = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0)));
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	COLOR = vec4(fire.rgb * flicker, fire.a * inside) * tint;
}
