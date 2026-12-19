shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D galaxy : source_color, filter_linear_mipmap, repeat_disable;
uniform float seconds = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
float cloud(vec2 p) {
	float n=0., amp=.51;
	for(int i=0;i<6;i++) {
		n+=amp*noise2(p);
		p=mat2(vec2(1.63,1.27),vec2(-1.27,1.63))*p+17.51;
		amp*=.5;
	}
	return n;
}
vec3 stars(vec2 p,float density,float size) {
	vec2 id=floor(p*density);
	vec2 local=fract(p*density)-.12-.76*vec2(hash(id),hash(id+44.));
	float b=hash(id-18.5);
	float d=length(local)/size;
	return mix(vec3(.48,.69,1),vec3(1,.86,.7),b)*(exp(-d*d)+exp(-d*.33)*.15)*pow(b,12.);
}
void fragment() {
	float t=seconds;
	vec2 p=(UV-.5)*vec2(4.,2.);
	float jump=smoothstep(12.,16.8,t);
	vec2 uv=p/(1.+jump*1.45);
	vec2 g=uv-vec2(.09,-.045);
	g=mat2(vec2(.95,.31),vec2(-.31,.95))*g;
	g=g*vec2(.74,1.16)+vec2(.62,.525);
	float mask=(1.-smoothstep(.26,.41,length(g-vec2(.62,.525))))+smoothstep(.1,.46,.62-g.x);
	mask=min(mask,1.)*smoothstep(.0,.08,min(min(g.x,g.y),min(1.-g.x,1.-g.y)));
	vec3 sky=texture(galaxy,g).rgb*mask*1.04;
	sky+=vec3(.005,.009,.023)+stars(uv,122.,.074)+stars(uv,40.,.041);
	// The near planet moves against the distant photographic sky.
	vec2 q=(uv-vec2(-.65-.006*t,.55+.003*t))/.489;
	float r=length(q);
	vec3 sun=normalize(vec3(.78,-.58,-.38));
	vec3 n=vec3(q,sqrt(max(0.,1.-r*r)));
	float light=dot(n,sun);
	float edge=max(0.,dot(normalize(q),sun.xy));
	vec3 blue=vec3(.18,.57,1);
	sky+=blue*edge*(exp(-abs(r-1.)*22.)*.53+exp(-abs(r-1.)*145.));
	if(r<1.) {
		vec2 topo=vec2(atan(n.x,n.z),asin(n.y))*9.;
		float land=cloud(topo);
		float haze=smoothstep(.43,.71,cloud(topo*2.+land*3.));
		vec3 surface=mix(vec3(.025,.16,.34),vec3(.37,.33,.23),smoothstep(.48,.52,land));
		surface=mix(surface,vec3(.95),haze)*max(light,0.);
		sky=vec3(.003,.006,.014)+surface+blue*edge*pow(r,12.)*.38+vec3(.68,.89,1.)*edge*pow(r,70.);
	}
	// An external front consumes the entire source sky.
	float turbulence=cloud(vec2(uv.y*5.,t*.38)+uv*2.);
	float front=(1.58-.205*t)-uv.x+uv.y*.27+(turbulence-.5)*.37;
	float fumes=cloud(uv*16.+vec2(.31*t,turbulence*3.));
	front+=(fumes-.5)*.056;
	float dist=abs(front);
	sky*=smoothstep(-.012,.003,front);
	sky+=vec3(1,.22,.036)*exp(-17.*dist)*(.27+1.4*fumes);
	sky+=vec3(1,.69,.36)*exp(-235.*dist)*2.;
	sky+=vec3(1,.29,.07)*smoothstep(.66,.79,fumes)*exp(-6.*dist);
	// Incoming breach with a turbulent rim and radial streaks.
	float open=smoothstep(8.7,12.,t);
	vec2 a=p*vec2(2.6-1.6*jump,1.);
	float angle=atan(a.y,a.x);
	float radius=length(a);
	float waves=cloud(vec2(cos(angle),sin(angle))*5.+t*.72);
	float ring=radius-(.335*open+pow(jump,3.)*1.9)*(1.+.27*(waves-.5));
	float ray=pow(noise2(vec2(angle*130.,radius*5.-3.*t)),6.);
	vec3 cyan=vec3(.19,.84,1.);
	sky*=smoothstep(-.01,.01,ring);
	sky+=open*cyan*(.39*exp(-abs(ring)*19.)+1.1*exp(-abs(ring)*137.));
	sky+=open*vec3(.85,1.,1.)*exp(-abs(ring)*410.)*1.8;
	sky+=jump*cyan*(ray+.17)*smoothstep(.01,.35,radius);
	sky=mix(sky,vec3(.74,1.,1.),smoothstep(15.,16.3,t));
	ALBEDO=sky*(1.-smoothstep(16.3,17.4,t));
}
