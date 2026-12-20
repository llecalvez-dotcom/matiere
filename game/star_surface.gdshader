shader_type spatial;
render_mode unshaded, cull_back;
uniform float assembly_reveal = 1.;
uniform float assembly_center = 0.;
uniform sampler2D regolith : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float phase=0.;
uniform float detail=0.;
varying vec3 local;
varying float world_y;
void vertex(){
	local=VERTEX;
	world_y=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
}
void fragment(){
	if(assembly_reveal<.999 && world_y-assembly_center>mix(-.44,.44,assembly_reveal)) discard;
	vec3 p=normalize(local);
	vec3 w=pow(abs(p),vec3(3.));
	w/=dot(w,vec3(1.));
	vec2 shift=vec2(TIME*.019,TIME*.013);
	vec3 cells=vec3(texture(regolith,p.xy*7.+shift).r,texture(regolith,p.yz*7.+shift.yx).r,texture(regolith,p.zx*7.-shift).r);
	float granite=dot(cells,w);
	float filaments=texture(regolith,UV*vec2(29.,16.)+shift*2.).r;
	float spots=smoothstep(.22,.43,texture(regolith,UV*3.+shift*.35).r);
	float limb=pow(clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.),.38);
	vec3 base=tint;
	base=mix(base,vec3(1.,.28,.075),clamp(phase,0.,1.)*.72);
	base=mix(base,vec3(.94,.78,.48),smoothstep(1.,2.,phase));
	base=mix(base,vec3(.63,.79,1.),smoothstep(2.,3.,phase));
	float flicker=.88+.12*sin(TIME*3.+granite*12.);
	float surface=(.62+.72*granite+.28*filaments)*mix(.68,1.,spots)*flicker;
	float flash=1.+smoothstep(1.6,2.,phase)*(1.-smoothstep(2.,2.8,phase))*.9;
	ALBEDO=base*surface*(.48+.65*limb)*flash;
}
