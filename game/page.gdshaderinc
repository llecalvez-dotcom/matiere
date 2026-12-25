#include "parchment.gdshaderinc"
// Une page de parchemin. La même forme sert aux pages posées et aux feuilles qui tournent :
// turn vaut 0 à droite, 1 à gauche. Une feuille qui arrive EST la page posée, sans raccord.
uniform sampler2D ink : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool printed = false;
uniform bool back = false;      // Verso : la page de gauche, une fois la feuille tournée.
uniform vec4 clear = vec4(0.);  // Portrait d'un astre (x, y, largeur, hauteur) : couleurs intactes.
uniform float seed = 1.;
uniform float worn = 0.;
uniform float turn = 0.;
uniform float lift = 0.;        // Rang parmi les feuilles superposées.
uniform vec3 eye = vec3(0.,3.4,1.06); // Place de l'œil, dans le repère du livre.
uniform float tilt = .145;
uniform float thick_left = .115;
uniform float thick_right = .150;
uniform float assembly_reveal = 1.;
uniform float assembly_center = 0.;
varying vec2 place;
varying float aloft; // 0 posée, 1 en plein vol.
varying vec3 world;
#ifdef PURE
varying float pure;
varying vec3 shown;       // Couleur du portrait, telle qu'elle est dans le fichier.
const float OWN=.62;      // Part de lumière qui ne dépend d'aucune lampe.
// Le moteur ajoute la lampe après conversion pour l'écran : sa part se prépare à l'envers.
vec3 from_screen(vec3 c){ return pow((c+.055)/1.055,vec3(2.4)); }
#endif
const int STEPS=26;

// Pente d'une page posée, du pli (0) au bord (1). La hauteur elle-même est dans tome.gd.
float slope(float u,float tall){ return tall*10.08*exp(-12.*u)+.0816*cos(PI*u); }
// Avancée de chaque point : la main tire le bord libre, qui part devant et se pose en dernier.
float reach(float s,float t){ return t+.24*sin(TAU*pow(t,1.25))*(s-.5); }
float angle(float s,float t){
	float right=tilt+atan(slope(s,thick_right));
	float left=PI-tilt-atan(slope(s,thick_left));
	return mix(right,left,reach(s,t));
}
vec2 profile(float u,float t){
	vec2 at=mix(vec2(-thick_right,0.)*sin(tilt)+vec2(0.,thick_right)*cos(tilt),vec2(thick_left,0.)*sin(tilt)+vec2(0.,thick_left)*cos(tilt),t)*.16;
	for(int i=0;i<STEPS;i++){
		float s=(float(i)+.5)/float(STEPS)*u;
		float a=angle(s,t);
		float right=slope(s,thick_right),left=slope(s,thick_left);
		at+=vec2(cos(a),sin(a))*sqrt(1.+mix(right*right,left*left,t))*u/float(STEPS);
	}
	return at;
}
// Le coin du bas part un peu avant celui du haut.
float led(float v){ return clamp(turn+(v-.5)*.085*sin(PI*turn),0.,1.); }
void vertex(){
	place=UV2;
	float u=UV2.x,v=UV2.y,t=led(v);
	vec2 at=profile(u,t);
	float a=angle(u,t);
	vec2 up=vec2(-sin(a),cos(a));
	vec3 along=vec3(cos(a),sin(a),0.);
	vec3 across=vec3((profile(u,led(v+.02))-profile(u,led(v-.02)))/.04,1.3125);
	// La peau n'est jamais tout à fait plate ; ses creux restent en place quand la feuille se retourne.
	float side=cos(PI*t);
	aloft=sin(PI*t);
	float w=.0045*sin(v*9.+u*3.)*u*u+.0030*sin(v*21.-u*6.)*u;
	float wu=.0045*(3.*cos(v*9.+u*3.)*u*u+2.*u*sin(v*9.+u*3.))+.0030*(sin(v*21.-u*6.)-6.*u*cos(v*21.-u*6.));
	float wv=.0405*cos(v*9.+u*3.)*u*u+.063*cos(v*21.-u*6.)*u;
	along+=vec3(up*wu*side,0.);
	across+=vec3(up*wv*side,0.);
	at+=up*w*side;
	VERTEX=vec3(at,VERTEX.z);
	NORMAL=normalize(cross(across,along))*(back?-1.:1.);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// Passer devant sans bouger à l'écran : la feuille avance d'un rien vers l'œil.
	VERTEX=mix(VERTEX,eye,lift);
}
void fragment(){
	if(assembly_reveal<.999&&world.y-assembly_center>mix(-.44,.44,assembly_reveal)) discard;
	float rim=min(1.-place.x,min(place.y,1.-place.y)*1.3125);
	if(rim<.0045*cloud(place*vec2(26.,34.)+seed)) discard;
	vec3 color=parchment(vec2(place.x,place.y*1.3125),seed,rim);
	float skin=1.;
	if(printed){
		vec4 text=texture(ink,UV);
		vec2 q=(UV-clear.xy)/max(clear.zw,vec2(.0001));
		bool picture=clear.z>0.&&q.x>=0.&&q.x<=1.&&q.y>=0.&&q.y<=1.;
		if(picture){
			color=text.rgb;
			skin=0.;
		}else{
			// L'encre boit dans la peau : elle suit un peu ses fibres.
			float bite=.93+.11*noise(place*vec2(150.,197.)+seed);
			float a=clamp(text.a*bite,0.,1.);
			color=color*(1.-a)+text.rgb*bite*mix(vec3(1.),color*1.15,.20);
		}
	}
	if(skin>.5){
		// La page plonge dans le pli.
		color*=mix(.30,1.,smoothstep(-.015,.115,place.x));
		color*=mix(1.,.80,worn);
	}
	ALBEDO=color;
	ROUGHNESS=mix(1.,.88,skin);
	SPECULAR=.18*skin;
#ifdef PURE
	// À la lecture, un portrait échappe à la lampe : posé, il montre exactement ses couleurs.
	pure=1.-skin;
	if(skin<.5){
		AO=0.;
		ALBEDO=vec3(1.);
		shown=color;
		EMISSION=shown*OWN*mix(1.,.62+.38*abs(dot(NORMAL,VIEW)),aloft);
	}
#endif
}
#ifdef PURE
void light(){
	float facing=clamp(dot(NORMAL,LIGHT),0.,1.);
	if(pure<.5) DIFFUSE_LIGHT+=facing*ATTENUATION*LIGHT_COLOR/PI;
	// Seule l'ombre d'une feuille qui passe peut encore l'assombrir.
	else if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT+=from_screen(shown*(1.-OWN)*mix(1.,facing,aloft))*ATTENUATION;
}
#endif
