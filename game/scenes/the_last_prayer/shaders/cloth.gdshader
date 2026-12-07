shader_type canvas_item;
render_mode unshaded;

uniform vec2 crop_origin;
uniform vec2 crop_extent = vec2(2048.0, 1152.0);
uniform float fixed_until_y = 143.0;
uniform float loose_at_y = 485.0;
uniform vec2 amplitude = vec2(2.8, 0.65);
uniform vec2 free_edge_x = vec2(-2.0, -1.0);
uniform float phase = 0.0;
uniform float base_tone = 1.0;
uniform float warmth_response = 0.0;
uniform float animation_time = 0.0;
uniform float motion = 0.0;
uniform float fire_energy = 0.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 point = crop_origin + UV * crop_extent;
	float anchored = smoothstep(fixed_until_y, loose_at_y, point.y);
	float weight = anchored * smoothstep(free_edge_x.x, free_edge_x.y, point.x);
	float t = animation_time;
	float fold = 0.70 * sin(t * 0.94 - point.y * 0.014 + phase)
		+ 0.30 * sin(t * 0.57 + point.x * 0.021 + phase * 1.7);
	float rise = sin(t * 0.77 - point.x * 0.021 + phase);
	vec2 sample_uv = UV - vec2(fold, rise) * amplitude * weight * motion / crop_extent;
	vec4 texel = texture(TEXTURE, clamp(sample_uv, vec2(0.0), vec2(1.0)));
	float inside = step(0.0, sample_uv.x) * step(sample_uv.x, 1.0)
		* step(0.0, sample_uv.y) * step(sample_uv.y, 1.0);
	float near_flame = 1.0 - smoothstep(20.0, 475.0, distance(point, vec2(1865.0, 570.0)));
	texel.rgb *= base_tone + vec3(1.0, 0.52, 0.20) * fire_energy * near_flame * warmth_response;
	COLOR = vec4(texel.rgb, texel.a * inside) * tint;
}
