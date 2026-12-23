shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
#include "res://celestial_common.gdshaderinc"
// Faisceaux d'un pulsar : l'axe magnétique incliné balaie le ciel. Rotation ralentie.
uniform vec3 tint : source_color = vec3(.6,.85,1.);
uniform float obliquity = .55;
uniform float spin = 1.7;
varying float height;
varying float facing;
void vertex(){
	height=abs(VERTEX.y);
	float side=sign(VERTEX.y);
	vec3 p=VERTEX;
	vec3 n=NORMAL;
	float a=obliquity;
	mat3 tilt=mat3(vec3(cos(a),sin(a),0.),vec3(-sin(a),cos(a),0.),vec3(0.,0.,1.));
	float w=TIME*spin+seed;
	mat3 turn=mat3(vec3(cos(w),0.,-sin(w)),vec3(0.,1.,0.),vec3(sin(w),0.,cos(w)));
	VERTEX=turn*tilt*p;
	NORMAL=turn*tilt*n;
}
void fragment(){
	float along=clamp((height-.9)/3.1,0.,1.);
	float soft=pow(abs(dot(normalize(NORMAL),normalize(VIEW))),1.6);
	float pulse=.80+.20*sin(height*9.-TIME*9.);
	ALBEDO=mix(vec3(.90,.97,1.),tint,smoothstep(0.,.35,along))*soft*pow(1.-along,1.7)*pulse*.62*smoothstep(.86,1.,assembly_reveal);
	ALBEDO*=attention();
	// Même lumière ajoutée, mais une opacité égale à son éclat : dans la vue rapprochée,
	// un halo ne découpe pas de disque noir devant le ciel.
	float body=clamp(max(ALBEDO.r,max(ALBEDO.g,ALBEDO.b)),.0005,1.);
	ALBEDO/=body;
	ALPHA=body;
}
