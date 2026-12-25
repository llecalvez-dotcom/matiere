shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "parchment.gdshaderinc"
// Les feuilles qui bâillent sous la page ouverte.
uniform float seed = 1.;
uniform float assembly_reveal = 1.;
uniform float assembly_center = 0.;
varying vec3 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	if(assembly_reveal<.999&&world.y-assembly_center>mix(-.44,.44,assembly_reveal)) discard;
	float rim=min(1.-UV2.x,min(UV2.y,1.-UV2.y)*1.3125);
	if(rim<.0045*cloud(UV2*vec2(26.,34.)+seed)) discard;
	vec3 color=parchment(vec2(UV2.x,UV2.y*1.3125),seed,rim);
	ALBEDO=color*mix(.30,1.,smoothstep(-.015,.115,UV2.x))*.80;
	ROUGHNESS=.88;
	SPECULAR=.18;
}
