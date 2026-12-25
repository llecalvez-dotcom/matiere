float hash(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
float cloud(vec2 p){ return noise(p)*.52+noise(p*2.1+7.)*.27+noise(p*4.3+3.)*.14+noise(p*9.1)*.07; }
// Peau tannée : teinte inégale, taches, rousseurs, bords brunis.
vec3 parchment(vec2 q,float seed,float rim){
	vec2 p=q+seed*3.7;
	vec3 color=mix(vec3(.905,.835,.675),vec3(.835,.735,.545),smoothstep(.28,.78,cloud(p*2.3)));
	color=mix(color,vec3(.72,.585,.385),smoothstep(.60,.86,cloud(p*1.35+20.))*.50);
	// Auréole d'une vieille goutte d'eau.
	vec2 drop=vec2(hash(vec2(seed,1.)),.25+.7*hash(vec2(seed,2.)))*vec2(1.,1.3);
	float halo=length(q-drop)-(.10+.05*hash(vec2(seed,3.)))-.022*cloud(q*9.+seed);
	color*=1.-.10*smoothstep(.014,.0,abs(halo));
	// Rousseurs.
	vec2 cell=floor(p*17.);
	float spot=length(fract(p*17.)-.25-.5*vec2(hash(cell),hash(cell+9.)));
	color=mix(color,vec3(.56,.36,.18),smoothstep(.13*hash(cell+3.),.0,spot)*step(.80,hash(cell+5.))*.42);
	// Pores et fibres.
	color*=.965+.07*noise(p*190.)*noise(p*vec2(60.,8.));
	float worn=smoothstep(.0,.085,rim+(cloud(p*7.)-.5)*.055);
	return mix(vec3(.50,.345,.185),color,.34+.66*worn);
}
