shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
// COLOR.rgb porte la teinte de l'objet lancé ; le cœur du sillage reste blanc.
void fragment() {
	float edge=1.-abs(UV.x*2.-1.);
	ALBEDO=mix(COLOR.rgb,vec3(1.),pow(edge,5.)*.85);
	ALPHA=COLOR.a*pow(edge,1.8);
}
