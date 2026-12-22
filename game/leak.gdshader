shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;
// Air de la cabine aspiré vers une fissure.
uniform float opacity = 1.;
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	float along=clamp(UV.y*2.,0.,1.); // 1 contre la vitre
	float ring=UV.x*12.;
	float flow=noise(vec2(ring,along*7.-TIME*5.5))*.6+noise(vec2(ring*2.,along*15.-TIME*9.))*.4;
	float strands=smoothstep(.50,.86,flow);
	ALBEDO=vec3(.80,.93,1.)*strands*smoothstep(0.,.35,along)*(.35+.65*along)*.34*opacity;
	ALPHA=1.;
}
