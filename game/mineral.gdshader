shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool radiant = true;
void fragment() {
	vec3 n = normalize(NORMAL);
	float sun = clamp(dot(n,normalize(vec3(-0.5,0.65,0.5)))*0.5+0.5,0.0,1.0);
	float rim = pow(1.0-abs(n.z),2.0);
	vec3 dark = radiant ? vec3(0.015,0.27,0.28) : vec3(0.05,0.08,0.14);
	vec3 mid = radiant ? vec3(0.21,0.86,0.75) : vec3(0.31,0.45,0.52);
	vec3 bright = radiant ? vec3(1.0,1.0,0.97) : vec3(0.84,0.91,0.86);
	vec3 mineral = mix(dark,mid,smoothstep(0.13,0.66,sun));
	mineral = mix(mineral,bright,smoothstep(0.53,0.98,sun));
	ALBEDO = mineral+rim*vec3(0.12,0.32,0.31);
}
