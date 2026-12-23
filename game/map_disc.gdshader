shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Plan de la carte : des nappes de lumière très douces séparent les échelles. Aucun trait.
uniform vec4 zones = vec4(.25,.5,.75,1.);
uniform float opening = 1.;
void fragment(){
	float r=length(UV*2.-1.);
	float light=0.;
	for(int i=0;i<4;i++){
		float edge=zones[i];
		light+=smoothstep(edge-.24,edge,r)*(1.-smoothstep(edge,edge+.006,r))*(.55+.12*float(i));
	}
	ALBEDO=(vec3(.95,.92,.84)*light*.036+vec3(1.,.84,.60)*exp(-r*9.)*.10)*opening;
	ALPHA=1.;
}
