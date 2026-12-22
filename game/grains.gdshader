shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Microbilles de matière en circulation dans les machines, animées par le GPU.
uniform int flow = 0; // 0 colonne, 1 nuage orbital, 2 tourbillon de cuve
uniform float radius = .25;
uniform float low = -.5;
uniform float high = .5;
uniform float fill = 1.;
uniform float phase = 0.;
uniform float energy = 1.;
uniform float gather = 0.; // impulsion d'un clic
uniform vec3 tint : source_color = vec3(.71,.81,.73);
uniform vec3 tint2 : source_color = vec3(.97,.98,.94);
varying flat vec3 shade;
varying flat float seen;
float hash(float n){ return fract(sin(n*12.9898+78.233)*43758.5453); }
void vertex(){
	float id=float(INSTANCE_ID);
	float a=hash(id+.5),b=hash(id*1.31+7.),c=hash(id*.73+19.);
	vec3 p;
	seen=1.;
	if(flow==0){
		float h=fract(a+phase*(.045+.05*b));
		float turn=b*6.2831853+h*8.+phase*.55;
		float r=radius*sqrt(.04+.80*c)*(.62+.34*sin(h*3.14159));
		p=vec3(cos(turn)*r,mix(low,mix(low,high,fill),h),sin(turn)*r);
		seen=smoothstep(0.,.06,h)*(1.-smoothstep(.93,1.,h))*smoothstep(0.,.05,fill);
	}else if(flow==1){
		vec3 axis=normalize(vec3(a-.5,b-.5+.35,c-.5)+vec3(.001));
		vec3 u=normalize(cross(axis,vec3(.31,.17,.94)));
		vec3 v=cross(axis,u);
		float r=radius*(.34+.58*sqrt(hash(id*2.7)))*(1.-.52*gather);
		float turn=hash(id*3.3)*6.2831853+phase*(.30+.22*radius/r);
		p=(u*cos(turn)+v*sin(turn))*r;
		seen=step(a,fill);
	}else{
		float h=fract(a+phase*(.05+.07*b));
		float turn=b*6.2831853+phase*(.5+.5*c)+h*4.;
		float r=radius*mix(.98,.12,h*h);
		p=vec3(cos(turn)*r,mix(low,high,pow(h,3.)*energy),sin(turn)*r);
		seen=smoothstep(0.,.1,h)*(1.-smoothstep(.75,1.,h));
	}
	shade=mix(tint,tint2,c*c)*(.62+.55*energy+.9*gather);
	vec4 center=MODELVIEW_MATRIX*vec4(p,1.);
	center.xy+=VERTEX.xy*(.0026+.0044*pow(b,3.))*sqrt(seen)*(1.+.5*gather);
	POSITION=PROJECTION_MATRIX*center;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float rr=dot(p,p);
	if(rr>1.||seen<.02) discard;
	ALBEDO=shade*(1.12-.62*rr)+vec3(.35)*pow(max(0.,1.-length(p-vec2(-.3,-.3))),4.);
}
