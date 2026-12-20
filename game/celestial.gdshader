shader_type spatial;
render_mode unshaded;
uniform float assembly_reveal = 1.;
uniform float assembly_center = 0.;
uniform vec3 tint : source_color;
uniform int kind = 4;
uniform bool close_detail = false;
uniform bool orbital_lighting=false;
uniform vec3 orbital_light=vec3(-.72,.6,.54);
uniform sampler2D regolith : filter_linear_mipmap,repeat_enable;
varying vec3 local;
varying float assembly_world_y;
void vertex(){local=VERTEX;assembly_world_y=(MODEL_MATRIX*vec4(VERTEX,1.)).y;}
void fragment(){
	float reveal_edge = assembly_world_y - assembly_center - mix(-.44,.44,assembly_reveal);
	if(assembly_reveal<.999 && reveal_edge>0.) discard;
	vec3 p=normalize(local);
	float n=texture(regolith,UV*3.).r;
	float fine=texture(regolith,UV*13.).r;
	if(close_detail) fine=mix(fine,texture(regolith,UV*70.).r,.45);
	vec3 light_dir=orbital_lighting?normalize((VIEW_MATRIX*vec4(orbital_light,0.)).xyz):normalize(vec3(-.72,.6,.54));
	float s=dot(normalize(NORMAL),light_dir);
	float light=.04+.96*max(0.,s);
	if(close_detail) light=.30+.70*max(0.,s);
	if(orbital_lighting) light=.20+.80*max(0.,s);
	float limb=pow(1.-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.,1.),4.);
	if(kind==4){
		float land=smoothstep(.47,.53,n+.12*(fine-.5));
		float climate=smoothstep(.3,.82,abs(p.y));
		vec3 ocean=vec3(.035,.135,.29);
		vec3 continent=mix(vec3(.12,.28,.13),vec3(.65,.48,.29),smoothstep(.47,.70,fine));
		vec3 surface=mix(ocean,continent,land);
		surface=mix(surface,vec3(.87,.91,.94),climate*.8);
		float clouds=texture(regolith,vec2(UV.x*5.+TIME*.002,UV.y*5.)).r;
		surface=mix(surface,vec3(.82,.87,.92),smoothstep(.58,.8,clouds)*.76);
		ALBEDO=surface*light+vec3(.15,.43,.70)*limb*.34;
	} else if(kind==5 || kind==6){
		float warp=(n-.5)*.11+(fine-.5)*.032;
		float lat=p.y+warp;
		float band=.66+.24*sin(lat*35.)+.14*sin(lat*68.-2.*n);
		vec3 cloud=mix(tint*.55,tint*1.3,band);
		ALBEDO=cloud*light+tint*limb*.1;
	} else {
		ALBEDO=mix(tint*.55,tint*1.2,smoothstep(.35,.68,n))*(.8+.35*fine)*light;
	}
	if(assembly_reveal<.999) ALBEDO += vec3(.10,.34,.36)*exp(-abs(reveal_edge)*88.);
}
