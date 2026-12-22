shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Médaillon de la frise des rencontres : portrait cerclé de laiton, émail sombre
// tant que la famille n'a pas été étudiée.
uniform sampler2D portrait : source_color, filter_linear_mipmap;
uniform float lit = 0.;
uniform float shine = 0.;

void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float px=max(fwidth(r),.01);
	if(r>1.) discard;
	// Vide : une simple empreinte dans l'émail blanc.
	vec3 inside=vec3(.60,.62,.60)*(.90+.10*p.y)-.10*smoothstep(.45,.84,r)*(.5-.5*p.y);
	if(lit>0.) inside=mix(inside,texture(portrait,p*.55+.5).rgb*1.05,lit);
	vec3 brass=vec3(.62,.44,.20)*(.75+.55*clamp(-p.y+.25*p.x,-1.,1.));
	vec3 rim=mix(vec3(.46,.48,.46)*(1.-.18*p.y),brass*1.25,lit);
	vec3 c=mix(inside,rim,smoothstep(.84-px,.84,r));
	c=mix(c,vec3(.74,.75,.72),smoothstep(.95-px,.95,r));
	ALBEDO=c+vec3(.9,.8,.5)*shine*(1.-smoothstep(.0,1.,r));
}
