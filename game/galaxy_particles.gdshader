shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform bool dust=false;
uniform float rotation_rate=.09;
uniform float particle_gain=1.;
varying vec3 particle_color;
varying float particle_energy;
void vertex(){
	float radial=UV.x;
	float seed=UV.y;
	float angle=TIME*rotation_rate; // Même vitesse que le disque : les étoiles restent dans les bras.
	vec3 p=VERTEX;
	float c=cos(angle),s=sin(angle);
	VERTEX.x=p.x*c-p.z*s;
	VERTEX.z=p.x*s+p.z*c;
	VERTEX.y+=sin(TIME*.5+seed*6.283)*.0015*(.25+radial);
	float depth=max(.12,-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).z);
	float core=1.-smoothstep(.02,.33,radial);
	float twinkle=.82+.18*sin(TIME*(1.7+seed*2.8)+seed*31.);
	particle_color=COLOR.rgb;
	particle_energy=COLOR.a*twinkle*(.38+.65*smoothstep(.02,.43,radial))*particle_gain;
	if(dust){
		POINT_SIZE=clamp((15.+28.*seed)/(depth+.35),2.,37.);
		particle_energy*=.29;
	}else{
		POINT_SIZE=clamp((1.3+2.6*pow(seed,12.)+core*.35)/(depth*.53+.4),.8,5.6);
	}
}
void fragment(){
	vec2 p=(POINT_COORD-.5)*2.;
	float r=dot(p,p);
	if(r>1.) discard;
	float shape=exp(-r*(dust?4.8:12.));
	shape+=exp(-r*3.2)*(dust?.24:.12);
	ALBEDO=particle_color;
	ALPHA=clamp(shape*particle_energy,0.,1.);
}
