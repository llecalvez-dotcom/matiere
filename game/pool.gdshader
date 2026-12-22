shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Bain de matière au fond de la fonderie.
uniform float phase = 0.;
uniform float energy = .3;
uniform vec3 tint : source_color = vec3(1.,.48,.14);
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	if(r>1.) discard;
	float a=atan(p.y,p.x)+phase*.32+(1.-r)*4.2;
	float arms=.5+.5*sin(a*3.+sin(r*9.-phase*1.3)*1.1);
	float veins=.5+.5*sin(a*7.-r*17.+phase*.9);
	float heat=smoothstep(.12,1.,arms*.62+veins*.30+(1.-r)*.42);
	vec3 cold=vec3(.085,.105,.112);
	vec3 hot=mix(tint*.55,tint*1.35+vec3(.16,.13,.05),heat*heat);
	float glow=energy*(.55+.45*heat);
	ALBEDO=mix(cold,hot,clamp(glow,0.,1.))*(1.-.55*smoothstep(.90,1.,r));
}
