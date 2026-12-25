shader_type canvas_item;
// Grande image d'une fenêtre : couleurs intactes, seuls les coins sont arrondis.
uniform vec2 extent = vec2(600.,450.);
uniform float radius = 26.;
void fragment(){
	vec2 q=abs(UV-.5)*extent-extent*.5+radius;
	float far=length(max(q,0.))+min(max(q.x,q.y),0.)-radius;
	vec4 c=texture(TEXTURE,UV);
	COLOR=vec4(c.rgb,1.-smoothstep(-fwidth(far),0.,far))*vec4(1.,1.,1.,COLOR.a);
}
