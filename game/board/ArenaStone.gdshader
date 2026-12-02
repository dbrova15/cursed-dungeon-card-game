shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D masonry : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D footing : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float surface_value : hint_range(0.4, 1.8, 0.01) = 1.38;
uniform float rim_value : hint_range(0.15, 1.0, 0.01) = 0.54;

varying vec3 position_on_slab;
varying vec3 normal_on_slab;

void vertex() {
	position_on_slab = VERTEX;
	normal_on_slab = NORMAL;
}

void fragment() {
	vec2 slab_uv = position_on_slab.xz / 14.50 + vec2(0.5);
	vec2 edge = abs(slab_uv - vec2(0.5));
	float trim = smoothstep(0.452, 0.483, max(edge.x, edge.y));
	vec3 laid_stone = texture(masonry, slab_uv).rgb * surface_value * vec3(0.99, 1.0, 1.07);
	laid_stone *= mix(1.0, 0.78, trim);
	float side_axis = abs(normal_on_slab.x) > abs(normal_on_slab.z) ? position_on_slab.z : position_on_slab.x;
	vec2 side_uv = vec2(side_axis * 0.32, position_on_slab.y * 0.8);
	vec3 side_stone = texture(footing, side_uv).rgb * rim_value * vec3(0.87, 0.85, 0.78);
	float top = step(0.94, normal_on_slab.y);
	float edge_shade = mix(0.83, 1.0, smoothstep(0.015, 0.087, position_on_slab.y));
	ALBEDO = mix(side_stone * edge_shade, laid_stone, top);
	ROUGHNESS = 0.96;
	AO = mix(0.76, 1.0, top);
}
