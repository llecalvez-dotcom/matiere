shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform float gain = 1.;
uniform vec4 born = vec4(1.); // Rouges, orangées, solaires, bleues déjà allumées.
uniform float young = 0.; // Ciel presque vide : étoiles plus nettes, naines rouges bien rouges.
uniform float zoom = 1.;
varying vec3 tone;
void vertex(){
	float size=UV.y*VIEWPORT_SIZE.y/880.*(1.+.22*log2(max(1.,zoom)))*(1.+.95*young);
	POINT_SIZE=max(1.4,size);
	float own=UV2.x<.20?born.x:UV2.x<.45?born.y:UV2.x<.66?born.z:born.w;
	float lit=smoothstep(UV.x*.5,UV.x*.5+.2,own);
	vec3 heat=UV2.x<.20?vec3(1.,.50,.34):UV2.x<.45?vec3(1.,.80,.62):vec3(1.);
	tone=COLOR.rgb*mix(vec3(1.),heat*2.4,young)*COLOR.a*lit*gain*min(1.,size/1.4);
}
void fragment(){
	vec2 q=(POINT_COORD-.5)*2.;
	float r=dot(q,q);
	if(r>1.) discard;
	ALBEDO=tone*(exp(-r*11.)+.22*exp(-r*2.6))*(1.-r)*1.25;
	ALPHA=1.;
}
