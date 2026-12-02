shader_type canvas_item;

void fragment() {
	vec3 hall = texture(TEXTURE, UV).rgb;
	vec2 footprint = abs((UV - vec2(0.50, 0.456)) / vec2(0.238, 0.192));
	float distance = max(footprint.x, footprint.y);
	float contact = 1.0 - smoothstep(0.89, 1.13, distance);
	COLOR = vec4(hall * (1.0 - contact * 0.57), 1.0);
}
