shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Schwarzschild null-geodesic illustration. Radius is measured in units of
// the Schwarzschild radius of an ideal, non-rotating black hole.
uniform vec3 camera_pos = vec3(10.,7.,30.);
uniform vec3 camera_right = vec3(1.,0.,0.);
uniform vec3 camera_up = vec3(0.,1.,0.);
uniform float aspect=2.8;
uniform float lens=.3443;      // Tangente du demi-angle de champ vertical.
uniform vec2 center=vec2(0.);  // Place du trou noir dans l'image, de -1 à 1.
#include "res://black_hole_trace.gdshaderinc"

void fragment(){
	vec2 uv=(UV-.5)*2.-center;
	float reach=length(uv*vec2(aspect,1.))*lens*length(camera_pos);
	if(reach>26.) COLOR=vec4(0.);
	else{
		vec3 ray=normalize(normalize(-camera_pos)+uv.x*aspect*lens*camera_right-uv.y*lens*camera_up);
		vec4 seen=trace_hole(camera_pos,ray);
		COLOR=vec4(seen.rgb,seen.a)*(1.-smoothstep(20.,26.,reach));
	}
}
