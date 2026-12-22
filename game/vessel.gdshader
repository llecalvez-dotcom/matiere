shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_premul_alpha, shadows_disabled, fog_disabled;
// Récipient de verre et matière en suspension : le rayon traverse le volume réel.
uniform int shape = 0; // 0 cylindre vertical, 1 sphère
uniform float radius = .27;
uniform float low = -.5;
uniform float high = .5;
uniform float fill = 1.;
uniform float phase = 0.;
uniform float energy = 1.;
uniform float density = 1.;
uniform vec3 tint : source_color = vec3(.71,.81,.73);
uniform vec3 tint2 : source_color = vec3(.96,.98,.94);
varying vec3 local;
varying vec3 local_normal;
varying vec3 eye;
void vertex(){
	local=VERTEX;
	local_normal=NORMAL;
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}
float swirl(vec3 p){
	float a=phase*.55+p.y*(shape==0?5.5:3.)/max(radius*3.,.2)*.8;
	p.xz=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p.xz;
	p/=radius;
	p.y-=phase*.35;
	vec3 q=p+.45*sin(p.yzx*2.7+vec3(0.,1.7,3.1)+phase*.21);
	float n=sin(q.x*2.9)*sin(q.y*2.3+1.)*sin(q.z*3.1+2.);
	n+=.5*sin(q.x*6.1+3.)*sin(q.y*5.3)*sin(q.z*5.7+1.);
	return clamp(.5+n*.62,0.,1.);
}
void fragment(){
	vec3 d=normalize(local-eye);
	vec3 n=normalize(local_normal);
	float path;
	if(shape==0){
		float a=max(dot(d.xz,d.xz),.00001);
		path=max(0.,-2.*dot(local.xz,d.xz)/a);
		if(abs(d.y)>.0001) path=min(path,max(0.,((d.y>0.?high:low)-local.y)/d.y));
	}else path=max(0.,-2.*dot(local,d));
	vec3 light=vec3(0.);
	float clear=1.;
	float level=mix(low,high,fill);
	for(int i=0;i<7;i++){
		vec3 p=local+d*path*(float(i)+.5)/7.;
		float s=swirl(p);
		float inside;
		if(shape==0){
			float surface=level+.012*sin(p.x*21.+phase*2.1)*sin(p.z*19.-phase*1.7);
			inside=smoothstep(surface+.012,surface-.012,p.y)*(1.+1.6*exp(-pow((p.y-surface)/.022,2.)));
		}else inside=smoothstep(1.,.15,length(p)/radius)*1.5*fill;
		float amount=1.-exp(-inside*density*(.30+1.45*s*s)*path/7./radius*1.5);
		light+=clear*amount*mix(tint*.80,tint2*1.15,smoothstep(.40,1.,s))*(.85+.60*energy);
		clear*=1.-amount*.94;
	}
	// Verre : bord, reflet vertical des rampes lumineuses et tranche.
	float facing=clamp(-dot(n,d),0.,1.);
	float rim=pow(1.-facing,3.2);
	vec3 seen=normalize((VIEW_MATRIX*(MODEL_MATRIX*vec4(n,0.))).xyz);
	float streak=exp(-pow((seen.x+.62)/.045,2.))*.42+exp(-pow((seen.x-.74)/.03,2.))*.20;
	if(shape==1) streak=exp(-pow((length(seen.xy-vec2(-.42,.50))-.10)/.055,2.))*.36+exp(-pow((length(seen.xy)-.86)/.03,2.))*.16*smoothstep(-.2,.9,seen.y);
	light+=vec3(.74,.77,.72)*rim*.55+vec3(.95,.95,.90)*streak;
	ALBEDO=light;
	ALPHA=clamp(1.-clear+rim*.25,0.,1.);
}
