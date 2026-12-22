shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
#include "res://celestial_common.gdshaderinc"
// Anneaux dans le plan XZ ; le corps central est une sphère de rayon 1.
uniform vec3 ring_color : source_color = vec3(.8,.72,.58);
uniform float opacity = 1.;
uniform float inner = 1.32;
uniform float outer = 2.25;
varying vec3 local;
varying vec3 world;
void vertex(){
	local=VERTEX;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float edge_glow;
	if(assembly_cut(world.y,edge_glow)) discard;
	float r=length(local.xz);
	float x=(r-inner)/(outer-inner);
	if(x<0. || x>1.) discard;
	float lanes=vnoise(vec3(x*9.+seed,1.,2.))*.5+vnoise(vec3(x*31.+seed,3.,1.))*.3+vnoise(vec3(x*97.,seed,5.))*.2;
	float density=smoothstep(.18,.62,lanes)*smoothstep(0.,.05,x)*(1.-smoothstep(.95,1.,x));
	density*=1.-.93*smoothstep(.022,.010,abs(x-.68)); // Division sombre, comme celle de Cassini.
	density*=mix(.42,1.,smoothstep(.10,.30,x));
	vec3 l=normalize(transpose(mat3(MODEL_MATRIX))*key_light(INV_VIEW_MATRIX,normalize(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz)));
	// Ombre portée par la planète sur les anneaux.
	float along=dot(local,l);
	float miss=length(local-l*along);
	float shadow=along<0.?smoothstep(.93,1.05,miss):1.;
	float grain=.86+.14*hash1(floor(vec3(atan(local.z,local.x)*210.,x*260.,seed)));
	vec3 color=mix(ring_color*.62,ring_color*1.14,lanes)*grain;
	ALBEDO=color*(key_color()*shadow*(.62+.45*abs(l.y))+fill_light())+vec3(.10,.34,.36)*edge_glow;
	ALPHA=clamp(density*opacity*1.15,0.,.96)*attention();
}
