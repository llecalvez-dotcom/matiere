shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Matériaux des machines. Les motifs sont calculés dans le repère de la pièce ;
// les reflets montrent la vraie pièce : plafond lumineux, baie noire, sol clair.
// 0 uni, 1 brossé, 2 grenaillé, 4 chêne, 5 fonte, 7 pierre blanche à éclats, 8 sol à anneau de chêne
uniform int pattern = 0;
uniform vec3 base : source_color = vec3(.93);
uniform vec3 base2 : source_color = vec3(.80);
uniform float gloss = .5;   // netteté des reflets
uniform float mirror = .04; // réflexion de face
uniform float tinted = 0.;  // 1 : reflets colorés du métal, 0 : vernis incolore
uniform int grain = 0;      // chêne : 0 planche, 1 douves, 2 lisse courbe, 3 pièce tournée
uniform float assembly_reveal = 1.;
uniform float assembly_center = 0.;
uniform vec4 feet[9];             // Sol : pied de chaque meuble (position, rayon, présence), pour l'ombre de contact.
global uniform vec3 arche_ciel;   // Lueur que le ciel jette dans l'Arche (space.gd).
varying vec3 local;
varying vec3 facing_local;
varying vec3 world;
void vertex(){
	local=VERTEX;
	facing_local=NORMAL;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float hash(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float line(float d,float w){ float e=fwidth(d)+.0004; return 1.-smoothstep(w-e*.5,w+e,abs(d)); }
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
vec3 room(vec3 p,vec3 r,float blur){
	vec3 low_light=vec3(.62,.62,.58);
	if(abs(p.x)<1.35){
		// Corridor : tube blanc et rampes au plafond.
		float up=smoothstep(-.5-blur,.9+blur,r.y);
		float strip=smoothstep(.10+blur*.6,.0,abs(abs(r.z)-.42))*smoothstep(.55,.85,r.y);
		return mix(low_light*.70,vec3(.86,.90,.89),up)+vec3(1.,.98,.93)*strip*(1.-blur*.6);
	}
	vec2 o=p.xz-vec2(p.x>0.?4.35:-4.35,0.);
	float a=max(dot(r.xz,r.xz),.0004);
	float b=dot(o,r.xz);
	float t=(-b+sqrt(max(0.,b*b-a*(dot(o,o)-10.4))))/a;
	float y=p.y+r.y*t;
	float s=.03+blur*.95;
	// La baie est noire, mais un métal satiné y renvoie toujours un peu de la cabine.
	vec3 color=vec3(.016,.018,.018)+vec3(.31,.32,.30)*blur*1.6+arche_ciel*1.5;
	color=mix(color,vec3(.42,.46,.41),smoothstep(-1.10+s,-1.10-s,y)); // Bas des murs vert-gris.
	color=mix(color,vec3(.72,.76,.75),smoothstep(1.17-s,1.17+s,y));
	if(r.y>.05){
		float h=length(o+r.xz*(1.69-p.y)/r.y);
		float w=.07+blur*.55;
		float on=smoothstep(1.17-s,1.5+s,y);
		color+=vec3(1.,.98,.92)*on*(exp(-pow((h-2.75)/w,2.))+.75*exp(-pow((h-.96)/w,2.)))*(1.05-blur*.75);
	}
	return color;
}
void fragment(){
	float d=0.;
	if(assembly_reveal<.999){
		d=world.y-assembly_center-mix(-.44,.44,assembly_reveal);
		if(d>0.) discard;
	}
	vec3 side=abs(facing_local);
	vec2 flat_uv=side.y>side.x&&side.y>side.z?local.xz:side.x>side.z?local.zy:local.xy;
	float turn=atan(local.z,local.x);
	vec3 color=base;
	float shine=gloss;
	float metal=mirror;
	vec3 n=NORMAL;
	float footprint=length(fwidth(local))*.6;
	if(pattern==1){
		// Brossage circulaire sur les pièces tournées, fines stries dans l'axe.
		float fine=1.-smoothstep(.0012,.0060,footprint);
		vec2 q=side.y>.8?vec2(length(local.xz)*520.,turn*5.):vec2(local.y*520.,(turn+local.x)*5.);
		float g=noise(q)*.6+noise(q*vec2(2.3,1.7))*.4;
		color*=1.+(g-.5)*.26*fine;
		shine+=(g-.5)*.22*fine;
		n=normalize(n+(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz*(g-.5)*.07*fine);
	}else if(pattern==2){
		float fine=1.-smoothstep(.001,.006,footprint);
		float g=hash(floor(flat_uv*900.)+floor(turn*200.));
		color*=1.+(g-.5)*.22*fine;
	}else if(pattern==4){
		// Chêne : cernes étirés, fines pores et léger vernis.
		vec2 q=side.y>side.x&&side.y>side.z?vec2(local.x*1.5,local.z*8.):side.x>side.z?vec2(local.z*1.5,local.y*8.):vec2(local.x*1.5,local.y*8.);
		float joint=0.;
		if(grain==3){
			// Taillée dans la masse : les cernes entourent un cœur couché sous la pièce.
			q=vec2(local.x*1.5,length(vec2(local.z*1.0+.15,local.y+1.9))*9.);
		}else if(grain>0){
			// Pièces courbes : planches découpées le long du pourtour.
			float boards=grain==1?16.:24.;
			float at_board=(turn/6.2831853+.5)*boards;
			float plank=floor(at_board);
			q=grain==1?vec2(local.y*1.5+plank*3.7,fract(at_board)*1.1+plank*2.3):vec2(turn*4.+plank*1.9,local.y*8.+plank*2.7);
			joint=line(min(fract(at_board),1.-fract(at_board)),.012);
		}
		q.y+=.45*noise(vec2(q.x*1.75,q.y*.4+4.));
		float ring=.5+.5*sin(q.y*7.+noise(q*vec2(2.,1.))*5.);
		float pore=noise(vec2(q.x*15.,q.y*52.));
		float fine=1.-smoothstep(.0015,.007,footprint);
		color=mix(base,base2,ring*.55+.25*noise(q*vec2(3.,2.4)));
		color*=1.-.20*smoothstep(.58,.9,pore)*fine;
		color*=1.-.42*joint;
	}else if(pattern==5){
		// Fonte brute : grain de moulage et piqûres.
		vec2 q=vec2(turn*3.,local.y*6.);
		float g=noise(q*16.)*.5+noise(q*37.)*.3+noise(q*5.)*.4;
		float fine=1.-smoothstep(.004,.016,footprint);
		color=mix(base,base2,g*.7);
		shine+=(g-.6)*.30;
		n=normalize(n+vec3(dFdx(g),dFdy(g),0.)*-.55*fine);
	}else if(pattern==7){
		// Pierre blanche : éclats minéraux gris et bruns sous un émail brillant.
		vec2 q=flat_uv*88.;
		float fleck=noise(q)*.62+noise(q*2.7+4.)*.38;
		float fine=1.-smoothstep(.004,.018,footprint);
		color=mix(color,base2,smoothstep(.68,.80,fleck)*.42*fine);
		color*=1.+(noise(q*.14)-.5)*.05;
	}else if(pattern==8){
		// Pierre plus soutenue que les machines, traversée par un seul anneau de chêne.
		float fleck=noise(local.xz*104.)*.58+noise(local.xz*250.+4.)*.42;
		color=mix(base,base2,smoothstep(.68,.80,fleck)*.30*(1.-smoothstep(.003,.014,footprint)));
		float r=length(local.xz);
		float at_board=(turn/6.2831853+.5)*48.;
		float plank=floor(at_board);
		vec2 q=vec2(r*1.5+hash(vec2(plank,2.))*9.,fract(at_board)*1.3+plank*2.3);
		q.y+=.45*noise(vec2(q.x*1.75,q.y*.4+4.));
		float ring=.5+.5*sin(q.y*7.+noise(q*vec2(2.,1.))*5.);
		vec3 oak=mix(vec3(.72,.55,.37),vec3(.60,.43,.27),ring*.35+.2*noise(q*vec2(3.,2.4)))*(.94+.12*hash(vec2(plank,5.)));
		oak*=1.-.30*line(min(fract(at_board),1.-fract(at_board))*r*.1309,.0014);
		float wood=smoothstep(1.985,1.990,r)*(1.-smoothstep(2.295,2.300,r));
		color=mix(color,oak,wood);
		shine=mix(shine,.62,wood);
		// Ombres de contact : machines, bancs et pied des murs reposent sur le sol.
		float shade=1.;
		for(int i=0;i<9;i++) if(feet[i].w>0.) shade*=mix(1.-.58*feet[i].w,1.,smoothstep(.70,1.85,length(world.xz-feet[i].xy)/feet[i].z));
		vec2 q2=world.xz-vec2(world.x>0.?4.35:-4.35,0.);
		float reach=length(q2);
		float outward=abs(atan(q2.x,-q2.y));
		shade*=mix(.55,1.,max(smoothstep(.16,.50,abs(reach-2.20)),smoothstep(.36,.50,outward)));
		shade*=mix(1.,.72,smoothstep(2.35,2.98,reach));
		color*=shade;
	}
	vec3 view_world=normalize(world-CAMERA_POSITION_WORLD);
	vec3 n_world=normalize((INV_VIEW_MATRIX*vec4(n,0.)).xyz);
	if(dot(n_world,view_world)>0.) n_world=-n_world;
	float blur=clamp(1.-shine,0.,1.);
	float fresnel=pow(1.-clamp(-dot(n_world,view_world),0.,1.),5.);
	vec3 seen=room(world,reflect(view_world,n_world),blur*blur);
	vec3 strength=mix(vec3(metal),color*metal*1.25,tinted)+(1.-metal)*fresnel*shine*.55;
	ALBEDO=color*(1.-metal*mix(.35,.42,tinted));
	METALLIC=0.;
	SPECULAR=.35+.4*shine;
	ROUGHNESS=clamp(1.-shine*.85,.12,1.);
	NORMAL=n;
	EMISSION=seen*strength;
	if(abs(world.x)>1.35){
		// Le ciel entre par les vitres : plus fort près d'elles, et sur ce qui leur fait face.
		vec2 o=world.xz-vec2(world.x>0.?4.35:-4.35,0.);
		float open=smoothstep(.4,3.,length(o));
		float face=.35+.65*smoothstep(-.4,.9,dot(n_world.xz,normalize(o+.0001)));
		EMISSION+=color*arche_ciel*(.25+.75*open)*face;
	}
	if(assembly_reveal<.999) EMISSION+=vec3(.46,.50,.42)*exp(-abs(d)*95.);
}
