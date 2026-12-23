shader_type spatial;
render_mode unshaded, cull_back;
#include "res://celestial_common.gdshaderinc"
// Mondes : 0 désert, 1 océan, 2 lave, 3 cratères, 4 glace, 5 voile, 6 brume, 7 géante gazeuse
uniform int world_type = 0;
uniform vec3 color_a : source_color = vec3(.2);
uniform vec3 color_b : source_color = vec3(.5);
uniform vec3 color_c : source_color = vec3(.8);
uniform float cap = .92;
uniform float cloud = 0.;
uniform float heat = 0.;
uniform float spot = 0.;
uniform float tilt = 0.; // inclinaison de l'axe, sans changer les dimensions du modèle
varying vec3 local;
varying vec3 world;
vec3 lean(vec3 v,float a){ return vec3(v.x*cos(a)-v.y*sin(a),v.x*sin(a)+v.y*cos(a),v.z); }
void vertex(){
	local=lean(normalize(VERTEX),-tilt);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
int detail_octaves(int base){ return base+(quality==2?3:quality==1?1:0); }

float relief(vec3 p){
	if(world_type>=5) return 0.;
	float h=fbm(p*3.+seed,detail_octaves(3))*(world_type==4?.012:.045);
	if(world_type==3){
		h+=craters(p*2.6+seed,.62)*.075;
		if(quality>0) h+=craters(p*6.8+seed,.72)*.034;
		if(quality==2) h+=craters(p*17.+seed,.75)*.013+craters(p*41.+seed,.7)*.005;
	}else if(world_type==0){
		h+=craters(p*3.4+seed,.34)*.045+ridged(p*2.1+seed,3)*.016;
		if(quality==2) h+=craters(p*11.+seed,.4)*.010;
	}else if(world_type==2) h-=smoothstep(.70,.96,ridged(p*2.7+seed,3))*.02*heat;
	else if(world_type==4) h-=smoothstep(.78,.96,ridged(p*3.4+seed,2))*.0035;
	return h;
}
void fragment(){
	float edge_glow;
	if(assembly_cut(world.y,edge_glow)) discard;
	vec3 p=normalize(local);
	vec3 n=p;
	if(world_type<5){
		float eps=quality==2?.0024:.009;
		float h=relief(p);
		vec3 slope=(vec3(relief(p+vec3(eps,0,0)),relief(p+vec3(0,eps,0)),relief(p+vec3(0,0,eps)))-h)/eps;
		slope-=dot(slope,p)*p;
		n=normalize(p-slope*(world_type==1?.8:1.5));
	}
	vec3 wp=normalize((MODEL_MATRIX*vec4(lean(p,tilt),0.)).xyz);
	vec3 wn=normalize((MODEL_MATRIX*vec4(lean(n,tilt),0.)).xyz);
	vec3 l=key_light(INV_VIEW_MATRIX,normalize(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz));
	vec3 v=normalize(CAMERA_POSITION_WORLD-world);
	float facing=clamp(dot(wp,v),0.,1.);
	float sun=dot(wp,l);
	vec3 albedo;
	vec3 emission=vec3(0.);
	vec3 air=vec3(.3,.5,.75);
	float air_amount=.25;
	float gloss=0.;
	float latitude=abs(p.y);
	if(world_type==0){
		float regions=fbm(p*1.9+seed+.6*fbm(p*3.1+seed,3),detail_octaves(4));
		float grain=fbm(p*14.+seed,detail_octaves(2));
		albedo=mix(color_a,color_b,smoothstep(.36,.54,regions));
		albedo=mix(albedo,color_c,smoothstep(.55,.74,regions));
		albedo*=.80+.40*grain;
		albedo=mix(albedo,vec3(.90,.92,.93),smoothstep(cap-.012,cap+.02,latitude+.05*(regions-.5)));
		air=mix(color_c,vec3(.75,.80,.88),.45); air_amount=.30;
	}else if(world_type==1){
		vec3 warp=p+.32*(vec3(fbm(p*2.+seed,3),fbm(p*2.+seed+5.,3),fbm(p*2.+seed+11.,3))-.5);
		float height=fbm(warp*1.75+seed,detail_octaves(5));
		float land=smoothstep(.515,.535,height);
		float dry=smoothstep(.38,.64,fbm(p*3.6-seed,4)+.18*(1.-latitude*1.6));
		vec3 sea=mix(color_a*.62,color_a*2.1,smoothstep(.40,.52,height));
		vec3 ground=mix(color_b,color_c,dry)*(.68+.62*fbm(p*17.+seed,detail_octaves(2)));
		albedo=mix(sea,ground,land);
		albedo=mix(albedo,vec3(.88,.92,.95),smoothstep(cap-.05,cap+.03,latitude+.16*(height-.5)));
		gloss=(1.-land)*.75;
		vec3 q=p+vec3(TIME*.0016,0.,TIME*.0011);
		vec3 swirl=vec3(fbm(q*vec3(2.,3.6,2.)+seed,3),0.,fbm(q*vec3(2.2,3.2,2.2)-seed,3))-.5;
		float clouds=fbm(q*vec3(2.7,5.2,2.7)+swirl*2.6+seed,detail_octaves(4));
		clouds=smoothstep(.60-.20*cloud,.80-.12*cloud,clouds);
		albedo=mix(albedo,vec3(.93,.95,.97),clouds*.92);
		gloss*=1.-clouds;
		air=vec3(.24,.52,.98); air_amount=.85;
	}else if(world_type==2){
		float crust=fbm(p*5.+seed,detail_octaves(4));
		albedo=mix(color_a,color_b,smoothstep(.35,.62,crust));
		albedo=mix(albedo,color_c,smoothstep(.62,.80,crust)*.6);
		float vein=ridged(p*2.7+seed,3);
		float pool=smoothstep(mix(.74,.58,heat),mix(.80,.70,heat),fbm(p*mix(4.5,1.6,heat)+seed+3.,4));
		float molten=max(smoothstep(.70,.92,vein)*smoothstep(.5,.9,heat),pool)*heat;
		float pulse=.86+.14*sin(TIME*.7+crust*18.);
		emission=mix(vec3(.62,.055,.006),vec3(1.,.55,.13),smoothstep(.45,1.,molten*(.55+.75*crust)))*molten*pulse*1.25;
		albedo*=1.-molten*.8;
		air=vec3(1.,.36,.12); air_amount=.34*heat;
	}else if(world_type==3){
		float maria=smoothstep(.45,.57,fbm(p*1.45+seed,detail_octaves(4)))*cloud;
		float bright=fbm(p*7.+seed,detail_octaves(3));
		albedo=mix(mix(color_b,color_c,smoothstep(.45,.72,bright)),color_a,maria*.86);
		albedo*=.80+.38*fbm(p*21.+seed,detail_octaves(1));
		air_amount=0.;
	}else if(world_type==4){
		float shade=fbm(p*2.2+seed,detail_octaves(4));
		albedo=mix(color_b,color_c,smoothstep(.34,.62,shade));
		float lines=smoothstep(.76,.95,ridged(p*3.4+seed,2));
		lines=max(lines,smoothstep(.80,.95,ridged(p*vec3(7.2,5.1,8.3)-seed,2))*.6);
		albedo=mix(albedo,color_a,lines*.72);
		albedo=mix(albedo,color_a,smoothstep(.60,.78,fbm(p*3.4-seed,4))*.35);
		gloss=.22;
		air=vec3(.62,.80,.95); air_amount=.18;
	}else if(world_type==5){
		vec3 q=p+vec3(TIME*.0012,0.,0.);
		float flow=fbm(q*vec3(1.6,5.,1.6)+1.4*fbm(q*2.4+seed,3)+seed,detail_octaves(4));
		albedo=mix(color_a,color_b,smoothstep(.28,.52,flow));
		albedo=mix(albedo,color_c,smoothstep(.50,.74,flow)*.75);
		air=color_c; air_amount=.75;
	}else{
		// Bandes zonales : profil par latitude, bords cisaillés et tourbillons.
		bool giant=world_type==7;
		float turn=TIME*.006;
		vec3 q=vec3(p.x*cos(turn)-p.z*sin(turn),p.y,p.x*sin(turn)+p.z*cos(turn));
		float warp=fbm(q*vec3(3.2,8.,3.2)+seed,detail_octaves(3))-.5;
		float curls=fbm(q*vec3(7.,17.,7.)+warp*4.5+seed,detail_octaves(3))-.5;
		float lat=p.y+(giant?.095:.05)*warp+(giant?.034:.012)*curls;
		float band=vnoise(vec3(lat*(giant?8.5:3.6)+seed,seed*.7,.3))*.62+vnoise(vec3(lat*(giant?21.:9.)-seed,1.7,seed))*.38;
		float streak=fbm(vec3(q.x*2.6,lat*46.,q.z*2.6)+seed,detail_octaves(2));
		if(quality==2) streak=mix(streak,fbm(vec3(q.x*9.,lat*150.,q.z*9.)+seed+warp*3.,4),.42);
		band+=(giant?.26:.08)*(streak-.5)+(giant?.16:.05)*curls;
		albedo=mix(color_a,color_b,smoothstep(.24,.50,band));
		albedo=mix(albedo,color_c,smoothstep(.48,.72,band));
		albedo=mix(albedo,mix(color_a,color_b,.55)*.92,smoothstep(.70,.98,latitude)*.75);
		if(spot>0.){
			vec3 centre=normalize(vec3(-.18,-.36,.92));
			vec3 delta=q-centre;
			float across=dot(delta,normalize(cross(vec3(0.,1.,0.),centre)));
			vec2 e=vec2(across/.25,delta.y/.115)/max(.35,spot);
			float d=length(e);
			float swirl=.5+.5*sin(d*9.-atan(e.y,e.x)*2.+curls*7.-TIME*.10);
			float inside=(1.-smoothstep(.72,1.02,d))*step(0.,dot(q,centre));
			albedo=mix(albedo,color_c*1.06,exp(-pow((d-1.12)*5.,2.))*.65*step(0.,dot(q,centre)));
			albedo=mix(albedo,mix(color_a*vec3(1.15,.80,.66),color_b*vec3(1.02,.84,.72),swirl),inside*.85);
		}
		if(heat>0.) emission=vec3(1.,.24,.05)*heat*(1.-smoothstep(.22,.62,band))*(.22+.3*max(0.,sun));
		air=giant?mix(color_c,vec3(.7,.82,1.),.3):mix(color_c,vec3(.55,.80,1.),.45);
		air_amount=giant?.22:.95;
	}
	float softness=(world_type==1)?.10:world_type>=5?.20:.03;
	float day=smoothstep(-softness,softness+.02,sun);
	float diffuse=max(dot(wn,l),0.)*day;
	if(world_type==3) diffuse=mix(diffuse,pow(diffuse,.62),.6); // Surface poudreuse, peu assombrie au limbe.
	if(world_type>=5) diffuse=pow(max(0.,(sun+softness)/(1.+softness)),.9);
	vec3 color=albedo*(diffuse*key_color()*1.28+fill_light()*vec3(.70,.84,1.05));
	if(gloss>0.) color+=key_color()*gloss*(pow(max(dot(wp,normalize(l+v)),0.),90.)*.85+pow(max(dot(wp,normalize(l+v)),0.),14.)*.10)*day;
	// L'atmosphère s'épaissit au bord du disque et rougit à la limite jour-nuit.
	float limb=pow(1.-facing,world_type==6?2.1:3.2);
	vec3 sunset=mix(vec3(1.,.42,.16),air,smoothstep(-.04,.34,sun));
	color=mix(color,color*.55+air*.6*max(sun+.15,0.),limb*air_amount*.65);
	color+=sunset*limb*air_amount*smoothstep(-.28,.25,sun)*.72;
	color+=emission;
	if(quality==1) color+=limb*vec3(.05,.09,.10);
	if(glow>0.){
		float cracks=ridged(p*3.1+seed,3);
		color=mix(color,incandescence(glow*(.45+.95*cracks)),clamp(glow*(.45+cracks),0.,1.));
	}
	ALBEDO=(color+vec3(.10,.34,.36)*edge_glow)*attention();
}
