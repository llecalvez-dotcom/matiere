shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Éclair d'une supernova vu à travers l'optique de l'Arche.
uniform float strength = 0.;
uniform float turn = .3;
void vertex(){
	vec4 center=MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);
	POSITION=PROJECTION_MATRIX*(center+vec4(VERTEX.xy*length(MODEL_MATRIX[0].xyz),0.,0.));
}
void fragment(){
	vec2 q=UV*2.-1.;
	float r=length(q);
	float angle=atan(q.y,q.x)+turn;
	float fall=max(0.,1.-r);
	float core=exp(-r*r*(120.-90.*min(strength,1.)));
	float glow=.020/(r*r+.018)*fall*fall;
	float spikes=pow(abs(cos(angle*3.)),90.)*exp(-r*4.2)+.45*pow(abs(cos(angle*3.+.52)),160.)*exp(-r*6.5);
	ALBEDO=(vec3(1.,.98,.94)*core*2.2+vec3(.62,.80,1.)*glow+vec3(.80,.90,1.)*spikes*fall)*strength;
	ALPHA=1.;
}
