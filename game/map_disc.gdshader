shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Plan de la carte. Au début, des nappes très douces séparent les échelles ; elles
// laissent place à la lueur des bras, puis à celle du bord de l'univers observable.
uniform vec4 reach = vec4(.22,.38,.66,1.);
uniform vec4 ripe = vec4(0.);
uniform float phase = .9;
uniform float twist = 4.3;
uniform float opening = 1.;
uniform float focus = -1.;

float hash(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float cloud(vec2 p){ return noise(p)*.55+noise(p*2.1+7.)*.29+noise(p*4.3+19.)*.16; }

void fragment(){
	vec2 p=(UV*2.-1.)*1.12;
	float r=length(p);
	float a=atan(p.y,p.x);
	float shelf=0.;
	for(int i=0;i<4;i++){
		float edge=reach[i];
		shelf+=smoothstep(edge-.45,edge-.05,r)*(1.-smoothstep(edge-.05,edge+.11,r));
	}
	vec3 light=vec3(.95,.92,.84)*shelf*.020*(1.-smoothstep(.05,.60,ripe.z));
	// Galaxie : cœur chaud, deux grands bras, deux plus pâles, voiles de poussière.
	float from=reach.x*.55;
	float u=(r-from)/max(.01,reach.z*1.02-from);
	float turn=phase+twist*log(1.+3.*max(u,0.))/log(4.);
	float mist=cloud(p*9./max(.2,reach.z)+3.);
	float bend=(mist-.5)*.9;
	float main_arm=exp((cos(2.*(a-turn)+bend)-1.)*2.6);
	float pale_arm=exp((cos(2.*(a-turn-PI*.5)+bend)-1.)*3.6)*.40;
	float lane=exp((cos(2.*(a-turn+.30)+bend)-1.)*11.);
	float body=(1.-smoothstep(.55,1.08,u))*smoothstep(-.35,.12,u);
	float grown=ripe.z*ripe.z*(1.6-.6*ripe.z);
	float arms=(main_arm+pale_arm+.10)*body*(.35+1.1*mist)*(1.-.62*lane);
	vec3 hue=mix(vec3(1.,.80,.55),vec3(.80,.80,.86),smoothstep(.0,.8,u));
	hue=mix(hue,vec3(.95,.50,.48),smoothstep(.62,.80,cloud(p*17.+40.))*main_arm*.55);
	light+=hue*arms*.32*grown;
	light+=vec3(1.,.83,.58)*(exp(-r/max(.05,reach.z)*5.5)*.40*grown+exp(-r*9.)*.10);
	// Lueur du bord : la plus vieille lumière de l'univers, seulement quand tout est là.
	float last=smoothstep(.88,1.,ripe.w);
	float rim=smoothstep(.62,1.02,r)*(1.-smoothstep(1.00,1.12,r));
	float patchy=.15+1.5*cloud(p*11.+60.);
	light+=mix(vec3(1.,.62,.36),vec3(.86,.80,.72),cloud(vec2(cos(a),sin(a))*5.+90.))*rim*patchy*.050*last;
	float grit=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	// Le plan s'efface près de la caméra : il ne coupe jamais un astre en deux.
	light*=smoothstep(8.,75.,-VERTEX.z);
	ALBEDO=light*opening*(focus<-.5?1.:.35)+(grit-.5)/255.*step(r,1.12);
	ALPHA=1.;
}
