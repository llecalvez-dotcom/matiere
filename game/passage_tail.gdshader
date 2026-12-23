shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
// Queues d'une comète vue de près : gaz bleu, droit, et poussière dorée, évasée.
#include "res://celestial_common.gdshaderinc"
uniform float dusty = 0.;
void fragment(){
	// Les flancs d'un cylindre occupent la moitié haute de la texture.
	float along=clamp(UV.y*2.,0.,1.); // 1 près du noyau.
	float turn=UV.x*TAU;
	vec3 at=vec3(cos(turn)*1.3,sin(turn)*1.3,(1.-along)*(dusty>.5?2.2:5.)-TIME*(dusty>.5?.10:.34));
	float flow=fbm(at+seed,5);
	float strands=pow(ridged(vec3(at.xy*3.,at.z*.6),4),dusty>.5?1.4:3.);
	float rim=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),.6);
	float light=pow(along,dusty>.5?2.2:1.5)*(.25+.95*flow)*(.35+1.2*strands)*(1.-rim*.75);
	ALBEDO=mix(vec3(.38,.66,1.),vec3(1.,.82,.56),dusty)*light*(dusty>.5?.80:1.05);
	// Même lumière ajoutée, mais une opacité égale à son éclat : dans la vue rapprochée,
	// un halo ne découpe pas de disque noir devant le ciel.
	float body=clamp(max(ALBEDO.r,max(ALBEDO.g,ALBEDO.b)),.0005,1.);
	ALBEDO/=body;
	ALPHA=body;
}
