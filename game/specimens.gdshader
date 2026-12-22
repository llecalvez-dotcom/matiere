shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Dix-huit vitrines : chaque famille en miniature, son rang et sa production.
// cells : x état (0 inconnu, 1 en attente, 2 présent), y rang, z progression, w actif.
uniform vec4 cells[18];
uniform int columns = 6;
uniform int rows = 3;
uniform bool ranks = true;
uniform float phase = 0.;
uniform float stretch = 1.; // largeur / hauteur d'une vitrine
float noise(vec2 p){ return .5+.25*sin(p.x*3.1+sin(p.y*2.3))+.25*sin(p.y*4.3+sin(p.x*3.7+1.)); }
// Sphère éclairée ; motif 0 uni, 1 roche, 2 bandes.
vec4 globe(vec2 p,float r,vec3 a,vec3 b,int pattern,float turn){
	float l=length(p)/r;
	float edge=smoothstep(1.+fwidth(l),1.-fwidth(l),l);
	vec3 n=vec3(p/r,sqrt(max(0.,1.-l*l)));
	float k=pattern==2?.5+.5*sin(n.y*13.+.5*sin(n.x*5.+turn)):pattern==1?noise(vec2(atan(n.x,n.z)*2.2+turn,n.y*4.)*1.6):.3;
	float light=.16+.95*max(0.,dot(n,normalize(vec3(-.55,.55,.62))));
	return vec4(mix(a,b,k)*light,edge);
}
vec4 star(vec2 p,float r,vec3 c){
	float l=length(p)/r;
	float body=smoothstep(1.05,.92,l);
	vec3 disc=mix(c,vec3(1.),.75*(1.-l*l*.8));
	float halo=exp(-max(0.,l-1.)*2.4)*.75;
	return vec4(mix(c*1.05,disc,body),max(body,halo));
}
vec4 body(int k,vec2 p,float t){
	float l=length(p);
	float a=atan(p.y,p.x);
	if(k==0){ float r=.30*(1.+.22*sin(a*3.+1.)+.14*sin(a*7.)); return globe(p,r,vec3(.30,.27,.25),vec3(.62,.56,.50),1,t*.5); }
	if(k==1){ float r=.46*(1.+.09*sin(a*2.+.6)+.06*sin(a*5.)); return globe(p,r,vec3(.33,.32,.31),vec3(.66,.63,.58),1,t*.3); }
	if(k==2){
		vec2 q=p-vec2(-.26,-.22);
		float along=dot(q,normalize(vec2(1.,.86)));
		float side=abs(dot(q,normalize(vec2(-.86,1.))));
		float tail=smoothstep(0.,.1,along)*exp(-side/(.05+along*.20))*smoothstep(1.15,.1,along);
		vec4 g=globe(q,.16,vec3(.6,.7,.74),vec3(.95),1,0.);
		return vec4(mix(vec3(.45,.78,.88)*(.5+.6*tail),g.rgb,g.a),max(g.a,tail*.9));
	}
	if(k==3) return globe(p,.42,vec3(.36,.36,.37),vec3(.80,.78,.75),1,t*.3);
	if(k==4) return globe(p,.52,vec3(.43,.18,.09),vec3(.86,.53,.31),1,t*.4);
	if(k==5) return globe(p,.58,vec3(.22,.58,.66),vec3(.50,.84,.86),2,t*.3);
	if(k==6){
		vec4 g=globe(p,.52,vec3(.60,.38,.24),vec3(.93,.80,.62),2,t*.5);
		float e=length(vec2(p.x*.9+p.y*.22,(p.y-p.x*.22)*4.));
		float ring=smoothstep(.62,.66,e)*smoothstep(.90,.86,e)*(p.y-p.x*.22<0.?1.:1.-g.a);
		return vec4(mix(g.rgb,vec3(.80,.70,.55),ring),max(g.a,ring*.9));
	}
	if(k==7) return star(p,.28,vec3(1.,.30,.16));
	if(k==8) return star(p,.35,vec3(1.,.55,.20));
	if(k==9) return star(p,.40,vec3(1.,.80,.34));
	if(k==10) return star(p,.50,vec3(.42,.63,1.));
	if(k==11) return star(p,.17,vec3(.80,.90,1.));
	if(k==12){
		float turn=t*1.6;
		vec2 q=vec2(p.x*cos(turn)-p.y*sin(turn),p.x*sin(turn)+p.y*cos(turn));
		float beam=exp(-abs(q.y)/(.025+.07*abs(q.x)))*smoothstep(.95,.1,abs(q.x));
		vec4 s=star(p,.13,vec3(.55,.80,1.));
		return vec4(mix(vec3(.45,.75,1.),s.rgb,s.a),max(s.a,beam*.85));
	}
	if(k==13){
		float e=length(vec2(p.x,p.y*3.6));
		float disc=smoothstep(.42,.50,e)*smoothstep(.92,.55,e);
		float ring=exp(-pow((l-.36)/.045,2.));
		float hole=smoothstep(.33,.31,l);
		float glow=max(disc*(p.y<0.?1.:1.-hole),ring)*(.75+.35*sin(a+.4));
		return vec4(vec3(1.,.58,.24)*glow*1.2,max(max(glow,hole),0.));
	}
	if(k==14){
		float g=noise(p*2.1+t*.06)*noise(p*4.3-t*.05)*2.2*smoothstep(.95,.1,l);
		return vec4(mix(vec3(.80,.30,.45),vec3(.35,.70,.80),noise(p*1.7+3.)),clamp(g,0.,1.));
	}
	if(k==15){
		vec4 s=star(p,.17,vec3(1.,.80,.40));
		float line=0.;
		for(int i=0;i<3;i++){
			float r=.40+.22*float(i);
			vec2 e=vec2(p.x,p.y*2.2);
			line=max(line,.45*smoothstep(.03,.008,abs(length(e)-r)));
			float w=t*(1.1-.3*float(i))+float(i)*2.;
			line=max(line,smoothstep(.10,.06,length(p-vec2(cos(w)*r,sin(w)*r/2.2))));
		}
		return vec4(mix(vec3(.75,.92,.94),s.rgb,s.a),max(s.a,line));
	}
	vec4 result=vec4(0.);
	int total=k==16?1:5;
	for(int i=0;i<total;i++){
		float f=float(i);
		vec2 q=k==16?p:(p-vec2(cos(f*2.4+.5),sin(f*2.4+.5))*(.20+.11*f))/(.30+.06*mod(f*2.,3.));
		q=vec2(q.x*.9+q.y*.35,(q.y-q.x*.35)*(k==16?1.7:1.2+.4*f));
		float m=length(q);
		float arm=.5+.5*cos(2.*atan(q.y,q.x)-9.*m+t*.35);
		float v=exp(-m*3.1)*(.45+1.5*arm)*smoothstep(.98,.6,m)+exp(-m*m*50.)*1.2;
		result+=vec4(mix(vec3(.50,.66,1.),vec3(1.,.86,.64),exp(-m*4.))*v,v);
	}
	return vec4(result.rgb/max(result.a,.001),clamp(result.a*1.2,0.,1.));
}
void fragment(){
	vec2 grid=vec2(UV.x*float(columns),UV.y*float(rows));
	ivec2 at=ivec2(clamp(floor(grid),vec2(0.),vec2(float(columns-1),float(rows-1))));
	int k=at.y*columns+at.x;
	vec4 cell=cells[k];
	vec2 p=(fract(grid)*2.-1.)*vec2(stretch,-1.);
	float l=length(p*vec2(1./max(1.,stretch),1.));
	// Fond de la vitrine : bleu nuit, plus clair quand la production tourne.
	vec3 color=mix(vec3(.045,.070,.082),vec3(.015,.024,.030),smoothstep(.2,1.3,l));
	color+=vec3(.05,.16,.17)*cell.w*(.6+.4*sin(phase*2.2+float(k)))*smoothstep(1.3,.1,l);
	vec2 q=ranks?(p-vec2(0.,.17))*1.22:p*1.08;
	vec4 shape=body(k,q,phase*(cell.w>.5?1.:.25)+float(k)*1.7);
	if(cell.x<.5) color=mix(color,vec3(.17,.24,.26),shape.a*.60);
	else if(cell.x<1.5) color=mix(color,mix(vec3(dot(shape.rgb,vec3(.33))),shape.rgb,.35)*.42,shape.a);
	else color=mix(color,shape.rgb,shape.a);
	if(ranks){
		for(int i=0;i<5;i++){
			float d=length((p-vec2((float(i)-2.)*.25,-.70))*vec2(1.,1.))-.075;
			vec3 tone=float(i)<cell.y?(cell.w>.5?vec3(.50,.90,.90):vec3(1.,.66,.32)):vec3(.13,.18,.20);
			color=mix(color,tone,smoothstep(.02,-.02,d));
		}
		if(cell.z>0.){
			float y=smoothstep(.035,.015,abs(p.y+.90));
			float x=(p.x/stretch+.80)/1.60;
			if(x>0.&&x<1.) color=mix(color,x<cell.z?vec3(1.,.66,.30):vec3(.13,.18,.20),y);
		}
	}
	color+=vec3(.10,.13,.13)*exp(-pow((p.x/stretch+p.y*.6-.95)/.10,2.));
	ALBEDO=color;
}
