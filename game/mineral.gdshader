shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float assembly_reveal = 1.;
uniform float assembly_center = 0.;
uniform sampler2D regolith : repeat_enable, filter_linear_mipmap;
uniform float seed_shift;
uniform bool studio = false;
uniform bool close_detail = false;
uniform bool orbital_lighting=false;
uniform vec3 orbital_light=vec3(-.84,.71,.34);
uniform vec3 tint : source_color;
varying vec3 local;
varying vec3 norm;
varying vec3 pos;
void vertex() {
	local=VERTEX;
	norm=NORMAL;
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float grain(vec3 v,vec3 w){
	return dot(w,vec3(texture(regolith,v.yz).r,texture(regolith,v.zx).r,texture(regolith,v.xy).r));
}
void fragment() {
	float reveal_edge = pos.y - assembly_center - mix(-.44,.44,assembly_reveal);
	if(assembly_reveal<.999 && reveal_edge>0.) discard;
	vec3 w=pow(abs(norm),vec3(4.));
	w/=dot(w,vec3(1.));
	vec3 u=local+seed_shift;
	float dust=grain(u*.76,w);
	float grit=grain(u*3.9,w);
	float strata=abs(dust-.46);
	float micro=grain(u*28.0,w);
	float pores=grain(u*94.0,w);
	float height=dust*.032+grit*.005-strata*.024;
	if(close_detail) height=height*.24+micro*.0008+pores*.00025;
	vec3 dx=dFdx(pos), dy=dFdy(pos);
	vec3 n=normalize(cross(dx,dy));
	if(dot(n,CAMERA_POSITION_WORLD-pos)<0.) n=-n;
	vec3 tx=cross(dy,n),ty=cross(n,dx);
	vec3 bump=(dFdx(height)*tx+dFdy(height)*ty)/max(abs(dot(dx,tx)),.000000001);
	n=normalize(n-clamp(bump,vec3(-1),vec3(1)));
	vec3 l=normalize(orbital_lighting?orbital_light:vec3(-.84,.71,.34));
	float diffuse=max(dot(n,l),0.);
	float scatter=pow(max(0.,dot(n,normalize(vec3(.8,-.4,-.54)))),2.);
	float grain_value=clamp(.65+1.48*(dust-.45)+.89*(grit-.45),.09,1.3);
	if(close_detail) grain_value*=.78+.30*micro+.21*pores;
	vec3 lighting=vec3(.043,.055,.077)+diffuse*vec3(1.46,1.38,1.23)+scatter*vec3(.28,.44,.62);
	if(orbital_lighting) lighting+=vec3(.16,.18,.20);
	if(studio && !orbital_lighting){
		float facing=max(dot(n,normalize(CAMERA_POSITION_WORLD-pos)),0.);
		lighting=vec3(.27,.29,.31)+facing*vec3(.85,.89,.92)+diffuse*.45;
	}
	ALBEDO=tint*grain_value*lighting;
	if(assembly_reveal<.999) ALBEDO += vec3(.10,.34,.36)*exp(-abs(reveal_edge)*88.);
}
