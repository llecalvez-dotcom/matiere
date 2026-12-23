shader_type canvas_item;
render_mode unshaded;
uniform float aspect = 1.636;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float stars(vec2 p, float scale, float seed) {
	vec2 cell=floor(p*scale);
	vec2 local=fract(p*scale);
	float star=hash(cell+seed);
	vec2 center=vec2(hash(cell+8.1+seed),hash(cell+32.6+seed))*.76+.12;
	float glow=exp(-length(local-center)*19.0);
	return glow * step(.88,star) * (.8+.2*sin(TIME*.7+star*73.0));
}
void fragment() {
	vec2 uv=UV;
	vec2 p=vec2((uv.x-.5)*aspect,uv.y-.5);
	vec3 col=mix(vec3(.012,.018,.020),vec3(.038,.054,.054),uv.y);
	float blue=exp(-length((p-vec2(-.52,.47))*vec2(1.05,3.8))*3.4);
	float copper=exp(-length((p-vec2(.55,.53))*vec2(1.1,4.0))*3.3);
	col+=vec3(.10,.17,.13)*blue+vec3(.44,.16,.055)*copper;
	col+=vec3(.6,.81,1.0)*stars(p+vec2(TIME*.0005,0),87.0,12.0);
	col+=vec3(1.0,.76,.53)*stars(p,46.0,83.0)*.7;
	vec2 center=vec2(-.38,1.30);
	float d=length(p-center);
	float arc=exp(-abs(d-.96)*150.0);
	float atmosphere=exp(-abs(d-.96)*28.0);
	vec3 rim=mix(vec3(.52,.68,.58),vec3(1.0,.48,.19),smoothstep(-.65,.18,p.x));
	col+=rim*(arc*.72+atmosphere*.12);
	col=mix(col,vec3(.008,.013,.013),1.-smoothstep(.951,.96,d));
	COLOR=vec4(col,1.0);
}
