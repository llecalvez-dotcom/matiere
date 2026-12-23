shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Enveloppe rejetée par une étoile : 0 nébuleuse planétaire, 1 reste de supernova.
#include "res://celestial_common.gdshaderinc"
uniform int style = 0;
uniform float progress = 0.; // 0 : au contact de l'étoile, 1 : largement dispersée
uniform float opacity = 1.;
void vertex(){
	// Toujours face au regard, à la taille du nœud.
	vec4 center=MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);
	POSITION=PROJECTION_MATRIX*(center+vec4(VERTEX.xy*length(MODEL_MATRIX[0].xyz),0.,0.));
}
float shell_side(vec3 p,float drift){
	float threads=pow(ridged(p*2.6+vec3(seed,drift,0.),4),3.2);
	float fine=pow(ridged(p*6.3+vec3(drift,seed,2.),3),4.);
	return threads*1.25+fine*.75;
}
void fragment(){
	vec2 q=UV*2.-1.;
	float r=length(q);
	if(r>1.) discard;
	float angle=atan(q.y,q.x);
	vec3 color;
	float strength;
	if(style==0){
		// Anneau légèrement ovale, comme la Lyre ou l'Hélice.
		float lobes=.56+.055*cos(2.*(angle-seed));
		float veil=fbm(vec3(q*4.2,seed+progress*1.3),4);
		float wisps=ridged(vec3(q*7.,seed+progress*.6),4);
		float edge=lobes+.07*(veil-.5);
		float rim=exp(-pow((r-edge)/(.085+.03*veil),2.));
		float inner=exp(-pow((r-edge*.80)/.13,2.));
		float inside=smoothstep(edge+.04,edge*.10,r)*(.22+.40*veil)+inner*(.35+.45*wisps);
		float halo=(exp(-pow((r-edge*1.42)/.15,2.))*.75+exp(-pow((r-edge*1.18)/.10,2.))*.5)*pow(wisps,1.7);
		// Rayons sombres : des poches de gaz plus dense font de l'ombre.
		float spokes=.72+.28*vnoise(vec3(cos(angle)*9.,sin(angle)*9.,seed));
		color=mix(vec3(.16,.42,.95),vec3(.18,.86,.70),smoothstep(.08,edge*.85,r))*inside*spokes;
		color+=mix(vec3(1.,.66,.26),vec3(.98,.26,.22),smoothstep(-.06,.07,r-edge))*rim*(.35+.75*wisps)*spokes;
		color+=vec3(.86,.22,.34)*halo*.75;
		color*=smoothstep(1.,.86,r);
		strength=1.;
	}else{
		// Deux faces d'une bulle : les filaments se superposent, le bord s'épaissit.
		float z=sqrt(max(0.,1.-r*r*1.10));
		vec3 front=vec3(q,z),back=vec3(q,-z);
		float drift=progress*.7;
		float body=shell_side(front,drift)+shell_side(back,drift);
		float limb=smoothstep(.45,.93,r)*(1.-smoothstep(.93,.985,r));
		float hue=fbm(front*2.2+seed*1.7,3);
		vec3 warm=mix(vec3(1.,.36,.14),vec3(1.,.72,.34),hue);
		vec3 cold=mix(vec3(.20,.62,.92),vec3(.42,.95,.78),hue);
		color=mix(warm,cold,smoothstep(.42,.62,fbm(front*1.5-seed,3)))*body*(.55+1.5*limb);
		color+=vec3(.55,.75,1.)*exp(-pow((r-.945)/.022,2.))*(.55-.35*progress)*(.5+vnoise(front*7.));
		// Au début, tout est encore incandescent.
		color+=vec3(1.,.86,.66)*exp(-r*r*3.)*pow(1.-progress,6.)*1.6;
		strength=1.-smoothstep(.965,1.,r);
	}
	ALBEDO=color*strength*opacity*attention();
	// Même lumière ajoutée, mais une opacité égale à son éclat : dans la vue rapprochée,
	// un halo ne découpe pas de disque noir devant le ciel.
	float body=clamp(max(ALBEDO.r,max(ALBEDO.g,ALBEDO.b)),.0005,1.);
	ALBEDO/=body;
	ALPHA=body;
}
