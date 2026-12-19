shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform float time_ratio = 0.0;
uniform float power = 0.0;
uniform bool transfer = false;

void fragment() {
	vec2 p = (UV-.5)*2.;
	float radius = length(p);
	float angle = atan(p.y,p.x);
	float t = clamp(time_ratio,0.,1.);
	float rays = pow(max(0.,cos(angle*8.+.25*sin(angle*13.))),11.);
	float core = exp(-radius*radius*22.)*(1.-t);
	float ring_radius = mix(.10,.82,t);
	float ring = exp(-pow((radius-ring_radius)*34.,2.));
	float edge = 1.-smoothstep(.75,1.,radius);
	float soft = exp(-radius*radius*4.)*(1.-t)*.36;
	float streak = rays*exp(-radius*4.)*(1.-t);
	float intensity = (core*1.1+ring*.64+soft+streak*.56)*edge*power;
	if(transfer) {
		float rim=exp(-pow((radius-ring_radius)*60.,2.));
		intensity=(rim*1.4+ring*.35+core*.55+streak*.19)*edge*power;
	}
	ALBEDO=mix(vec3(.18,.67,.78),vec3(.93,1.,1.),clamp(core+ring*.5,0.,1.));
	ALPHA=clamp(intensity,0.,1.);
}
