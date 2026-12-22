shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
// Impact dans la vitre : fissures rayonnantes, givre, puis résine qui les comble.
uniform float seed = 0.;
uniform float mend = 0.;     // 0 : fissuré, 1 : comblé
uniform float opacity = 1.;
uniform float growth = 1.;   // ouverture des fissures à l'impact
float h(float n){ return fract(sin(n*127.1+seed*31.7)*43758.5453); }
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	vec4 v=vec4(h(i.x+i.y*57.),h(i.x+1.+i.y*57.),h(i.x+(i.y+1.)*57.),h(i.x+1.+(i.y+1.)*57.));
	return mix(mix(v.x,v.y,f.x),mix(v.z,v.w,f.x),f.y);
}
void fragment(){
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	float a=atan(p.y,p.x);
	float wobble=(noise(p*7.)-.5)*.34*smoothstep(.05,.5,r);
	float lines=0.;
	for(int i=0;i<13;i++){
		float n=float(i);
		float axis=(n+h(n)*.8)/13.*TAU-PI;
		float d=abs(mod(a+wobble*(h(n+9.)>.5?1.:-1.)-axis+PI,TAU)-PI)*r;
		float reach=mix(.34,.98,h(n+20.))*growth;
		float width=mix(.017,.003,smoothstep(0.,reach,r));
		lines=max(lines,(1.-smoothstep(width*.4,width,d))*(1.-smoothstep(reach*.82,reach,r)));
	}
	for(int k=1;k<4;k++){
		float ring=float(k)*.17+(noise(p*4.+float(k)*7.)-.5)*.10;
		float broken=smoothstep(.42,.62,noise(vec2(a*2.2+float(k)*5.,float(k)*3.)));
		lines=max(lines,(1.-smoothstep(.003,.010,abs(r-ring)))*broken*step(ring,growth)*.85);
	}
	float frost=(1.-smoothstep(.02,.52*growth,r))*(.35+.65*noise(p*19.))*.42;
	float hole=1.-smoothstep(.035,.060,r+(noise(p*30.)-.5)*.03);
	vec3 ice=vec3(.90,.97,1.);
	vec3 resin=vec3(.80,.92,.83);
	float filled=smoothstep(r-.10,r+.02,mend*1.15);
	vec3 tone=mix(ice,resin*(1.05+.35*sin(TIME*5.)*(1.-mend)),filled);
	float cover=max(lines*.95,frost*(1.-filled*.7));
	tone=mix(tone,mix(vec3(.02,.03,.04),resin,filled),hole);
	cover=max(cover,hole*.95);
	ALBEDO=tone;
	ALPHA=cover*opacity*(1.-smoothstep(.93,1.,r));
}
