shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Feuille du bureau. En main, elle s'éclaire elle-même pour se lire sans reflet ni ombre.
uniform sampler2D ink : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool printed = false;
uniform float curl = 0.;   // Coins relevés quand on la survole ou la porte.
uniform float sway = 0.;   // Pli dû au mouvement.
uniform float held = 0.;
uniform float ready = 0.;  // Pastille : assez de matière pour l'étudier.
uniform float scan = -1.;  // Lecture dans le cadre d'étude, de haut en bas.
uniform float glow = 0.;
uniform vec2 extent = vec2(.21,.273);
void vertex(){
	vec2 p=UV-.5;
	float corner=abs(p.x)*2.;
	VERTEX.y+=curl*(.016*corner*corner+.010*p.y*p.y*4.)+sway*p.y*.05*(1.-corner*.3);
	NORMAL=normalize(vec3(-curl*.128*p.x/extent.x*.5,1.,-(curl*.08*p.y+sway*.05)/extent.y*.5));
}
float disc(vec2 p,float r){ float d=length(p)-r; return 1.-smoothstep(-fwidth(d),fwidth(d),d); }
void fragment(){
	vec3 paper=vec3(.953,.925,.863);
	vec3 color=paper;
	if(printed&&FRONT_FACING) color=texture(ink,UV).rgb;
	else if(!FRONT_FACING) color=paper*.94;
	vec2 inch=UV*extent;
	float rim=min(min(inch.x,extent.x-inch.x),min(inch.y,extent.y-inch.y));
	color*=mix(.90,1.,smoothstep(0.,.0035,rim));
	if(FRONT_FACING&&ready>.01){
		vec2 q=inch-vec2(extent.x-.0175,.0175);
		color=mix(color,vec3(.36,.58,.42),disc(q,.0085*ready));
		// Une coche.
		vec2 a=vec2(-.0038,.0002),b=vec2(-.0010,.0030),c=vec2(.0040,-.0030);
		vec2 ab=b-a,bc=c-b;
		float d=min(length(q-a-ab*clamp(dot(q-a,ab)/dot(ab,ab),0.,1.)),length(q-b-bc*clamp(dot(q-b,bc)/dot(bc,bc),0.,1.)));
		color=mix(color,vec3(1.),(1.-smoothstep(.0009,.0013,d))*step(.9,ready));
	}
	float shine=0.;
	if(scan>=0.&&FRONT_FACING){
		// Le faisceau descend : ce qu'il a lu s'éclaircit, le reste attend dans l'ombre.
		float reach=scan+.012*sin(TIME*3.);
		color*=mix(1.,.42,smoothstep(reach-.004,reach+.004,UV.y));
		shine=exp(-abs(UV.y-reach)*90.)+.35*exp(-abs(UV.y-reach)*18.);
	}
	ALBEDO=color*.86*(1.-held);
	EMISSION=color*held+vec3(.75,.95,.80)*shine*.8+color*glow*.12;
	ROUGHNESS=.95;
}
