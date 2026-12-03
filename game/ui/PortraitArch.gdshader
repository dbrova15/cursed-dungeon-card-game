shader_type canvas_item;

// Архівольт між портретом і прямокутною кам’яною опорою.
uniform float arch_center : hint_range(0.36, 0.5, 0.01) = 0.48;

void fragment() {
	vec2 uv = UV;
	vec2 q = vec2((uv.x - 0.5) * 2.0, (uv.y - arch_center) * 2.15);
	float arch = uv.y < arch_center ? length(q) : abs(q.x);
	float seam = smoothstep(0.88,0.92,arch);
	float block = floor(atan(q.y,q.x)*6.0);
	float joint = 1.0 - smoothstep(0.02,0.08,abs(fract(atan(q.y,q.x)*6.0)-0.5));
	float ridge = smoothstep(0.91,0.94,arch)*(1.0-smoothstep(0.95,0.99,arch));
	vec3 stone = texture(TEXTURE,uv*1.6).rgb*0.62;
	stone += 0.12*ridge + 0.025*sin(block*9.0) - 0.09*joint;
	COLOR = vec4(stone,seam);
}
