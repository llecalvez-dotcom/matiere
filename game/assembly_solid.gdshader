shader_type spatial;
render_mode unshaded;
uniform vec3 base_color : source_color;
uniform float assembly_reveal = 1.;
uniform float assembly_center = 0.;
varying float world_y;
void vertex(){world_y=(MODEL_MATRIX*vec4(VERTEX,1.)).y;}
void fragment(){
	float edge=mix(-.44,.44,assembly_reveal);
	float d=world_y-assembly_center-edge;
	if(assembly_reveal<.999 && d>0.) discard;
	ALBEDO=base_color;
	if(assembly_reveal<.999) ALBEDO+=vec3(.17,.48,.50)*exp(-abs(d)*95.);
}
