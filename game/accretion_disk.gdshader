shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform float assembly_reveal=1.;
uniform float assembly_center=0.;
uniform sampler2D regolith : repeat_enable, filter_linear_mipmap;
varying float world_y;
void vertex(){world_y=(MODEL_MATRIX*vec4(VERTEX,1.)).y;}
void fragment(){
	if(assembly_reveal<.999 && world_y-assembly_center>mix(-.44,.44,assembly_reveal)) discard;
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	if(r<.2727 || r>.995) discard;
	float a=atan(p.y,p.x);
	float t=TIME*.35;
	float gas=texture(regolith,vec2(r*18.,a/6.283*5.-t/(.4+r))).r;
	float fine=texture(regolith,vec2(r*67.,a/6.283*21.+t)).r;
	float ripples=.84+.16*sin(r*47.+gas*11.);
	float inner=1.-smoothstep(.2727,.79,r);
	float edge=smoothstep(.2727,.30,r)*(1.-smoothstep(.87,.995,r));
	float beaming=.52+.48*pow(.5+.5*cos(a+.8),2.);
	vec3 heat=mix(vec3(.48,.085,.014),vec3(1.,.52,.14),inner);
	heat=mix(heat,vec3(1.,.94,.72),pow(inner,4.));
	ALBEDO=heat*edge*beaming*(.42+.85*gas+.32*fine)*ripples;
}
