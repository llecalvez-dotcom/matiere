shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Panorama peint par tools/horizon.gd, lu selon la direction du regard. Au
// télescope, horizon_lens.gd fournit la même peinture, agrandie et nette.
#include "res://horizon_mix.gdshaderinc"
uniform sampler2D panorama : source_color, filter_linear, repeat_enable;
uniform sampler2D veil_map : filter_linear, repeat_enable;
uniform sampler2D order_map : filter_linear, repeat_enable;
uniform sampler2D sharp_a : source_color, filter_linear, repeat_disable;
uniform sampler2D sharp_b : source_color, filter_linear, repeat_disable;
uniform mat3 frame_a;
uniform mat3 frame_b;
uniform vec2 reach_a = vec2(1.);
uniform vec2 reach_b = vec2(1.);
uniform float weight_a = 0.;
uniform float weight_b = 0.;
uniform float gain = 1.;
uniform float rising = 1.;
uniform float zoom = 1.;
uniform float pixel = .001;       // Angle d'un pixel, en radians.
uniform vec4 born = vec4(1.); // Part allumée de chaque couleur d'étoile.
varying vec3 ray;
void vertex(){ ray=VERTEX; }

// Région repeinte : couleur, et poids nul hors du cadre. Tout reste en valeurs
// d'écran : la convertir ici assombrirait le ciel dès qu'on grossit.
vec4 sharp_view(sampler2D picture,mat3 frame,vec2 reach,vec3 d){
	vec3 p=vec3(dot(d,frame[0]),dot(d,frame[1]),dot(d,frame[2]));
	if(p.z<=.01) return vec4(0.);
	vec2 at=p.xy/(p.z*reach);
	vec2 inside=1.-smoothstep(vec2(.90),vec2(.99),abs(at));
	return vec4(textureLod(picture,vec2(.5+at.x*.5,.5-at.y*.5),0.).rgb,inside.x*inside.y);
}
vec3 scatter(vec3 p){
	p=fract(p*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yxz+33.33);
	return fract((p.xxy+p.yxx)*p.zyx);
}
// Plus on grossit, plus on sépare d'étoiles : une couche par doublement du zoom.
vec3 resolved_stars(vec3 d){
	vec3 a=abs(d),total=vec3(0.);
	vec2 uv; float side;
	if(a.x>=a.y && a.x>=a.z){ uv=d.yz/a.x; side=d.x>0.?1.:2.; }
	else if(a.y>=a.z){ uv=d.xz/a.y; side=d.y>0.?3.:4.; }
	else{ uv=d.xy/a.z; side=d.z>0.?5.:6.; }
	float level=log2(zoom);
	for(int k=0;k<7;k++){
		float seen=smoothstep(float(k)*.85+.25,float(k)*.85+1.25,level);
		if(seen<=0.) break;
		float n=30.*exp2(float(k));
		vec2 cell=floor(uv*n),q=fract(uv*n);
		vec3 h=scatter(vec3(cell+float(k)*37.,side*17.+float(k)));
		vec2 m=(cell+.5)/n;
		vec3 c=normalize(side<2.5?vec3(1.,m):side<4.5?vec3(m.x,1.,m.y):vec3(m,1.));
		if(side==2.) c.x=-c.x; else if(side==4.) c.y=-c.y; else if(side==6.) c.z=-c.z;
		float crowd=.13+.62*exp(-pow(dot(c,pole)/.20,2.));
		if(h.z>crowd) continue;
		vec3 g=scatter(vec3(cell.yx+float(k)*11.,side*5.+3.));
		if(h.z>crowd*(g.y<.20?born.x:g.y<.45?born.y:g.y<.66?born.z:born.w)) continue;
		float flux=pow(g.x,5.);
		vec2 offset=(q-(.14+.72*h.xy))/n;
		float away=length(offset)/(pixel*sqrt(1.+dot(uv,uv)));
		float width=.95+2.1*flux;
		float shape=exp(-away*away/(width*width))+flux*.30*exp(-away/(width*1.6));
		vec3 tone=g.y<.45?mix(vec3(1.,.56,.30),vec3(1.,.90,.74),g.y/.45):mix(vec3(1.,.90,.74),vec3(.56,.74,1.),(g.y-.45)/.55);
		total+=tone*shape*(.10+.95*flux)*seen;
	}
	return total;
}
void fragment(){
	vec3 d=normalize(ray);
	vec2 at=vec2(atan(d.x,-d.z)/TAU+.5,.5-asin(clamp(d.y,-1.,1.))/PI);
	vec3 light=textureLod(panorama,at,0.).rgb;
	// Les régions les plus brillantes s'allument les premières.
	float bright=max(light.r,max(light.g,light.b));
	float lit=smoothstep(.10,.85,rising*(1.+.35*smoothstep(0.,.4,bright)));
	if(matter>0. || band<1. || bloom<1.) light=mix_sky(d,light,textureLod(veil_map,at,0.).rgb,textureLod(order_map,at,0.).r);
	if(weight_a>0.){ vec4 view=sharp_view(sharp_a,frame_a,reach_a,d); light=mix(light,view.rgb,view.a*weight_a); }
	if(weight_b>0.){ vec4 view=sharp_view(sharp_b,frame_b,reach_b,d); light=mix(light,view.rgb,view.a*weight_b); }
	if(zoom>1.15) light+=resolved_stars(d);
	ALBEDO=light*lit*gain;
	ALPHA=1.;
}
