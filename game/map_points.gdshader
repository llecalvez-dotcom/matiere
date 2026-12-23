shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Chaque astre lancé est un point de lumière. UV.x : famille, UV.y : importance.
uniform float focus = -1.;
uniform float opening = 1.;
uniform float grain = 1.; // pixels par point d'interface
varying vec3 tone;
varying float power;
void vertex(){
	vec4 eye=MODELVIEW_MATRIX*vec4(VERTEX,1.);
	POSITION=PROJECTION_MATRIX*eye;
	bool found=focus<-.5||abs(UV.x-focus)<.5;
	float near=clamp(130./max(1.,-eye.z),.35,1.9);
	float size=max((1.25+UV.y*2.9)*near,1.05);
	if(focus>-.5) size=found?max(size*1.9,4.6):size*.8;
	power=(found?1.:.10)*(UV.x<3.5&&focus<-.5?.88:1.)*clamp(size/2.2,.52,1.)*opening;
	POINT_SIZE=max(size*2.4,2.)*grain;
	tone=COLOR.rgb;
}
void fragment(){
	float r=length(POINT_COORD*2.-1.);
	float light=exp(-r*r*7.)+.30*exp(-r*2.6)*(1.-r);
	ALBEDO=mix(tone,vec3(1.),exp(-r*r*18.)*.40)*max(0.,light)*power;
	ALPHA=1.;
}
