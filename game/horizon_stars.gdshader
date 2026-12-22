shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform float gain = 1.;
uniform float rising = 1.;
uniform float zoom = 1.;
varying vec3 tone;
void vertex(){
	float size=UV.y*VIEWPORT_SIZE.y/880.*(1.+.22*log2(max(1.,zoom)));
	POINT_SIZE=max(1.4,size);
	float lit=smoothstep(UV.x*.5,UV.x*.5+.2,rising);
	tone=COLOR.rgb*COLOR.a*lit*gain*min(1.,size/1.4);
}
void fragment(){
	vec2 q=(POINT_COORD-.5)*2.;
	float r=dot(q,q);
	if(r>1.) discard;
	ALBEDO=tone*(exp(-r*11.)+.22*exp(-r*2.6))*(1.-r)*1.25;
	ALPHA=1.;
}
