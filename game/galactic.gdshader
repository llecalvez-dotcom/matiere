shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
#include "res://celestial_common.gdshaderinc"
// Disque galactique dans le plan XY : bras, bandes de poussière et régions HII.
uniform float arms = 2.;
uniform float pitch = .3;
uniform float bar = 0.;
uniform float bulge = .5;
uniform float elliptical = 0.;
uniform float warm = .3;
uniform float gain = 1.;
varying float world_y;
void vertex(){ world_y=(MODEL_MATRIX*vec4(VERTEX,1.)).y; }
void fragment(){
	float edge_glow;
	if(assembly_cut(world_y,edge_glow)) discard;
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	if(r>1.) discard;
	float edge=1.-smoothstep(.62,1.,r);
	int fine=quality==2?6:quality==1?5:3;
	vec3 light;
	if(elliptical>.5){
		vec2 e=p*vec2(1.,1.28);
		float d=length(e);
		float body=exp(-pow(d*9.,.62))*3.4+exp(-d*d*13.)*.12;
		light=mix(vec3(1.,.72,.42),vec3(1.,.90,.72),exp(-d*7.))*body;
	}else{
		float turn=TIME*.010;
		vec2 q=vec2(p.x*cos(turn)-p.y*sin(turn),p.x*sin(turn)+p.y*cos(turn));
		float wander=fbm(vec3(q*3.1,seed),4)-.5;
		float angle=atan(q.y,q.x);
		float phase=arms*(angle-log(max(r,.02)*4.)/pitch*.5)+wander*2.6;
		float arm=pow(.5+.5*cos(phase),1.7);
		float spur=pow(.5+.5*cos(phase*2.+2.1),3.)*.35;
		float gas=fbm(vec3(q*8.,seed+3.),fine);
		float web=ridged(vec3(q*6.4+wander*1.2,seed+9.),fine-1);
		float disk=exp(-r*3.3)*smoothstep(.02,.20,r);
		float lit=disk*(.16+1.25*arm+spur)*(.45+1.05*gas);
		// La poussière borde l'intérieur des bras et dessine des bulles sombres.
		float lane=pow(.5+.5*cos(phase+.95),3.2);
		float dust=clamp((lane*.85+.42)*smoothstep(.36,.80,web)*smoothstep(.05,.20,r)*(1.-smoothstep(.62,.95,r)),0.,1.);
		vec3 stars=mix(vec3(1.,.80,.56),vec3(.50,.66,1.),smoothstep(.06,.44,r+(arm-.5)*.16)*(1.-warm*.55));
		light=stars*lit*2.5;
		light=mix(light,light*vec3(.34,.17,.10)+vec3(.05,.018,.006)*disk,dust*.90);
		// Pouponnières d'étoiles le long des bras.
		float knot=fbm(vec3(q*34.,seed),2)*fbm(vec3(q*13.+4.,seed),2);
		float nursery=smoothstep(.33,.52,knot)*arm*exp(-r*2.)*smoothstep(.10,.24,r);
		light+=mix(vec3(1.,.24,.40),vec3(.45,.72,1.),smoothstep(.42,.62,vnoise(vec3(q*9.,seed+2.))))*nursery*1.35;
		float grain=hash1(vec3(floor(q*(quality==2?420.:190.)),seed));
		light+=stars*pow(grain,26.)*(.25+arm)*exp(-r*2.3)*1.1;
		vec2 along=vec2(q.x*cos(seed)-q.y*sin(seed),q.x*sin(seed)+q.y*cos(seed));
		light+=vec3(1.,.77,.48)*bar*exp(-pow(along.x/.21,4.)-pow(along.y/.052,2.))*.62;
		light+=vec3(1.,.82,.57)*(exp(-pow(r/(.055+.085*bulge),1.25))*1.25+exp(-r*r*26.)*.34*bulge);
	}
	light=vec3(1.)-exp(-light*edge*gain*1.25);
	float alpha=clamp(max(max(light.r,light.g),light.b)*1.5,0.,1.);
	ALBEDO=light/max(alpha,.02)+vec3(.10,.34,.36)*edge_glow;
	ALPHA=alpha*attention();
}
