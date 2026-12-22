shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
// Front d'une onde gravitationnelle qui traverse le ciel. Couleur imagée : une
// vraie onde ne brille pas, elle étire l'espace d'une fraction de proton.
uniform float front = 0.;
uniform float power = 1.;
varying vec3 ray;
void vertex(){ ray=VERTEX; }
void fragment(){
	float angle=acos(clamp(normalize(ray).z,-1.,1.))/PI;
	float light=0.;
	for(int i=0;i<4;i++){
		float d=angle-front+float(i)*.055;
		light+=exp(-pow(d/(.006+.004*float(i)),2.))*(1.-float(i)*.2);
	}
	ALBEDO=vec3(.45,.70,1.)*light*power*.34;
	ALPHA=1.;
}
