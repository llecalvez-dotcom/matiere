shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "parchment.gdshaderinc"
// Cuir de veau très ancien : gerçures, plis, filets poussés à froid et arêtes râpées.
uniform vec2 extent = vec2(1.1,.7);
uniform float assembly_reveal = 1.;
uniform float assembly_center = 0.;
varying vec3 local;
varying vec3 world;
void vertex(){ local=VERTEX; world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	if(assembly_reveal<.999&&world.y-assembly_center>mix(-.44,.44,assembly_reveal)) discard;
	vec2 q=vec2(abs(local.x),local.z+local.y);
	float big=cloud(q*3.1);
	vec3 color=mix(vec3(.205,.105,.058),vec3(.115,.057,.034),big);
	// Gerçures : crêtes fines d'un bruit étiré.
	float crack=abs(noise(q*vec2(34.,21.)+big*3.)-.5);
	float vein=abs(noise(q*vec2(12.,29.)+5.)-.5);
	color=mix(color,vec3(.34,.19,.105),smoothstep(.045,.0,crack)*.40+smoothstep(.028,.0,vein)*.34);
	color*=.86+.28*noise(q*170.);
	// Double filet à froid le long des plats.
	vec2 gap=extent-abs(vec2(local.x,local.z));
	float rim=min(gap.x,gap.y);
	color*=1.-.45*smoothstep(.004,.0,abs(rim-.075))-.30*smoothstep(.003,.0,abs(rim-.088));
	// Les arêtes ont perdu leur couleur.
	float bare=smoothstep(.020,.0,rim+(noise(q*24.)-.5)*.026);
	color=mix(color,vec3(.46,.30,.18),bare*.62);
	ALBEDO=color;
	ROUGHNESS=mix(.46,.82,clamp(bare+noise(q*40.)*.45,0.,1.));
	SPECULAR=.42;
}
