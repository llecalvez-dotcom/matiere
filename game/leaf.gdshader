shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Feuillage des jardinières : chaque feuille ondule à peine sous la ventilation.
varying vec3 tint;
void vertex(){
	tint=COLOR.rgb;
	float sway=UV.y*UV.y;
	VERTEX.xz+=vec2(sin(TIME*.9+UV2.x*6.3),cos(TIME*.7+UV2.x*9.1))*.010*sway;
}
void fragment(){
	float vein=1.-smoothstep(.02,.10,abs(UV.x-.5));
	ALBEDO=tint*(.72+.42*UV.y)+vec3(.05,.07,.02)*vein;
	ROUGHNESS=.8;
	EMISSION=ALBEDO*.10;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
