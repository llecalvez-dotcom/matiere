shader_type canvas_item;
render_mode unshaded;

// Schwarzschild null-geodesic illustration. Radius is measured in units of
// the Schwarzschild radius of an ideal, non-rotating black hole.
uniform vec3 camera_pos = vec3(10.,7.,30.);
uniform vec3 camera_right = vec3(1.,0.,0.);
uniform vec3 camera_up = vec3(0.,1.,0.);
uniform float aspect=2.8;
uniform float time_offset=0.;
#include "res://black_hole_trace.gdshaderinc"

void fragment(){
	vec2 uv=(UV-.5)*2.;
	vec3 forward=normalize(-camera_pos);
	vec3 ray=normalize(forward+uv.x*aspect*.3443*camera_right-uv.y*.3443*camera_up);
	COLOR=vec4(trace_hole(camera_pos,ray).rgb,1.);
}
