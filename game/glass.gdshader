shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;
// Verre optique traité antireflet : rien ne s'affiche quand on regarde à travers.
// Le reflet du plafond et du sol n'apparaît qu'en regard rasant, et il glisse sur
// le galbe des vitres. Le mélange additif n'assombrit jamais l'espace.
uniform float room = 3.; // rayon du pôle, ou demi-largeur du corridor
varying vec3 local;
varying vec3 local_normal;
varying vec3 eye;
void vertex(){
	local=VERTEX;
	local_normal=NORMAL;
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}
vec3 surroundings(vec3 p,vec3 r){
	if(abs(r.y)<.02) return vec3(.0);
	float plane=r.y>0.?1.68:-1.50;
	float t=(plane-p.y)/r.y;
	vec3 hit=p+r*t;
	float far=exp(-t*.16);
	if(room<2.){
		float inside=1.-smoothstep(room*.85,room*1.05,abs(hit.z));
		float strip=exp(-pow((abs(hit.z)-.60)/.07,2.))*(1.-smoothstep(.60,.70,abs(hit.x)));
		return (r.y>0.?vec3(.34,.37,.37)*inside+vec3(.82,.97,.95)*strip:vec3(.30,.32,.32)*inside)*far;
	}
	float d=length(hit.xz);
	float inside=1.-smoothstep(room*.96,room*1.06,d);
	if(r.y<0.) return vec3(.36,.38,.38)*inside*far;
	float ring=exp(-pow((d-2.75)/.075,2.))+.6*exp(-pow((d-.96)/.05,2.));
	return (vec3(.30,.33,.33)*inside+vec3(.82,.98,.96)*ring)*far;
}
void fragment(){
	vec3 v=normalize(eye-local);
	vec3 n=normalize(local_normal);
	if(dot(n,v)<0.) n=-n;
	float facing=clamp(dot(n,v),0.,1.);
	float fresnel=pow(1.-facing,2.7);
	vec3 light=surroundings(local,reflect(-v,n))*fresnel*1.9;
	light+=vec3(.10,.17,.18)*fresnel*.8;
	// Lueurs courbes sur les épaules de chaque panneau : elles trahissent le galbe
	// de côté et s'éteignent dès que la vitre est face au regard.
	float aside=smoothstep(.030,.17,1.-facing);
	float across=pow(max(0.,sin(PI*UV.x)),.55);
	float upright=pow(max(0.,sin(PI*UV.y)),1.5);
	float streak=exp(-pow((UV.y-.905)/.010,2.))+.35*exp(-pow((UV.y-.865)/.022,2.))+.40*exp(-pow((UV.y-.085)/.012,2.));
	light+=vec3(.52,.66,.66)*streak*across*aside*.95;
	float bend=.045+.030*upright;
	float flank=exp(-pow((UV.x-bend)/.0055,2.))+.45*exp(-pow((UV.x-bend-.020)/.010,2.))+.6*exp(-pow((1.-UV.x-bend)/.007,2.));
	light+=vec3(.50,.66,.68)*flank*upright*aside*.85;
	light+=vec3(.042,.072,.078)*aside*(.35+.65*UV.y);
	// Tranche du verre : un filet turquoise contre la feuillure, jamais au milieu.
	vec2 border=min(UV,1.-UV);
	light+=vec3(.20,.46,.46)*(1.-smoothstep(.0,.020,border.y))*(.16+.8*fresnel);
	light+=vec3(.30,.55,.55)*(1.-smoothstep(.0,.0045,border.x))*fresnel*1.4;
	ALBEDO=light;
	ALPHA=1.;
}
