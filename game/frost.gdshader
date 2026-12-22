shader_type canvas_item;
// Verre dépoli des panneaux : la scène floutée derrière, une teinte sombre et
// neutre, un liseré de lumière qui s'éteint vers le bas.
uniform sampler2D behind : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 extent = vec2(200.,80.);
uniform float radius = 26.;
uniform vec4 tint : source_color = vec4(.09,.12,.11,.62);
uniform float blur = 4.2;
float rounded(vec2 p,vec2 b,float r){
	vec2 q=abs(p)-b+r;
	return min(max(q.x,q.y),0.)+length(max(q,vec2(0.)))-r;
}
void fragment(){
	vec2 p=(UV-.5)*extent;
	float d=rounded(p,extent*.5-.75,radius);
	float scale=1./(SCREEN_PIXEL_SIZE.x*1440.);
	float lod=blur+log2(max(scale,.5));
	vec2 spread=SCREEN_PIXEL_SIZE*exp2(lod)*.75;
	vec3 c=textureLod(behind,SCREEN_UV,lod).rgb*2.;
	for(int i=0;i<8;i++){
		float a=float(i)*.7853982+.3;
		c+=textureLod(behind,SCREEN_UV+vec2(cos(a),sin(a))*spread*(i%2==0?1.:1.9),lod).rgb;
	}
	c*=.1;
	// Les zones très claires sont retenues : le texte blanc reste lisible partout.
	float light=dot(c,vec3(.30,.59,.11));
	c=mix(vec3(light),c,1.12)/(1.+1.05*light);
	c=mix(c,tint.rgb,tint.a);
	c+=vec3(.040,.044,.041)*smoothstep(1.,0.,UV.y);
	float edge=fwidth(d);
	float rim=1.-smoothstep(.35,.35+edge*1.2,abs(d+.6));
	float glow=.14+.46*pow(clamp(1.-UV.y-.35*UV.x,0.,1.),1.6)+.16*pow(clamp(UV.x+UV.y-1.,0.,1.),2.);
	c=mix(c,vec3(1.),rim*glow);
	COLOR=vec4(c,COLOR.a*(1.-smoothstep(-edge*.5,edge*.5,d)));
}
