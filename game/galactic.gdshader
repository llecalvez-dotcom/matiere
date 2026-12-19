shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D image : source_color,filter_linear_mipmap;
uniform sampler2D noise_map : repeat_enable,filter_linear_mipmap;
uniform int kind = 16;
void fragment() {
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
		vec3 photo=texture(image,UV).rgb;
		ALBEDO=photo;
		ALPHA=edge*smoothstep(.02,.17,max(max(photo.r,photo.g),photo.b));
	}
}
