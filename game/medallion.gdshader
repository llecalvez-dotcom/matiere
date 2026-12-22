shader_type canvas_item;
// Hublot rond : portrait d'une famille, jonc de laiton et couronne de progression.
uniform float lit = 1.;
uniform float arc = 0.;
uniform vec4 arc_color : source_color = vec4(.45,.86,.83,1.);
uniform vec4 rim : source_color = vec4(.85,.69,.42,1.);

void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float px=max(fwidth(r),.004);
	// Quatre lectures par pixel : l'image reste nette en petite taille.
	vec2 at=p*.53+.5;
	vec2 dx=dFdx(at)*.25,dy=dFdy(at)*.25;
	vec3 c=(texture(TEXTURE,at+dx+dy).rgb+texture(TEXTURE,at-dx+dy).rgb+texture(TEXTURE,at+dx-dy).rgb+texture(TEXTURE,at-dx-dy).rgb)*.25;
	float grey=dot(c,vec3(.30,.59,.11));
	c=mix(vec3(.045,.065,.075)+grey*vec3(.16,.20,.22),c,lit);
	c+=vec3(.05,.07,.08)*smoothstep(.45,.86,r)*(.6-.4*p.y);
	float inside=1.-smoothstep(.86-px,.86,r);
	float ring=smoothstep(.885-px,.885,r)*(1.-smoothstep(.985-px,.985,r));
	float turn=fract(atan(p.x,-p.y)/6.2831853+1.);
	float done=arc>.0005?1.-smoothstep(arc-px*.3,arc+px*.3,turn):0.;
	vec3 edge=mix(rim.rgb*(arc>.0005?.42:.80+.28*(-p.y)),arc_color.rgb,done);
	COLOR=vec4(mix(c,edge,ring),max(inside,ring))*vec4(1.,1.,1.,COLOR.a);
	if(inside<=0.) COLOR.rgb=edge;
}
