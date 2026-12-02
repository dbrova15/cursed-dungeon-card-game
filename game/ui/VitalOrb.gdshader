shader_type canvas_item;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float relief = sqrt(max(0.0, 1.0 - r*r));
	float n = dot(normalize(vec3(p,relief)),normalize(vec3(-0.5,-0.7,0.9)));
	float grain = sin(71.0*p.y + 15.0*sin(12.0*p.x))*0.011;
	vec3 glass = mix(vec3(0.16,0.023,0.035),vec3(0.50,0.13,0.15),clamp(n,0.0,1.0)) + grain;
	float ring = 0.18 + 0.32*pow(abs(sin(71.0*r)),2.0) + n*0.19;
	vec3 iron = vec3(0.83,0.81,0.66)*ring;
	COLOR = vec4(mix(glass,iron,smoothstep(0.79,0.83,r)),1.0-smoothstep(0.96,0.99,r));
}
