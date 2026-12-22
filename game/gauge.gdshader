shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Rang en segments et progression en filet, communs à toutes les machines.
uniform int count = 18;
uniform int group = 6;
uniform float filled = 0.;
uniform float progress = 0.;
uniform float ready = 0.;
uniform float phase = 0.;
uniform float aspect = 12.;
uniform vec3 paper : source_color = vec3(.0431,.0824,.0941);
uniform vec3 lit : source_color = vec3(.36,.86,.84);
uniform vec3 hot : source_color = vec3(1.,.60,.22);
float plate(vec2 p,vec2 half_size,float r){
	vec2 q=abs(p)-half_size+r;
	return length(max(q,0.))+min(max(q.x,q.y),0.)-r;
}
void fragment(){
	vec2 p=vec2(UV.x*aspect,1.-UV.y);
	float gaps=floor((float(count)-1.)/float(group));
	float wide=(aspect-gaps*.35)/float(count);
	vec3 color=paper;
	float soft=fwidth(p.y)*.8+.001;
	for(int i=0;i<count;i++){
		float x=(float(i)+.5)*wide+floor(float(i)/float(group))*.35;
		if(abs(p.x-x)>wide) continue;
		float d=plate(p-vec2(x,.68),vec2(min(wide*.40,.62),.27),.10);
		vec3 tone=mix(paper,vec3(.43,.53,.54),.40);
		if(float(i)<filled) tone=lit;
		else if(float(i)<filled+1.&&ready>.5) tone=mix(tone,hot,.55+.45*sin(phase*4.));
		color=mix(color,tone,smoothstep(soft,-soft,d));
	}
	float bar=plate(p-vec2(aspect*.5,.12),vec2(aspect*.5-.02,.075),.07);
	vec3 tone=p.x<aspect*progress?mix(hot,vec3(1.,.72,.36),.35*exp(-pow((fract(p.x/aspect-phase*.22)-.5)/.08,2.))):mix(paper,vec3(.43,.53,.54),.26);
	color=mix(color,tone,smoothstep(soft,-soft,bar));
	ALBEDO=color;
}
