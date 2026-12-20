shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float assembly_reveal = 1.;
uniform float assembly_center = 0.;
uniform sampler2D image : source_color,filter_linear_mipmap;
uniform sampler2D noise_map : repeat_enable,filter_linear_mipmap;
uniform int kind = 16;
varying float assembly_world_y;
void vertex(){assembly_world_y=(MODEL_MATRIX*vec4(VERTEX,1.)).y;}
void fragment() {
	float reveal_edge = assembly_world_y - assembly_center - mix(-.44,.44,assembly_reveal);
	if(assembly_reveal<.999 && reveal_edge>0.) discard;
	vec2 p = (UV-.5)*2.;
	float radius = length(p);
	float edge = 1.-smoothstep(.66,1.,radius);
	if(kind==14) {
		float turbulence=texture(noise_map,UV*3.).r;
		float ring=exp(-pow((radius-.45+.19*turbulence)*8.,2.));
		float core=exp(-radius*radius*70.);
		ALBEDO=mix(vec3(.18,.61,.87),vec3(.69,.33,.2),smoothstep(.29,.83,turbulence))*ring+vec3(core);
		ALPHA=clamp(ring*edge+core,0.,1.);
	} else {
		// Distant rendering uses the real galaxy image with a subtle, accelerated
		// differential rotation and a low-frequency dust layer.
		float angle=TIME*.012/(.65+radius*.45);
		float c=cos(angle),s=sin(angle);
		vec2 rotated=mat2(vec2(c,s),vec2(-s,c))*p;
		vec2 coords=rotated*.5+.5;
		vec3 photo=texture(image,clamp(coords,vec2(0.),vec2(1.))).rgb;
		float intensity=max(max(photo.r,photo.g),photo.b);
		float dust=texture(noise_map,coords*7.+vec2(TIME*.002,0.)).r;
		vec3 halo=mix(vec3(.11,.20,.43),vec3(.39,.20,.34),dust);
		ALBEDO=photo*(.88+.20*dust)+halo*intensity*edge*.10;
		ALPHA=edge*smoothstep(.018,.15,intensity);
	}
	if(assembly_reveal<.999) ALBEDO += vec3(.10,.34,.36)*exp(-abs(reveal_edge)*88.);
}
