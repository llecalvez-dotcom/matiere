shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// Ombre douce d'une feuille : nette quand elle touche le bureau, large quand on la porte.
uniform float height = 0.;
uniform vec2 extent = vec2(.21,.273);
void fragment(){
	vec2 p=abs((UV-.5)*extent*1.6);
	float blur=.004+height*.30;
	vec2 d=p-extent*.5;
	float away=length(max(d,0.))+min(max(d.x,d.y),0.);
	ALBEDO=vec3(.10,.06,.03);
	ALPHA=(1.-smoothstep(-blur,blur,away))*.42*exp(-height*7.);
}
