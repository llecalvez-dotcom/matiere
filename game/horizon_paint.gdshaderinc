// Peinture du fond du ciel. Partagée par tools/horizon.gd, qui en tire les deux
// images, et par le jeu, qui repeint au télescope la région regardée.
// sharp : 0 donne exactement les images ; 1 ajoute le détail d'une vue agrandie.
#include "res://celestial_common.gdshaderinc"
// Azimut (0 : baie du pôle de recherche, positif à droite) et hauteur, en degrés.
vec3 toward_sky(float yaw,float height){
	yaw=radians(yaw); height=radians(height);
	return vec3(sin(yaw)*cos(height),sin(height),-cos(yaw)*cos(height));
}
float bump(float x,float w){ return exp(-x*x/(w*w)); }
// Repère local autour d'une nébuleuse : position en rayons.
vec3 local(vec3 d,vec3 c,float radius){
	vec3 u=normalize(cross(vec3(0.,1.,0.),c)),v=cross(c,u);
	return vec3(dot(d,u),dot(d,v),dot(d,c))/radius;
}
// Nuage ionisé : dense et irrégulier, bleuté près de ses étoiles, rouge au bord.
vec3 cloud(vec3 d,vec3 c,float radius,vec3 inner,vec3 outer,float id){
	if(dot(d,c)<cos(min(1.4,radius*3.))) return vec3(0.);
	vec3 p=local(d,c,radius);
	float a=id*1.7;
	p.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p.xy;
	float reach=length(p.xy);
	p.x*=.52+.34*fract(id*.37);
	vec2 warp=vec2(fbm(vec3(p.xy*1.1,id),5),fbm(vec3(p.yx*1.1,id+9.),5))-.5;
	vec2 q=p.xy+warp*1.35;
	float r=length(q);
	float gas=fbm(vec3(q*2.0,id+3.),7);
	float veins=fbm(vec3(q*5.5+warp*3.,id+5.),6);
	float mass=smoothstep(1.55,.15,r)*smoothstep(2.6,.9,reach);
	float light=mass*pow(gas*1.62,3.4)*(.45+1.1*veins);
	float dust=smoothstep(.50,.68,fbm(vec3(q*2.7+7.,id+7.),7))*mass;
	float ionized=exp(-r*r*3.2);
	vec3 glow_color=mix(outer,inner,smoothstep(.05,.75,ionized));
	vec3 result=glow_color*light*.40+inner*exp(-r*r*7.)*.16*gas;
	return result*exp(-dust*vec3(.9,1.2,1.5));
}
// Reste d'une explosion : des voiles étirés le long d'une coquille incomplète.
vec3 veil(vec3 d,vec3 c,float radius,vec3 cool,vec3 hot,float id){
	if(dot(d,c)<cos(min(1.4,radius*2.))) return vec3(0.);
	vec3 p=local(d,c,radius);
	float warp=fbm(vec3(p.xy*1.5,id),5)-.5;
	float r=length(p.xy)+warp*.55;
	vec2 around=p.xy/max(length(p.xy),.001);
	float a=pow(ridged(vec3(r*3.4+warp*2.,around*1.15+id),6),6.);
	float b=pow(ridged(vec3(r*4.6-warp*2.4,around.yx*1.35+id+4.),6),7.);
	float shell=bump(r-.82,.20)+.16*smoothstep(1.,.3,r);
	float part=smoothstep(.40,.66,fbm(vec3(around*1.2,id+2.),3));
	float mist=bump(r-.82,.22)*fbm(vec3(p.xy*4.,id),5);
	return ((cool*a*1.5+hot*b*1.5)*shell+mix(hot,cool,.6)*mist*.07)*part;
}
vec3 paint_sky(vec3 d,float sharp){
	// Mêmes valeurs dans game/horizon.gd, pour serrer les étoiles sur la bande.
	vec3 heart=toward_sky(7.,3.);
	vec3 side=normalize(cross(heart,vec3(0.,1.,0.)));
	vec3 pole=normalize(cross(heart,side*cos(.56)+cross(side,heart)*sin(.56)));
	float bend=(fbm(d*2.1+4.,4)-.5)*.13;
	float height=asin(clamp(dot(d,pole),-1.,1.))+bend*.6;
	float toward=dot(d,heart);
	float bulge=exp(-pow(acos(clamp(toward,-1.,1.))/.42,2.));
	float width=mix(.105,.155,smoothstep(-1.,1.,toward))+bulge*.13;
	float band=exp(-pow(abs(height)/width,1.55));
	float halo=exp(-abs(height)/(width*2.7));
	float clouds=fbm(d*5.2+bend*3.,7);
	float fine=fbm(d*17.+2.,7);
	float strength=mix(.42,1.,smoothstep(-.9,.9,toward))+bulge*.95;
	vec3 stars=mix(vec3(.60,.70,1.),vec3(1.,.82,.60),clamp(bulge*1.1+smoothstep(-.3,1.,toward)*.35,0.,1.));
	vec3 light=stars*band*strength*pow(clouds*1.5,2.2)*(.42+.95*fine)*.60;
	light+=stars*halo*.016*strength*(.3+clouds);
	light+=vec3(1.,.80,.55)*bulge*exp(-pow(height/.12,2.))*.34;
	// Poussière : filaments sombres près du plan, qui rougissent la lumière.
	float weave=fbm(d*3.4+8.,5);
	float lanes=ridged(d*4.6+weave*1.9,7);
	float shreds=fbm(d*11.+weave*3.,6);
	float dust=smoothstep(.40,.78,lanes*.62+shreds*.55)*exp(-pow((height-.012)/(width*.62),2.));
	dust+=.9*smoothstep(.50,.66,shreds)*exp(-pow(height/(width*.95),2.));
	light*=exp(-dust*vec3(1.9,2.4,2.9));
	light+=vec3(.020,.011,.007)*dust*band*strength;
	// Pouponnières et amas bleus le long du plan.
	float knots=pow(fbm(d*9.5+31.,5),3.)*fbm(d*26.,4);
	light+=vec3(1.,.17,.26)*pow(smoothstep(.045,.26,knots),1.6)*exp(-pow(height/.070,2.))*.55;
	light+=vec3(.36,.56,1.)*smoothstep(.27,.44,fbm(d*13.+77.,5)*fbm(d*5.+3.,4)*1.5)*exp(-pow((height-.05)/.12,2.))*.10;
	// Cirrus lointains et grandes structures, loin du plan.
	float cirrus=pow(fbm(d*2.6+51.,7),3.4);
	light+=mix(vec3(.12,.30,.44),vec3(.34,.17,.42),smoothstep(.35,.65,fbm(d*1.3+9.,3)))*cirrus*.085;
	float cosmic=pow(ridged(d*2.2+19.,6),5.);
	light+=vec3(.20,.17,.32)*cosmic*.012*(1.-band);
	// Grandes nébuleuses.
	light+=cloud(d,toward_sky(-46.,13.),.105,vec3(.26,.66,.80),vec3(1.,.20,.24),3.);
	light+=cloud(d,toward_sky(33.,-7.),.080,vec3(1.,.62,.36),vec3(.86,.14,.26),14.);
	light+=cloud(d,toward_sky(-104.,8.),.120,vec3(.36,.56,1.),vec3(.52,.18,.74),25.);
	light+=cloud(d,toward_sky(152.,14.),.105,vec3(.28,.78,.66),vec3(.92,.36,.16),36.);
	light+=cloud(d,toward_sky(-152.,4.),.115,vec3(1.,.50,.44),vec3(.60,.12,.40),47.);
	light+=cloud(d,toward_sky(104.,17.),.100,vec3(.44,.62,1.),vec3(.90,.22,.34),58.);
	light+=cloud(d,toward_sky(-12.,-24.),.085,vec3(.34,.60,.92),vec3(.80,.18,.40),69.);
	light+=veil(d,toward_sky(-72.,17.),.105,vec3(.18,.66,.86),vec3(1.,.24,.20),5.);
	light+=veil(d,toward_sky(128.,3.),.115,vec3(.26,.54,1.),vec3(1.,.36,.22),17.);
	light+=veil(d,toward_sky(-128.,21.),.095,vec3(.30,.78,.66),vec3(.96,.30,.44),29.);
	// Étoiles trop serrées pour être séparées.
	float speck=hash1(floor(d*900.)+3.);
	light+=stars*pow(speck,38.)*(band*strength*(1.-min(1.,dust))*1.05+.05)*(1.-sharp);
	// Vu au télescope : grain fin des nuages, au-delà de ce que contient l'image.
	if(sharp>0.){
		float grain=ridged(d*150.+weave*4.,5),smoke=fbm(d*70.+shreds*2.,5);
		light*=mix(1.,(.52+.62*grain)*(.55+.9*smoke),sharp*.75);
	}
	float grey=dot(light,vec3(.30,.55,.15));
	light=max(vec3(0.),mix(vec3(grey),light,1.34))*vec3(1.03,.99,1.);
	light=vec3(1.)-exp(-light*(.86+.62*smoothstep(.02,.42,grey)));
	return max(light,vec3(0.));
}
// Inclinaison, bras, pas de la spirale, bulbe.
vec4 recipe(int i){
	if(i==0) return vec4(.20,2.,.30,.55);
	if(i==1) return vec4(1.27,2.,.21,.80);
	if(i==2) return vec4(.55,2.,.36,.40);
	if(i==3) return vec4(1.02,3.,.30,.35);
	if(i==4) return vec4(1.47,2.,.22,1.15);
	if(i==5) return vec4(.80,2.,.26,.60);
	if(i==6) return vec4(1.18,4.,.34,.30);
	if(i==7) return vec4(.35,3.,.40,.30);
	if(i==8) return vec4(1.54,2.,.24,.35);
	if(i==9) return vec4(.95,2.,.42,.45);
	if(i==10) return vec4(.10,2.,.24,.50);
	return vec4(1.10,2.,.30,.50);
}
vec3 paint_galaxy(int id,vec2 p,float sharp){
	float s=float(id)*7.31+2.;
	vec3 light=vec3(0.);
	float r0=length(p);
	if(id>=12 && id<15){
		vec2 e=p*vec2(1.,id==13?1.65:id==14?1.2:1.05);
		float r=length(e);
		light=mix(vec3(1.,.70,.42),vec3(1.,.91,.76),exp(-r*6.))*(exp(-pow(r*15.,.68))*5.2+exp(-r*r*20.)*.012);
		if(sharp>0.){
			// De près : un halo qui s'éteint sans bord, piqué d'amas globulaires.
			light*=mix(1.,exp(-r*r*3.2),sharp);
			vec2 swarm=p*120.;
			light+=vec3(1.,.86,.66)*sharp*pow(hash1(vec3(floor(swarm),s)),40.)*exp(-pow(length(fract(swarm)-.5)*4.,2.))*exp(-r*3.4)*2.4;
		}
	}else if(id==15){
		float w=fbm(vec3(p*2.2,s),5)-.5;
		float r=length(p*vec2(1.,1.5))+w*.75;
		float gas=fbm(vec3(p*6.+w*2.,s),7);
		light=vec3(.55,.72,1.)*exp(-r*5.2)*pow(gas*1.6,2.4)*2.3+vec3(1.,.28,.42)*smoothstep(.30,.48,fbm(vec3(p*12.,s),4)*gas*1.5)*exp(-r*5.)*1.1;
	}else{
		vec4 k=recipe(id);
		float tilt=cos(k.x);
		vec2 q=vec2(p.x,p.y/max(tilt,.055));
		float r=length(q);
		float wander=fbm(vec3(q*2.9,s),5)-.5;
		float phase=k.y*(atan(q.y,q.x)-log(max(r,.02)*4.)/k.z*.5)+wander*2.9;
		float arm=pow(.5+.5*cos(phase),1.8);
		float spur=pow(.5+.5*cos(phase*2.+2.1),3.)*.34;
		float gas=fbm(vec3(q*7.5,s+3.),7);
		float web=ridged(vec3(q*6.+wander*1.4,s+9.),6);
		float disk=exp(-r*3.6)*smoothstep(1.,.62,r)*smoothstep(.01,.16,r);
		float lane=pow(.5+.5*cos(phase+.95),3.);
		float dust=clamp((lane*.9+.40)*smoothstep(.34,.78,web)*smoothstep(.04,.18,r),0.,1.);
		vec3 tone=mix(vec3(1.,.79,.55),vec3(.48,.64,1.),smoothstep(.05,.42,r+(arm-.5)*.18));
		vec3 plane=tone*disk*(.17+1.35*arm+spur)*(.35+1.2*gas)*2.6;
		plane=mix(plane,plane*vec3(.30,.15,.09)+vec3(.05,.018,.006)*disk,dust*.92);
		float knot=fbm(vec3(q*30.,s),3)*fbm(vec3(q*12.+4.,s),3);
		plane+=mix(vec3(1.,.22,.40),vec3(.45,.72,1.),smoothstep(.42,.62,vnoise(vec3(q*8.,s+2.))))*smoothstep(.32,.50,knot)*arm*exp(-r*2.2)*smoothstep(.10,.24,r)*smoothstep(.72,.45,r)*1.5;
		float grain=hash1(vec3(floor(p*250.),s));
		// De près, chaque point du grain devient une étoile ronde.
		float spot=sharp>0.?mix(1.,exp(-pow(length(fract(p*250.)-.5)*4.6,2.))*3.2,sharp):1.;
		plane+=tone*pow(grain,24.)*spot*(.2+arm)*exp(-r*2.6)*1.1;
		if(sharp>0.){
			vec2 tight=p*760.;
			plane+=tone*sharp*pow(hash1(vec3(floor(tight),s+4.)),30.)*exp(-pow(length(fract(tight)-.5)*4.2,2.))*(.15+arm)*exp(-r*2.4)*2.2;
		}
		plane*=mix(1.,1.7,1.-tilt); // Vue de côté, la lumière du disque s'additionne.
		light=plane;
		float ball=length(p*vec2(1.,mix(1.,1.35,1.-tilt)));
		vec3 core=vec3(1.,.83,.60)*(exp(-pow(ball/(.045+.075*k.w),1.15))*1.7+exp(-ball*ball*22.)*.30*k.w);
		if(k.x>1.4){
			// Par la tranche : épaisseur du disque et bande de poussière.
			float thick=exp(-abs(p.y)/.035)*exp(-abs(p.x)*3.1);
			light=vec3(1.,.84,.66)*thick*1.25*(.55+.9*fbm(vec3(p*vec2(6.,22.),s),5));
			float belt=exp(-pow((p.y+.010+(fbm(vec3(p.x*5.,s,1.),4)-.5)*.02)/.016,2.))*smoothstep(.95,.4,abs(p.x));
			light=(light+core)*(1.-belt*.86)+vec3(.10,.04,.02)*belt*thick;
		}else light+=core*(1.-dust*.45*step(p.y,0.));
		light+=tone*exp(-r*2.3)*.035;
	}
	light*=smoothstep(1.05,.70,r0);
	light=vec3(1.)-exp(-light*1.3);
	return max(light,vec3(0.));
}
// Matière froide, avant et pendant l'allumage des étoiles. r : voiles froids,
// g : voiles chauds, b : crêtes lumineuses, a : ordre d'apparition.
vec4 paint_matter(vec3 d,float sharp){
	float sway=fbm(d*1.25+61.,5);
	vec3 warp=vec3(fbm(d*2.2+11.,5),fbm(d*2.2+23.,5),fbm(d*2.2+37.,5))-.5;
	vec3 q=d+warp*.62;
	float body=fbm(q*1.9+5.,7);
	float mass=smoothstep(.40,.74,body*.72+sway*.36);
	float wisps=pow(ridged(q*3.1+sway*1.6,7),3.2);
	float fine=fbm(q*9.+71.,6);
	float holes=smoothstep(.46,.66,fbm(d*4.4+warp*2.6+83.,7));
	float cool=mass*(.22+1.05*wisps)*(.40+1.05*fine)*(1.-.72*holes);
	float other=smoothstep(.45,.76,fbm(q*2.3+97.,7)*.8+(1.-sway)*.30);
	float warm=other*(.18+1.1*pow(ridged(q*2.5+3.+sway,7),3.))*(.35+1.1*fbm(q*8.+15.,6))*(1.-.6*holes);
	float crest=pow(ridged(q*5.6+sway*2.,6),7.)*max(mass,other*.7)*(.4+fine);
	if(sharp>0.){
		float grain=ridged(q*120.,4);
		cool*=mix(1.,.6+.6*grain,sharp*.7);
		warm*=mix(1.,.6+.6*grain,sharp*.7);
	}
	// Quelques cœurs déjà denses, futurs berceaux d'étoiles.
	float knot=pow(fbm(d*7.+warp*1.5+41.,4),4.)*mass;
	crest+=smoothstep(.10,.30,knot)*.7;
	return vec4(clamp(cool*.95,0.,1.),clamp(warm*.95,0.,1.),clamp(crest,0.,1.),clamp(.5+(sway-.5)*2.4+(fine-.5)*.5,0.,1.));
}
