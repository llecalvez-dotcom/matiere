shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform float time_ratio = 0.0;
uniform float power = 0.0;
uniform bool transfer = false;
// Arrivée : 0 petit corps, 1 planète, 2 étoile, 3 trou noir, 4 gaz et galaxies
uniform int arrival = 0;
uniform vec3 tint : source_color = vec3(.18,.67,.78);

float line(float d,float width){ return exp(-pow(d/width,2.)); }

void fragment() {
	vec2 p = (UV-.5)*2.;
	float radius = length(p);
	float angle = atan(p.y,p.x);
	float t = clamp(time_ratio,0.,1.);
	float edge = 1.-smoothstep(.75,1.,radius);
	float rays = pow(max(0.,cos(angle*8.+.25*sin(angle*13.))),11.);
	float core = exp(-radius*radius*22.)*(1.-t);
	float light;
	if(!transfer){
		float ring = line(radius-mix(.10,.82,t),.030);
		light = core*1.1+ring*.64+exp(-radius*radius*4.)*(1.-t)*.36+rays*exp(-radius*4.)*(1.-t)*.56;
	}else if(arrival==0){
		light = line(radius-mix(.08,.55,t),.022)*1.2+core*.7;
	}else if(arrival==1){
		// Deux ondes et leur horizon.
		light = line(radius-mix(.10,.80,t),.018)*1.4+line(radius-mix(.02,.55,t),.045)*.5+core*.6;
		light += line(p.y,.012+.02*t)*exp(-abs(p.x)*3.)*(1.-t);
	}else if(arrival==2){
		// Allumage : longues aigrettes et couronne qui s'ouvre.
		float needles = pow(abs(cos(angle*2.)),60.)*exp(-radius*2.4)+pow(abs(sin(angle*3.+.6)),40.)*exp(-radius*4.5)*.6;
		light = exp(-radius*radius*mix(60.,9.,t))*1.7+needles*1.1+line(radius-mix(.05,.88,sqrt(t)),.05)*.55;
	}else if(arrival==3){
		// Effondrement : l'onde se referme au lieu de s'étendre.
		float r = mix(.92,.09,smoothstep(0.,.75,t));
		float swirl = .55+.45*sin(angle*3.+radius*22.-t*26.);
		light = line(radius-r,.03)*1.5+swirl*smoothstep(r-.34,r,radius)*(1.-smoothstep(r,r+.05,radius))*.35;
		light += line(radius-.10,.012)*smoothstep(.55,.8,t)*2.;
		light *= smoothstep(.05,.09,radius);
	}else{
		// Deux bras se déroulent depuis le centre.
		float reach = mix(.08,.95,t);
		float arm = pow(.5+.5*cos(2.*angle-log(radius*9.+.2)*4.6+t*6.),5.);
		light = arm*(1.-smoothstep(reach*.72,reach,radius))*exp(-radius*1.4)*1.1+exp(-radius*radius*50.)*1.2;
	}
	float intensity = light*edge*power;
	ALBEDO=mix(tint,vec3(1.),clamp(core+intensity*.35,0.,.9));
	ALPHA=clamp(intensity,0.,1.);
}
