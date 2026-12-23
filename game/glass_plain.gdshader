shader_type canvas_item;
// Panneau des graphismes légers : même forme et même liseré que frost.gdshader,
// sans relire ni flouter la scène placée derrière.
uniform vec2 extent = vec2(200.,80.);
uniform float radius = 26.;
uniform vec4 tint : source_color = vec4(.09,.12,.11,.62);
float rounded(vec2 p,vec2 b,float r){
	vec2 q=abs(p)-b+r;
	return min(max(q.x,q.y),0.)+length(max(q,vec2(0.)))-r;
}
void fragment(){
	float d=rounded((UV-.5)*extent,extent*.5-.75,radius);
	vec3 c=tint.rgb*1.25+vec3(.040,.044,.041)*smoothstep(1.,0.,UV.y);
	float edge=fwidth(d);
	float rim=1.-smoothstep(.35,.35+edge*1.2,abs(d+.6));
	float glow=.14+.46*pow(clamp(1.-UV.y-.35*UV.x,0.,1.),1.6)+.16*pow(clamp(UV.x+UV.y-1.,0.,1.),2.);
	c=mix(c,vec3(1.),rim*glow);
	COLOR=vec4(c,COLOR.a*mix(.86,.97,tint.a)*(1.-smoothstep(-edge*.5,edge*.5,d)));
}
