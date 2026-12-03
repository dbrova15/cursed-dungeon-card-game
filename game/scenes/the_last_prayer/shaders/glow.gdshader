shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec4 amber : source_color = vec4(1.0, 0.53, 0.20, 1.0);
uniform float strength = 0.0;

void fragment() {
	float falloff = 1.0 - smoothstep(0.0, 1.0, length(2.0 * UV - vec2(1.0)));
	COLOR = vec4(amber.rgb, falloff * falloff * strength);
}
