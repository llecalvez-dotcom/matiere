shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
// Brume de la carte : la lumière cumulée des astres trop nombreux pour être montrés un à un.
uniform float focus = -1.;
uniform float opening = 1.;
varying vec3 tone;
void vertex(){
	// Un carré par nappe, toujours face à la caméra. INSTANCE_CUSTOM.x : famille.
	vec4 eye=MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);
	float size=length(MODEL_MATRIX[0].xyz);
	eye.xy+=VERTEX.xy*size;
	POSITION=PROJECTION_MATRIX*eye;
	bool found=focus>-.5&&abs(INSTANCE_CUSTOM.x-focus)<.5;
	// De très près, la brume se dissipe : elle ne voile jamais un astre.
	tone=COLOR.rgb*opening*smoothstep(12.,70.,-eye.z)*(focus<-.5?1.:found?.5:.05);
}
void fragment(){
	float r=length(UV*2.-1.);
	// Tramage : sans lui, une lumière plus faible qu'un niveau d'écran disparaîtrait.
	float noise=fract(52.9829189*fract(dot(FRAGCOORD.xy+tone.rg*911.,vec2(.06711056,.00583715))));
	ALBEDO=tone*pow(max(0.,1.-r),1.8)+(noise-.5)/255.*step(r,1.);
	ALPHA=1.;
}
