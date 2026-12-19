shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

varying vec3 thread_color;
varying float energy;

void vertex() {
	float x=VERTEX.x;
	float intake=1.0-smoothstep(-.8,-.12,x);
	float braid=smoothstep(.04,.65,x);
	float shift=TIME*(.44+intake*.85+braid*.54);
	float c=cos(shift);
	float s=sin(shift);
	VERTEX.yz=mat2(vec2(c,s),vec2(-s,c))*VERTEX.yz;
	VERTEX.y+=sin(x*15.0+UV.y*63.0+TIME*2.7)*.035*intake;
	VERTEX.z+=cos(x*12.0+UV.y*43.0-TIME*1.6)*.024*intake;
	thread_color=COLOR.rgb;
	float pulse=pow(.5+.5*cos(x*17.0-TIME*4.0+UV.y*22.0),5.0);
	energy=.65+.65*pulse+1.1*exp(-pow(x*9.0,2.0));
}
void fragment() {
	ALBEDO=thread_color*energy;
}
