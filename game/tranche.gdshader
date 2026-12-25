shader_type spatial;
render_mode cull_disabled;
#include "parchment.gdshaderinc"
// Bord des cahiers : des centaines de feuilles serrées, salies par les mains.
uniform float tall = .13;
uniform float assembly_reveal = 1.;
uniform float assembly_center = 0.;
varying vec3 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	if(assembly_reveal<.999&&world.y-assembly_center>mix(-.44,.44,assembly_reveal)) discard;
	float d=UV.y;
	float wander=(noise(vec2(UV.x*5.,d*9.))-.5)*.010;
	float sheet=(d+wander)*tall*430.;
	float fine=1.-smoothstep(.35,1.4,fwidth(sheet));
	float lines=noise(vec2(UV.x*7.,sheet));
	float quires=noise(vec2(UV.x*1.3,(d+wander)*tall*120.));
	float gap=smoothstep(.86,.98,sin((d+wander*.6)*tall*190.)*.5+.5);
	vec3 color=mix(vec3(.80,.68,.47),vec3(.47,.31,.18),mix(.5,lines,fine)*.62+quires*.40);
	color*=1.-.38*gap;
	color*=.72+.28*noise(vec2(UV.x*9.,d*3.));
	color=mix(color,vec3(.38,.20,.13),smoothstep(.55,.9,cloud(vec2(UV.x*2.6,d*1.4)))*.45);
	color*=mix(1.,.55,smoothstep(.86,1.,d));
	ALBEDO=color;
	ROUGHNESS=.92;
	SPECULAR=.12;
}
