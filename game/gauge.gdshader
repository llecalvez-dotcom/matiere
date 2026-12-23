shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Rang en segments et progression en filet, communs à toutes les machines.
// Le fond reste transparent : l'écran du pupitre se voit d'un seul tenant.
uniform int count = 18;
uniform int group = 6;
uniform float filled = 0.;
uniform float progress = 0.;
uniform float ready = 0.;
uniform float phase = 0.;
uniform float aspect = 12.;
uniform vec3 paper : source_color = vec3(.082,.106,.094);
uniform vec3 lit : source_color = vec3(.706,.812,.725);
uniform vec3 hot : source_color = vec3(.918,.706,.549);
float plate(vec2 p,vec2 half_size,float r){
	vec2 q=abs(p)-half_size+r;
	return length(max(q,0.))+min(max(q.x,q.y),0.)-r;
}
void fragment(){
	vec2 p=vec2(UV.x*aspect,1.-UV.y);
	float gaps=floor((float(count)-1.)/float(group));
	float wide=(aspect-gaps*.35)/float(count);
	vec3 color=paper;
	float cover=0.;
	float soft=fwidth(p.y)*.8+.001;
	for(int i=0;i<count;i++){
		float x=(float(i)+.5)*wide+floor(float(i)/float(group))*.35;
		if(abs(p.x-x)>wide) continue;
		float d=plate(p-vec2(x,.70),vec2(min(wide*.36,.55),.115),.115);
		vec3 tone=mix(paper,vec3(1.),.17);
		if(float(i)<filled) tone=lit;
		else if(float(i)<filled+1.&&ready>.5) tone=mix(tone,hot,.55+.45*sin(phase*4.));
		float inside=smoothstep(soft,-soft,d);
		color=mix(color,tone,step(.001,inside));
		cover=max(cover,inside);
	}
	float bar=plate(p-vec2(aspect*.5,.16),vec2(aspect*.5-.02,.055),.055);
	vec3 tone=p.x<aspect*progress?vec3(.94,.95,.92):mix(paper,vec3(1.),.13);
	float inside=smoothstep(soft,-soft,bar);
	ALBEDO=mix(color,tone,step(.001,inside));
	ALPHA=max(cover,inside);
}
