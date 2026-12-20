shader_type spatial;
render_mode unshaded;
uniform float assembly_reveal = 1.;
uniform float assembly_center = 0.;
uniform vec3 tint : source_color;
uniform int kind = 4;
uniform bool close_detail = false;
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
	float s=dot(normalize(NORMAL),normalize(vec3(-.72,.6,.54)));
	float light=.04+.96*max(0.,s);
	if(close_detail) light=.30+.70*max(0.,s);
	if(kind>=7 && kind<=12) {
		ALBEDO=tint*(.87+.28*n+.11*fine)*(0.72+.28*abs(NORMAL.z));
	} else if(kind==5 || kind==6){
		float band=.66+.24*sin(p.y*35.+n*1.1)+.14*sin(p.y*68.-2.*n);
		ALBEDO=tint*band*light;
	} else {
		ALBEDO=mix(tint*.55,tint*1.2,smoothstep(.35,.68,n))*(.8+.35*fine)*light;
	}
	if(assembly_reveal<.999) ALBEDO += vec3(.10,.34,.36)*exp(-abs(reveal_edge)*88.);
}
