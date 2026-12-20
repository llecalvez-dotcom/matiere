shader_type spatial;
render_mode unshaded, cull_back, blend_add, depth_draw_never;
uniform float assembly_reveal=1.;
uniform float assembly_center=0.;
varying float world_y;
void vertex(){world_y=(MODEL_MATRIX*vec4(VERTEX,1.)).y;}
void fragment(){
	if(assembly_reveal<.999 && world_y-assembly_center>mix(-.44,.44,assembly_reveal)) discard;
	float limb=1.-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.,1.);
	float ring=pow(limb,18.);
	ALBEDO=vec3(1.,.49,.12);
	ALPHA=ring*.75;
}
