shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
uniform float assembly_reveal = 1.;
uniform float assembly_center = 0.;
varying vec3 local;
void vertex(){ local=VERTEX; }
void fragment(){
	float r=length(local.xz);
	float x=(r-.46)/.17;
	float line=1.-smoothstep(.0,.045,abs(x-round(x)));
	ALBEDO=vec3(.16,.42,.48)*line*step(-.2,x)*step(x,4.2)*.34*smoothstep(.86,1.,assembly_reveal);
	ALPHA=1.;
}
