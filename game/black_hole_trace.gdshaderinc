const float DISK_INNER=3.;
const float DISK_OUTER=11.;

float hash(vec2 p){
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float noise2(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
float fbm(vec2 p){
	float v=0.;
	float amp=.52;
	for(int i=0;i<4;i++){
		v+=amp*noise2(p);
		p=mat2(vec2(1.7,1.1),vec2(-1.1,1.7))*p+7.13;
		amp*=.5;
	}
	return v;
}

// In the orbital plane, r'' - r theta'^2 = -3 M L^2 / r^4.
// M is 1/2 in units where the Schwarzschild radius equals one.
vec3 acceleration(vec3 p,float angular_momentum_sq){
	float r2=max(dot(p,p),.60);
	return -1.5*angular_momentum_sq*p/(r2*r2*sqrt(r2));
}

vec4 disk_light(vec3 hit,vec3 ray){
	float r=length(hit.xz);
	if(r<DISK_INNER || r>DISK_OUTER) return vec4(0.);
	float theta=atan(hit.z,hit.x);
	float time=TIME;
	float orbital=pow(max(r,3.)/3.,-1.5);
	float flow=theta-time*.72*orbital;
	vec2 q=vec2(r*1.25,flow*2.7+log(r)*3.1);
	float turbulence=fbm(q);
	float filaments=fbm(vec2(r*8.,flow*5.+turbulence*2.));
	float streak=.68+.32*sin(r*12.7+6.5*turbulence+flow*3.);
	float density=clamp(.24+.78*turbulence+.33*filaments,0.,1.4);
	float inner=smoothstep(DISK_INNER,DISK_INNER+.45,r);
	float outer=1.-smoothstep(8.7,DISK_OUTER,r);
	float temp=pow(DISK_INNER/r,.75);
	vec3 tangent=normalize(vec3(-hit.z,0.,hit.x));
	float speed=sqrt(.5/max(r-1.,1.));
	float beta=dot(tangent,-normalize(ray))*speed;
	float doppler=pow(clamp(1./(1.-beta),.65,1.65),2.6);
	float redshift=sqrt(max(.05,1.-1./r));
	float intensity=(.35+.65*streak)*density*temp*temp*inner*outer*doppler*redshift*4.4;
	vec3 hot=mix(vec3(.24,.037,.008),vec3(1.,.34,.055),smoothstep(.31,.67,temp));
	hot=mix(hot,vec3(1.,.93,.74),smoothstep(.66,1.,temp));
	float opacity=clamp((.36+.6*density)*inner*outer,0.,.94);
	return vec4(hot*intensity,opacity);
}

vec4 trace_hole(vec3 origin,vec3 ray){
	vec3 position=origin;
	vec3 velocity=ray;
	float impact2=dot(cross(position,velocity),cross(position,velocity));
	vec3 light=vec3(0.);
	float transmission=1.;
		bool captured=false;
	float start_radius=length(position);
	for(int i=0;i<180;i++){
		float r=length(position);
		if(r<1.005){ captured=true; break; }
		if(i>6 && r>start_radius+15. && dot(position,velocity)>0.) break;
		float step_size=clamp(r*.052/(length(velocity)+.08),.018,1.8);
		vec3 next_velocity=velocity+acceleration(position,impact2)*step_size*.5;
		vec3 next=position+next_velocity*step_size;
		next_velocity+=acceleration(next,impact2)*step_size*.5;
		// Different images of the same disk appear when bent rays cross its plane.
		if(position.y*next.y<0. && abs(position.y-next.y)>.00001){
			float t=position.y/(position.y-next.y);
			vec3 hit=mix(position,next,t);
			vec4 emitted=disk_light(hit,next_velocity);
			light+=emitted.rgb*emitted.a*transmission;
			transmission*=1.-emitted.a;
			if(transmission<.018) break;
		}
		position=next;
		velocity=next_velocity;
	}
	// A narrow unresolved photon-ring glow, surrounding rather than filling
	// the captured silhouette. The ray integration produces the lensed disk.
	float impact=sqrt(max(impact2,0.));
	float critical=2.598076;
	float ring=exp(-pow((impact-critical)/.115,2.));
	float halo=exp(-pow((impact-critical)/.46,2.));
	light+=vec3(1.,.52,.17)*(ring*.13+halo*.025)*(captured?.50:1.);
	vec3 mapped=vec3(1.)-exp(-light*1.38);
	vec3 final_color=pow(mapped,vec3(.86));
	float opacity=captured?1.:clamp(max(max(final_color.r,final_color.g),final_color.b)*2.,0.,1.);
	return vec4(final_color,opacity);
}
