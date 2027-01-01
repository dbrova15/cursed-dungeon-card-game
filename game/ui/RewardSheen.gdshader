shader_type canvas_item;
render_mode unshaded;

uniform vec4 bronze : source_color = vec4(0.91, 0.72, 0.44, 1.0);
uniform vec4 highlight : source_color = vec4(0.99, 0.90, 0.72, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 0.77;

void fragment() {
	vec2 inset = min(UV, 1.0 - UV);
	float frame = min(inset.x, inset.y * 1.46);
	float narrow = smoothstep(0.013, 0.026, frame) * (1.0 - smoothstep(0.035, 0.052, frame));
	float soft = smoothstep(0.002, 0.019, frame) * (1.0 - smoothstep(0.028, 0.066, frame));
	float distance = abs(UV.y + 0.15 * (1.0 - UV.x) - mix(1.27, -0.14, progress));
	float beam = 1.0 - smoothstep(0.035, 0.18, distance);
	float shine = 1.0 - smoothstep(0.013, 0.075, distance);
	float fade = sin(clamp(progress, 0.0, 1.0) * 3.14159);
	vec3 color = mix(bronze.rgb, highlight.rgb, shine);
	COLOR = vec4(color, (narrow * 0.81 + soft * 0.28) * beam * fade * strength);
}
