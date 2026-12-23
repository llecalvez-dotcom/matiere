// Outils partagés par les corps célestes : assemblage, lumière et bruit 3D.
uniform float assembly_reveal = 1.;
uniform float assembly_center = 0.;
uniform bool orbital_lighting = false;
uniform vec3 orbital_light = vec3(-.72,.6,.54);
uniform int quality = 0; // 0 ciel, 1 laboratoire, 2 exploration rapprochée
uniform float seed = 0.;
uniform float lift = 0.; // vue rapprochée : la face nuit garde un peu de clarté
uniform float glow = 0.; // chaleur résiduelle de fabrication
// Direction de l'étoile dominante vue de l'Arche, commune à tout le ciel.
global uniform vec3 celestial_sun;
global uniform vec3 celestial_sun_color;
// Famille recherchée par le joueur : les autres s'estompent. -1 : aucune.
global uniform float celestial_focus;
uniform float family = -1.;
float attention(){
	return (celestial_focus<-.5 || family<-.5 || abs(family-celestial_focus)<.5)?1.:.13;
}

float hash1(vec3 p){
	p=fract(p*.1031);
	p+=dot(p,p.zyx+31.32);
	return fract((p.x+p.y)*p.z);
}
vec3 hash3(vec3 p){
	p=fract(p*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yxz+33.33);
	return fract((p.xxy+p.yxx)*p.zyx);
}
float vnoise(vec3 x){
	vec3 i=floor(x),f=fract(x);
	f=f*f*f*(f*(f*6.-15.)+10.);
	return mix(mix(mix(hash1(i),hash1(i+vec3(1,0,0)),f.x),mix(hash1(i+vec3(0,1,0)),hash1(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash1(i+vec3(0,0,1)),hash1(i+vec3(1,0,1)),f.x),mix(hash1(i+vec3(0,1,1)),hash1(i+vec3(1,1,1)),f.x),f.y),f.z);
}
// Chaque octave est tournée : le quadrillage du bruit ne s'aligne jamais.
const mat3 TURN=mat3(vec3(0.,1.6,1.2),vec3(-1.6,.72,-.96),vec3(-1.2,-.96,1.28));
float fbm(vec3 p,int octaves){
	p=TURN*p*.5;
	float amplitude=.5,sum=0.,total=0.;
	for(int i=0;i<octaves;i++){
		sum+=amplitude*vnoise(p);
		total+=amplitude;
		p=TURN*p*1.015+vec3(17.1,3.7,9.2);
		amplitude*=.5;
	}
	return sum/total;
}
float ridged(vec3 p,int octaves){
	p=TURN*p*.5;
	float amplitude=.5,sum=0.,total=0.;
	for(int i=0;i<octaves;i++){
		float n=1.-abs(vnoise(p)*2.-1.);
		sum+=amplitude*n*n;
		total+=amplitude;
		p=TURN*p*1.035+vec3(5.3,11.7,2.9);
		amplitude*=.5;
	}
	return sum/total;
}
// Cuvettes à bourrelet, réparties dans des cellules traversées par la surface.
float craters(vec3 p,float density){
	vec3 base=floor(p-.5);
	float h=0.;
	for(int i=0;i<8;i++){
		vec3 cell=base+vec3(float(i&1),float((i>>1)&1),float((i>>2)&1));
		vec3 r=hash3(cell);
		if(hash1(cell+7.7)>density) continue;
		float radius=mix(.13,.46,r.x*r.x);
		float d=length(p-(cell+.5+(r-.5)*.5))/radius;
		if(d>1.6) continue;
		float bowl=(d<1.)?(d*d*d*d-1.)*.42:0.;
		h+=radius*(bowl+.26*exp(-pow((d-1.02)*4.6,2.)));
	}
	return h;
}
// Blocs arrondis de tailles variées, à demi enfouis dans la surface.
float boulders(vec3 p,float density){
	p=TURN*p*.5;
	vec3 base=floor(p-.5);
	float h=0.;
	for(int i=0;i<8;i++){
		vec3 cell=base+vec3(float(i&1),float((i>>1)&1),float((i>>2)&1));
		if(hash1(cell+3.1)>density) continue;
		vec3 r=hash3(cell);
		float radius=mix(.12,.44,r.y*r.y);
		vec3 d=(p-(cell+.5+(r-.5)*.5))/radius;
		d*=1.+.35*(r.zxy-.5);
		h=max(h,radius*sqrt(max(0.,1.-dot(d,d))));
	}
	return h;
}
bool assembly_cut(float world_y,out float edge_glow){
	float edge=world_y-assembly_center-mix(-.44,.44,assembly_reveal);
	edge_glow=assembly_reveal<.999?exp(-abs(edge)*88.):0.;
	return assembly_reveal<.999 && edge>0.;
}
vec3 key_light(mat4 inverse_view,vec3 toward_viewer){
	if(orbital_lighting) return normalize(orbital_light);
	if(quality==1) return normalize((inverse_view*vec4(-.62,.58,.62,0.)).xyz);
	if(quality==2) return normalize(vec3(-.74,.40,.62));
	// Léger rappel vers l'observateur : aucun corps ne reste entièrement à contre-jour.
	return normalize(celestial_sun+toward_viewer*.55);
}
vec3 key_color(){
	return (quality==0 && !orbital_lighting)?celestial_sun_color:vec3(1.,.97,.92);
}
// Remontée de la face nuit : le relief reste lisible sans aplatir le terminateur.
float fill_light(){ return (quality==1?.16:quality==2?.07:.11)+lift; }
vec3 incandescence(float heat){
	return mix(vec3(.55,.03,.004),vec3(1.,.42,.06),smoothstep(.2,.75,heat))*heat+vec3(1.,.85,.55)*smoothstep(.7,1.2,heat);
}
