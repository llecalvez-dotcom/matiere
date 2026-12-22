shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Nuage de points du grand final. Chaque point passe d'une première position à
// une seconde, après un délai qui lui est propre.
uniform float spread = 1.;
uniform float settle = 0.;   // 0 : première position, 1 : seconde
uniform float stagger = 0.;  // étalement des départs
uniform float swirl = 0.;    // rotation, plus rapide près du centre
uniform float jitter = 0.;   // frémissement de l'atome
uniform float gain = 1.;
uniform float size = 1.;
uniform float reveal = 1.;   // part des points allumés
varying vec3 tone;
varying float energy;
float h(float n){ return fract(sin(n*127.1)*43758.5453); }
void vertex(){
	float seed=UV.x;
	float k=clamp(settle*(1.+stagger)-seed*stagger,0.,1.);
	k=k*k*(3.-2.*k);
	vec3 p=mix(VERTEX,CUSTOM0.xyz,k);
	if(jitter>0.){
		float beat=floor(TIME*7.+seed*13.);
		p+=(vec3(h(beat+seed*91.),h(beat+seed*37.),h(beat+seed*53.))-.5)*jitter;
	}
	float reach=length(p.xz);
	float turn=swirl/(.35+reach);
	float c=cos(turn),s=sin(turn);
	p=vec3(p.x*c-p.z*s,p.y,p.x*s+p.z*c)*spread;
	vec4 seen=MODELVIEW_MATRIX*vec4(p,1.);
	POSITION=PROJECTION_MATRIX*seen;
	float depth=max(.05,-seen.z);
	float wanted=size*UV.y*VIEWPORT_SIZE.y/880./depth;
	POINT_SIZE=clamp(wanted,1.2,190.);
	// Sous un pixel, le point s'affaiblit au lieu de scintiller.
	energy=gain*COLOR.a*min(1.,wanted/1.2)*step(seed,reveal)*smoothstep(.02,.35,depth);
	energy*=.86+.14*sin(TIME*(1.+seed*3.)+seed*40.);
	tone=COLOR.rgb;
}
void fragment(){
	vec2 q=(POINT_COORD-.5)*2.;
	float r=dot(q,q);
	if(r>1.) discard;
	ALBEDO=tone*energy*(exp(-r*5.)+.6*exp(-r*22.))*(1.-r);
	ALPHA=1.;
}
