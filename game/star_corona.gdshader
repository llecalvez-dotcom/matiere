shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
#include "res://celestial_common.gdshaderinc"
// Couronne face caméra. L'étoile est une sphère de rayon 1, le quad couvre SPAN rayons.
const float SPAN=2.4;
uniform vec3 tint : source_color = vec3(1.,.8,.5);
uniform float phase = 0.;
uniform float activity = .5;
uniform bool compact = false;
uniform float ignition = 1.;
void vertex(){
	vec4 center=MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);
	center.xy+=VERTEX.xy*SPAN*length(MODEL_MATRIX[0].xyz);
	POSITION=PROJECTION_MATRIX*center;
}
void fragment(){
	vec2 p=(UV-.5)*2.*SPAN;
	p.y=-p.y;
	float r=length(p);
	if(r>SPAN || r<.82) discard;
	vec3 base=mix(tint,vec3(1.,.13,.022),clamp(phase,0.,1.)*.78);
	base=mix(base,vec3(.90,.55,.20),smoothstep(1.,2.,phase));
	vec2 dir=p/r;
	float t=TIME*.05;
	float h=max(0.,r-1.);
	float edge=1.-smoothstep(SPAN*.62,SPAN,r);
	float light=exp(-h*8.5)*.62+exp(-h*2.7)*.17;
	float streamers=fbm(vec3(dir*2.6,h*.9-t*1.6+seed),4);
	light*=.45+1.15*smoothstep(.30,.72,streamers);
	vec3 color=mix(base,vec3(1.,.95,.86),exp(-h*17.)*.45)*light;
	if(!compact && activity>.01){
		// Protubérances : boucles de plasma ancrées sur le bord.
		for(int i=0;i<4;i++){
			float key=hash1(vec3(float(i)*3.7+1.,seed,floor(0.)));
			if(key>.12+activity*.62) continue;
			float bearing=TAU*hash1(vec3(float(i),seed*1.3,4.))+t*.12;
			vec2 foot=vec2(cos(bearing),sin(bearing));
			vec2 q=p-foot*1.01;
			float along=dot(q,vec2(-foot.y,foot.x)),up=dot(q,foot);
			float size=.13+.20*hash1(vec3(float(i),7.,seed))*activity;
			float wobble=(fbm(vec3(q*9.,t*2.+float(i)*5.),3)-.5)*.11;
			float arch=length(vec2(along*.80,max(up,0.)*1.45))-size+wobble;
			float strand=exp(-pow(arch/.026,2.))*.75+.42*exp(-pow((arch+.05)/.045,2.));
			color+=mix(base,vec3(1.,.72,.42),.35)*strand*smoothstep(-.05,.02,up)*smoothstep(.30,.72,fbm(vec3(q*11.,t*3.+float(i)),3));
		}
	}
	if(compact) color+=mix(base,vec3(.8,.92,1.),.6)*exp(-h*5.)*.34;
	color*=edge*smoothstep(.86,1.,assembly_reveal)*smoothstep(.45,1.,ignition);
	ALBEDO=color*attention();
	// Même lumière ajoutée, mais une opacité égale à son éclat : dans la vue rapprochée,
	// un halo ne découpe pas de disque noir devant le ciel.
	float body=clamp(max(ALBEDO.r,max(ALBEDO.g,ALBEDO.b)),.0005,1.);
	ALBEDO/=body;
	ALPHA=body;
}
