shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Repeint une petite région du ciel à la résolution de l'écran.
#include "res://horizon_paint.gdshaderinc"
#include "res://horizon_mix.gdshaderinc"
uniform mat3 frame;
uniform vec2 reach = vec2(1.);
uniform float sharp = 1.;
uniform float deep = 0.; // Très fort grossissement : détail encore plus fin.
uniform vec4 strip = vec4(0.,0.,1.,1.);
uniform sampler2D order_map : filter_linear, repeat_enable;
void fragment(){
	vec2 at=(strip.xy+UV*strip.zw)*2.-1.;
	vec3 d=normalize(frame[0]*at.x*reach.x-frame[1]*at.y*reach.y+frame[2]);
	// Valeurs d'écran, comme dans horizon_sky.gdshader : le rendu Compatibility ne
	// convertit ni les images lues ni la couleur écrite.
	vec3 light=pow(paint_sky(d,sharp),vec3(1./2.2));
	if(deep>0.){
		// Volutes que le ciel peint ne contient pas : jamais d'aplat flou.
		vec3 drift=vec3(fbm(d*70.+31.,4),fbm(d*70.+47.,4),fbm(d*70.+63.,4));
		light*=mix(1.,.55+.9*fbm(d*95.+drift*7.,8),deep);
	}
	if(matter>0. || band<1. || bloom<1.){
		vec2 place=vec2(atan(d.x,-d.z)/TAU+.5,.5-asin(clamp(d.y,-1.,1.))/PI);
		light=mix_sky(d,light,sqrt(paint_matter(d,sharp).rgb),textureLod(order_map,place,0.).r);
	}
	COLOR=vec4(light+(hash1(vec3(FRAGCOORD.xy,5.))-.5)/255.,1.);
}
