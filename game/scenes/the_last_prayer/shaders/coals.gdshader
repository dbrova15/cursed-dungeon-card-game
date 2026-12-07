shader_type canvas_item;
render_mode unshaded;

uniform float heat_gain = 1.0;

void fragment() {
	float hot = smoothstep(0.09, 0.38, COLOR.r - COLOR.b) * smoothstep(0.29, 0.63, COLOR.r);
	COLOR.rgb *= mix(1.0, heat_gain, hot);
}
