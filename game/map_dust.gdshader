shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Poussière des grandes structures. VERTEX : part du rayon, hauteur, angle.
// UV.x : 0 à 1 galaxie, 1 à 2 toile (la partie décimale est la taille) ; UV.y : rang d'apparition.
uniform vec4 reach = vec4(.22,.38,.66,1.); // bords des quatre régions, part du rayon de la carte
uniform vec4 ripe = vec4(0.);
uniform float edge = 100.;
uniform float focus = -1.;
uniform float opening = 1.;
uniform float grain = 1.;
varying vec3 tone;
varying float soft;
void vertex(){
	bool web=UV.x>=1.;
	float size=web?UV.x-1.:UV.x;
	float from=web?reach.z*1.02:reach.x*.55;
	float to=web?1.02:reach.z*1.02;
	float r=mix(from,to,VERTEX.x)*edge;
	float tall=VERTEX.y*edge*(web?1.:reach.z*1.5);
	vec4 eye=MODELVIEW_MATRIX*vec4(cos(VERTEX.z)*r,tall,sin(VERTEX.z)*r,1.);
	POSITION=PROJECTION_MATRIX*eye;
	float grown=web?ripe.w:ripe.z;
	float shown=smoothstep(UV.y-.02,UV.y+.10,grown*1.12);
	float near=clamp(150./max(1.,-eye.z),.4,2.2);
	bool halo=size>.93;
	soft=halo?1.:0.;
	float wide=halo?(web?46.:40.)*near:(.9+size*2.2)*near;
	float light=halo?(web?.095:.055):(web?.60:.80)*(.65+.35*grown);
	// De près, la poussière s'efface devant les vrais astres.
	light*=smoothstep(4.,46.,-eye.z)*(focus<-.5?1.:.22);
	tone=COLOR.rgb*light*shown*opening;
	POINT_SIZE=(shown>.003?max(wide*2.2,1.6):0.)*grain;
}
void fragment(){
	float r=length(POINT_COORD*2.-1.);
	float noise=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	float light=mix(exp(-r*r*6.),pow(max(0.,1.-r),2.),soft)*step(r,1.);
	ALBEDO=tone*light+(noise-.5)/255.*soft*step(r,1.);
	ALPHA=1.;
}
