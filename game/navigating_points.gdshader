shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 ship_offset=vec3(0.);
uniform float ship_heading=0.;
varying vec3 tint;
float depth_for(float physical_distance){
	return physical_distance<=30.?physical_distance:30.+log(physical_distance/30.)/log(10.)*3.5;
}
void vertex(){
	// The instance transform encodes its original projected center. Recover
	// physical distance, subtract the ship origin, and project again.
	vec3 anchor=MODEL_MATRIX[3].xyz;
	float old_depth=max(.001,length(anchor));
	float physical=old_depth<=30.?old_depth:30.*pow(10.,(old_depth-30.)/3.5);
	vec3 center=anchor;
	float scale_ratio=1.;
	if(physical<=100000.){
		vec3 relative=anchor/old_depth*physical-ship_offset;
		float distance=max(.25,length(relative));
		float depth=depth_for(distance);
		center=relative/distance*depth;
		scale_ratio=(depth/distance)/(old_depth/physical);
	}
	float c=cos(ship_heading),s=sin(ship_heading);
	center=vec3(center.x*c-center.z*s,center.y,center.x*s+center.z*c);
	vec3 offset=(MODEL_MATRIX*vec4(VERTEX,0.)).xyz*scale_ratio;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(center+offset,1.);
	tint=COLOR.rgb;
}
void fragment(){ALBEDO=tint;}
