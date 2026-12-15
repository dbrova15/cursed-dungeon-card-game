shader_type canvas_item;

uniform float brightness : hint_range(0.0, 1.0) = 0.83;
uniform float edge_darkening : hint_range(0.0, 1.0) = 0.15;
uniform float desaturation : hint_range(0.0, 1.0) = 0.16;

void fragment() {
	vec2 edge = abs(UV - vec2(0.5)) * 2.0;
	float vignette = smoothstep(0.48, 1.32, length(edge * vec2(0.93, 0.83)));
	float luma = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
	COLOR.rgb = mix(COLOR.rgb, vec3(luma), desaturation) * max(0.0, brightness - edge_darkening * vignette);
}
