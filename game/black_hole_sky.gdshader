shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
uniform float assembly_reveal=1.;
uniform float assembly_center=0.;
global uniform float celestial_focus;
uniform float family=-1.;
varying vec3 local_view;
varying vec3 local_right;
varying vec3 local_up;
varying float world_y;
#include "res://black_hole_trace.gdshaderinc"

void vertex(){
	mat4 inverse_model=inverse(MODEL_MATRIX);
	vec3 origin=(inverse_model*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	local_view=normalize(origin);
	local_right=normalize((inverse_model*vec4(INV_VIEW_MATRIX[0].xyz,0.)).xyz);
	local_up=normalize((inverse_model*vec4(INV_VIEW_MATRIX[1].xyz,0.)).xyz);
	vec4 center=MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);
	float scale_factor=length(MODEL_MATRIX[0].xyz);
	center.xy+=VERTEX.xy*scale_factor;
	POSITION=PROJECTION_MATRIX*center;
	world_y=(INV_VIEW_MATRIX*center).y;
}
void fragment(){
	if(assembly_reveal<.999 && world_y-assembly_center>mix(-.44,.44,assembly_reveal)) discard;
	vec2 p=(UV-.5)*2.;
	vec3 origin=normalize(local_view)*31.5;
	vec3 ray=normalize(-normalize(local_view)+p.x*.37*normalize(local_right)-p.y*.37*normalize(local_up));
	vec4 result=trace_hole(origin,ray);
	if(result.a<.004) discard;
	ALBEDO=result.rgb/max(.03,result.a);
	ALPHA=result.a*((celestial_focus<-.5||family<-.5||abs(family-celestial_focus)<.5)?1.:.13);
}
