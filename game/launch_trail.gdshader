shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
void fragment() {
	float edge=1.-abs(UV.x*2.-1.);
	ALBEDO=mix(vec3(.16,.66,.78),vec3(.92,1.,1.),pow(edge,3.));
	ALPHA=COLOR.a*pow(edge,2.);
}
