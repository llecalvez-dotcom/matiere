shader_type spatial;
render_mode unshaded, cull_back;
#include "res://celestial_common.gdshaderinc"
uniform vec3 tint : source_color = vec3(.4);
uniform vec3 tint2 : source_color = vec3(.6);
uniform float ice = 0.;
uniform float metal = 0.;
uniform float crater_density = .6;
varying vec3 local;
varying vec3 object_normal;
varying vec3 world;
void vertex(){
	local=VERTEX;
	object_normal=NORMAL;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float relief(vec3 p){
	float h=craters(p*1.7+seed,crater_density)*.085;
	h+=fbm(p*3.1+seed,quality==0?2:4)*.055;
	if(quality>0){
		h+=craters(p*4.7+seed*1.3,crater_density)*.028;
		// Blocs rocheux posés sur le régolithe, comme à la surface de Bennu.
		h+=boulders(p*7.+seed,.55)*.075;
	}
	if(quality==2){
		h+=craters(p*13.+seed,crater_density*.8)*.0085;
		h+=boulders(p*19.+seed,.65)*.026;
		h+=boulders(p*52.+seed,.6)*.008;
		h+=fbm(p*70.+seed,2)*.0016;
	}
	return h;
}
void fragment(){
	float edge_glow;
	if(assembly_cut(world.y,edge_glow)) discard;
	vec3 n=normalize(object_normal);
	float eps=quality==2?.0022:.008;
	float h=relief(local);
	vec3 slope=vec3(relief(local+vec3(eps,0,0)),relief(local+vec3(0,eps,0)),relief(local+vec3(0,0,eps)))-h;
	slope/=eps;
	slope-=dot(slope,n)*n;
	n=normalize(n-slope*1.35);
	vec3 wn=normalize((MODEL_MATRIX*vec4(n,0.)).xyz);
	vec3 smooth_normal=normalize((MODEL_MATRIX*vec4(object_normal,0.)).xyz);
	vec3 l=key_light(INV_VIEW_MATRIX,normalize(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz));
	vec3 v=normalize(CAMERA_POSITION_WORLD-world);
	// Loi proche de Lommel-Seeliger : les surfaces poudreuses s'assombrissent peu au limbe.
	float mu0=max(dot(wn,l),0.),mu=max(dot(wn,v),.05);
	float diffuse=mix(mu0,1.6*mu0/(mu0+mu),.45)*smoothstep(-.12,.12,dot(smooth_normal,l));
	float mottling=fbm(local*2.3+seed+9.,4);
	float dust=fbm(local*11.+seed,quality==0?2:4);
	vec3 albedo=mix(tint,tint2,smoothstep(.34,.66,mottling*.65+dust*.35));
	albedo*=.72+.56*dust;
	if(ice>0.){
		float patches=smoothstep(1.-ice*.62,1.02-ice*.42,fbm(local*2.9-seed,4)+.13*(dust-.5));
		albedo=mix(albedo,vec3(.70,.84,.92),patches*.82);
	}
	vec3 color=albedo*(diffuse*key_color()*1.4+fill_light()*vec3(.72,.86,1.05));
	if(metal>0.) color+=metal*key_color()*pow(max(dot(wn,normalize(l+v)),0.),26.)*.55*tint2;
	float rim=pow(1.-max(dot(smooth_normal,v),0.),3.);
	if(quality==1) color+=rim*vec3(.10,.16,.17);
	if(glow>0.){
		float cracks=ridged(local*3.4+seed,3);
		color=mix(color,incandescence(glow*(.35+1.05*cracks)),clamp(glow*(.35+cracks),0.,1.));
	}
	ALBEDO=(color+vec3(.10,.34,.36)*edge_glow)*attention();
}
