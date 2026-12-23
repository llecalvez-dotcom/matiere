shader_type spatial;
render_mode unshaded, cull_back;
#include "res://celestial_common.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.,.8,.5);
uniform float phase = 0.;
uniform float activity = .5;
uniform bool compact = false; // naine blanche, étoile à neutrons
uniform float ignition = 1.; // 0 : gaz froid, 1 : fusion stable
varying vec3 local;
varying vec3 world;
void vertex(){
	local=normalize(VERTEX);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
vec3 stage_color(vec3 base){
	base=mix(base,vec3(1.,.13,.022),clamp(phase,0.,1.)*.78);
	base=mix(base,vec3(.90,.55,.20),smoothstep(1.,2.,phase));
	return mix(base,vec3(.40,.62,1.),smoothstep(2.,3.,phase));
}
void fragment(){
	float edge_glow;
	if(assembly_cut(world.y,edge_glow)) discard;
	vec3 p=normalize(local);
	vec3 wp=normalize((MODEL_MATRIX*vec4(p,0.)).xyz);
	float facing=clamp(dot(wp,normalize(CAMERA_POSITION_WORLD-world)),0.,1.);
	vec3 base=stage_color(tint);
	vec3 deep=base*base*vec3(.55,.42,.40);
	vec3 hot=mix(base,vec3(1.,.97,.90),.72);
	float t=TIME*.055;
	int extra=quality==2?2:quality==1?1:0;
	vec3 color;
	if(compact){
		float veil=fbm(p*3.4+vec3(t*.6,0.,seed),3+extra);
		color=mix(base*.92,vec3(1.),.35+.45*smoothstep(.30,.80,veil))*(.74+.26*pow(facing,.5));
	}else{
		vec3 warp=vec3(fbm(p*3.+vec3(t,0.,seed),3),fbm(p*3.+vec3(4.,t,seed),3),fbm(p*3.+vec3(seed,9.,t),3))-.5;
		float cells=vnoise(p*(quality==0?15.:31.)+warp*3.5+vec3(0.,t*3.,seed));
		float plasma=fbm(p*6.+warp*3.1+vec3(seed,t*1.4,0.),3+extra);
		float strands=ridged(p*4.2+warp*2.4+vec3(t*.7,seed,0.),3+extra);
		// Zones actives : arcs brillants autour des taches sombres.
		float region=fbm(p*vec3(1.7,2.5,1.7)+seed*1.7+vec3(t*.05),3);
		float active=smoothstep(.70-.17*activity,.86-.13*activity,region)*step(.01,activity);
		float spots=smoothstep(.80-.15*activity,.86-.13*activity,region)*smoothstep(.45,.60,vnoise(p*9.+seed));
		float energy=.30+.52*plasma+.20*cells*(quality==0?.5:1.)+.24*(strands-.4);
		if(quality==2){
			// Granulation : de petites cellules claires bordées de sombre.
			float grains=vnoise(p*88.+warp*9.+vec3(0.,t*7.,seed));
			float fine=vnoise(p*190.+warp*14.+vec3(t*9.,0.,seed));
			energy+=.17*(grains-.5)+.10*(fine-.5);
			energy+=.10*(ridged(p*17.+warp*5.+seed,3)-.45);
		}
		energy+=active*(.06+.62*pow(strands,2.2));
		energy*=1.-spots*.74*step(.01,activity);
		energy*=.62+.38*pow(facing,.45);
		color=mix(deep,base,smoothstep(.18,.54,energy));
		color=mix(color,hot,smoothstep(.60,.98,energy));
	}
	// Bord chromosphérique : il se fond dans la couronne voisine.
	color+=base*pow(1.-facing,2.6)*(compact?.35:.60);
	color*=1.+smoothstep(1.6,2.,phase)*(1.-smoothstep(2.,2.8,phase))*.6;
	if(ignition<.999){
		vec3 gas=mix(vec3(.10,.045,.035),vec3(.62,.16,.05),pow(ridged(p*2.6+vec3(0.,t*2.,seed),4),1.5));
		color=mix(gas*(.35+.65*facing),color,smoothstep(0.,1.,ignition));
	}
	ALBEDO=(color+vec3(.10,.34,.36)*edge_glow)*attention();
}
