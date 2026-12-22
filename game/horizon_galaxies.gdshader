shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Une case de la planche par galaxie. INSTANCE_CUSTOM : case, éclat, teinte, délai.
// Assez grande à l'écran, elle est peinte en direct et reste nette à tout zoom.
#include "res://horizon_paint.gdshaderinc"
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float gain = 1.;
uniform float rising = 1.;
uniform float pixel = .001;
varying flat vec3 tone;
varying flat float cell;
varying flat float live;
varying vec2 spot;
void vertex(){
	cell=floor(INSTANCE_CUSTOM.x+.5);
	spot=UV;
	UV=(UV+vec2(mod(cell,4.),floor(cell/4.)))/4.;
	float across=length(MODEL_MATRIX[0].xyz)/184.3/pixel;
	// Les elliptiques, sans détail à calculer, passent plus tôt en direct.
	live=cell>11.5 && cell<14.5?smoothstep(130.,240.,across):smoothstep(330.,560.,across);
	float lit=smoothstep(.25+INSTANCE_CUSTOM.w*.5,.5+INSTANCE_CUSTOM.w*.5,rising);
	tone=mix(vec3(1.,.86,.72),vec3(.86,.93,1.),INSTANCE_CUSTOM.z)*INSTANCE_CUSTOM.y*lit*gain;
	if(lit<=0.) VERTEX=vec3(0.);
}
void fragment(){
	vec3 light=live<1.?texture(sheet,UV).rgb:vec3(0.);
	if(live>0.) light=mix(light,paint_galaxy(int(cell),(spot-.5)*2.16,live),live);
	ALBEDO=light*tone;
	ALPHA=1.;
}
