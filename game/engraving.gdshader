shader_type canvas_item;
// Planche gravée puis coloriée à la main, d'après une image du jeu.
// style 0 : photo ou astre sur fond noir. style 1 : schéma clair sur fond sombre.
uniform int style = 0;
uniform vec2 extent = vec2(620.,320.);
uniform vec4 ink : source_color = vec4(.15,.085,.045,1.);
uniform vec4 paper : source_color = vec4(.93,.86,.69,1.);
float hash(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
// Trait dont l'épaisseur suit l'ombre.
float cut(float at,float dark){
	float d=abs(fract(at)-.5)*2.;
	float w=fwidth(at)*1.6;
	return smoothstep(1.-dark-w,1.-dark+w,d);
}
void fragment(){
	vec4 seen=texture(TEXTURE,UV);
	float light=dot(seen.rgb,vec3(.299,.587,.114));
	vec2 p=UV*extent;
	vec2 wave=p+vec2(noise(p*.03)*5.,noise(p*.035+9.)*5.);
	if(style==1){
		float line=smoothstep(.17,.52,light);
		vec3 tone=seen.rgb/max(light,.06);
		float hue=length(tone-vec3(1.));
		vec3 color=mix(ink.rgb,seen.rgb*vec3(.62,.50,.40),clamp(hue*1.5,0.,.75));
		COLOR=vec4(color,line*(.80+.2*noise(p*.9)));
	}else{
		light=pow(clamp((light-.125)*1.36,0.,1.),.70); // Le fond du cliché se perd dans l'encre.
		float dark=1.-light;
		float strokes=cut(wave.y*.30+noise(p*.02)*.6,clamp(dark*1.06,0.,1.));
		strokes=max(strokes,cut((wave.x*.7+wave.y*.7)*.27,clamp(dark*1.5-.72,0.,1.)));
		// Fond de ciel : presque plein, usé par les tirages.
		strokes=max(strokes,smoothstep(.80,.95,dark)*(.90+.10*noise(p*.5)));
		vec3 tone=seen.rgb/max(dot(seen.rgb,vec3(.299,.587,.114)),.08);
		vec3 wash=paper.rgb*mix(vec3(1.),clamp(tone,0.,1.7),.42)*mix(.66,1.04,light);
		COLOR=vec4(mix(wash,ink.rgb,strokes*.93),1.);
	}
}
