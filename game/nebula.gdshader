shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix, shadows_disabled;
#include "res://celestial_common.gdshaderinc"
// Gaz éjecté par une étoile mourante, intégré le long du rayon dans une sphère unité.
uniform sampler3D volume : repeat_enable, filter_linear;
uniform vec3 core_color : source_color = vec3(.6,.9,1.);
uniform vec3 shell_color : source_color = vec3(.3,.55,.8);
uniform vec3 outer_color : source_color = vec3(.9,.45,.2);
uniform int form = 0; // 0 anneau, 1 sablier, 2 double coquille
uniform float stretch = 1.2;
uniform float expansion = 1.;
varying vec3 local;
varying vec3 eye;
varying float world_y;
void vertex(){
	local=VERTEX;
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	world_y=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
}
float cloud(vec3 p){ return texture(volume,p*.31+seed*.137).r; }
float cloud2(vec3 p){ return cloud(p)*.60+cloud(p.yzx*2.3+.37)*.27+cloud(p.zxy*5.1+.71)*.13; }
void fragment(){
	float edge_glow;
	if(assembly_cut(world_y,edge_glow)) discard;
	vec3 rd=normalize(local-eye);
	float b=dot(eye,rd);
	float disc=b*b-dot(eye,eye)+1.;
	if(disc<=0.) discard;
	float t0=max(0.,-b-sqrt(disc)),t1=-b+sqrt(disc);
	int steps=quality==2?46:quality==1?30:20;
	float dt=(t1-t0)/float(steps);
	float t=t0+dt*hash1(vec3(FRAGCOORD.xy,1.));
	vec3 light=vec3(0.);
	float clear=1.;
	for(int i=0;i<steps;i++){
		vec3 p=(eye+rd*t)/expansion;
		float r=length(p);
		vec3 dir=p/max(r,.001);
		float turbulence=cloud2(p*1.5);
		float filament=1.-abs(cloud2(p*2.4+3.1)*2.-1.);
		filament=pow(filament,5.);
		float target=.46;
		vec3 q=p;
		if(form==1){ target=mix(.17,.70,pow(abs(dir.y),1.15)); }
		else q.y/=stretch;
		float s=length(q)+(turbulence-.5)*.34;
		float bright=1.;
		if(form==0) bright=mix(1.35,.30,pow(abs(dir.y),1.6)); // Matière concentrée à l'équateur.
		float shell=exp(-pow((s-target)/.062,2.))*bright;
		float cavity=(1.-smoothstep(target*.35,target,s))*.20;
		float outside=smoothstep(target,target+.10,s)*exp(-max(0.,s-target-.06)*6.2);
		if(form==2) shell+=.7*exp(-pow((s-.72)/.045,2.));
		float limit=1.-smoothstep(.80,1.,r*expansion);
		float outer_gas=outside*(.10+1.55*filament);
		vec3 emitted=core_color*cavity+mix(shell_color,core_color,smoothstep(.10,-.10,s-target))*shell*(.45+.95*turbulence)+mix(shell_color,outer_color,smoothstep(.02,.12,s-target))*outer_gas;
		float opacity=(shell*.42+outer_gas*.42+cavity*.12)*limit;
		light+=emitted*emitted*limit*clear*dt*6.0;
		clear*=exp(-opacity*dt*3.4);
		t+=dt;
	}
	// Naine blanche centrale : elle ionise le gaz et l'éclaire.
	float miss=length(eye-rd*b);
	light+=vec3(.90,.96,1.)*(exp(-pow(miss/.016,2.))*2.2+exp(-miss*24.)*.45)*clear;
	light=vec3(1.)-exp(-light*1.15);
	float alpha=clamp(max(max(light.r,light.g),light.b)*1.35,0.,1.);
	if(alpha<.004) discard;
	ALBEDO=light/max(alpha,.02)+vec3(.10,.34,.36)*edge_glow;
	ALPHA=alpha*attention();
}
