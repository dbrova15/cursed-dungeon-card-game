shader_type canvas_item;
render_mode unshaded;

uniform vec4 dim_color : source_color = vec4(0.008, 0.007, 0.006, 0.66);
uniform float feather : hint_range(0.5, 12.0) = 3.0;
uniform vec2 canvas_size;
uniform int window_count;
uniform vec4 windows[12];

void fragment() {
	float dimming = 1.0;
	for (int i = 0; i < window_count; i++) {
		vec4 bounds = windows[i];
		vec2 edge_distance = max(bounds.xy - UV, UV - bounds.zw) * canvas_size;
		dimming = min(dimming, smoothstep(0.0, feather, max(edge_distance.x, edge_distance.y)));
	}
	COLOR = vec4(dim_color.rgb, dim_color.a * dimming);
}
