shader_type canvas_item;
render_mode unshaded;

uniform sampler2D firelight_mask : filter_linear, repeat_disable;
uniform float fire_energy = 0.23;
uniform vec4 amber : source_color = vec4(1.0, 0.56, 0.24, 1.0);

void fragment() {
	float influence = texture(firelight_mask, UV).r;
	vec3 base = COLOR.rgb;
	// Дифузна складова зберігає фактуру навіть у найтемніших ділянках кладки.
	vec3 reflected = (0.55 + 1.48 * base) * amber.rgb;
	COLOR.rgb = base + reflected * influence * fire_energy * (1.0 - 0.46 * base);
}
