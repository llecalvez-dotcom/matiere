// Compose le ciel selon l'avancement : bande d'étoiles, poussière éclairée, gaz ionisé,
// nébuleuses. Toutes les teintes viennent des étoiles allumées (horizon.gd, tints).
// Avec band=1, glow=1 et matter=0, c'est exactement l'image finale.
uniform float band = 1.;    // Lumière des étoiles lancées.
uniform float bloom = 1.;   // Nébuleuses allumées.
uniform float hue = 1.;     // Couleurs propres du panorama ; à 0, seule celle des étoiles.
uniform vec3 star_tint = vec3(1.);
uniform float matter = 0.;  // Poussière et gaz éclairés.
uniform float spread = 0.;  // Part du ciel que ces nuages ont gagnée.
uniform vec3 cool_tint = vec3(.16,.42,.52);
uniform vec3 warm_tint = vec3(.62,.30,.17);
uniform vec3 crest_tint = vec3(.70,.86,.92);
uniform vec3 pole = vec3(0.,1.,0.); // Axe du plan où la matière se rassemble.
uniform vec4 nebulae[10];   // Direction et cosinus du rayon.
vec3 mix_sky(vec3 d,vec3 final_light,vec3 veils,float order){
	float cloud=0.,lit=0.;
	for(int i=0;i<10;i++){
		float inside=smoothstep(nebulae[i].w,mix(nebulae[i].w,1.,.55),dot(d,nebulae[i].xyz));
		if(inside>cloud){
			cloud=inside;
			lit=smoothstep(float(i)*.08,float(i)*.08+.2,bloom);
		}
	}
	float here=smoothstep(order*.72,order*.72+.28,band);
	vec3 plain=mix(star_tint*dot(final_light,vec3(.30,.55,.15)),final_light,hue);
	vec3 light=mix(plain*here*mix(.45,1.,band),mix(plain,final_light,lit)*max(lit,here*.25*band),cloud);
	veils*=veils; // Image enregistrée en racine carrée.
	float near=smoothstep(order*.60-.02,order*.60+.36,spread);
	// Le relief des nuages : creux profonds, crêtes éclairées par la matière chaude.
	float cool=veils.r*(.55+1.5*veils.r),warm=veils.g*(.55+1.5*veils.g);
	vec3 cold=cool_tint*cool*1.25+warm_tint*warm*1.15;
	// Les crêtes gardent la teinte des nuages : blanches, elles feraient de la neige.
	cold+=mix(crest_tint,cool_tint+warm_tint*.3,.5)*veils.b*.14;
	cold+=mix(cool_tint,warm_tint,.35)*.045;
	cold=vec3(1.)-exp(-cold*1.35);
	cold=mix(vec3(dot(cold,vec3(.30,.55,.15))),cold,.80);
	// Un ciel jeune garde ses nuages partout ; plus riche, il les rassemble autour d'un pôle.
	return light+cold*near*matter*mix(mix(.70,.22,smoothstep(.45,.85,spread)),1.12,exp(-pow(dot(d,pole)/.44,2.)));
}
