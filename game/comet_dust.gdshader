shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

void fragment(){
	float length_fade=pow(clamp(1.-UV.y,0.,1.),1.8);
	float strands=.65+.35*sin(UV.x*62.8+UV.y*5.);
	ALBEDO=vec3(.63,.78,.85);
	ALPHA=length_fade*strands*.14;
}
