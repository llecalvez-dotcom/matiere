shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_opaque;
uniform vec3 ship_offset=vec3(0.);
uniform float ship_heading=0.;
uniform vec3 viewer_offset=vec3(0.);
uniform float motion_time=0.;
uniform float motion_epoch=0.;
uniform float sparkle=0.; // 1 : éclats variés, tant que le ciel se remplit.
global uniform float celestial_focus;
varying vec3 tint;
varying flat float body_kind;
varying flat float seed;

float depth_for(float physical_distance){
	return physical_distance<=30.?physical_distance:30.+log(physical_distance/30.)/log(10.)*3.5;
}
void vertex(){
	// One GPU vertex per unresolved celestial body. Physical coordinates are
	// encoded by the original projected center, avoiding precision loss.
	vec3 anchor=VERTEX;
	float old_depth=max(.001,length(anchor));
	float physical=old_depth<=30.?old_depth:30.*pow(10.,(old_depth-30.)/3.5);
	vec3 center=anchor;
	float scale_ratio=1.;
	float current_distance=physical;
	if(physical<=100000. || (UV.y<=6. && motion_time>0.)){
		vec3 relative=anchor/old_depth*physical-ship_offset;
		if(UV.y<=6.){
			float angle=UV2.x*2.399963+UV.y*.71;
			float speed=UV.y==0.? .10+mod(UV2.x,7.)*.035 : .7+mod(UV2.x,11.)*.25;
			if(UV.y==3.) speed=600.+mod(UV2.x,11.)*110.;
			if(UV.y>=4.) speed=6000.+mod(UV2.x,11.)*3100.;
			vec3 velocity=normalize(vec3(cos(angle),sin(angle*.73)*.35,sin(angle)))*speed;
			relative+=velocity*max(0.,motion_time-max(motion_epoch,UV2.y))*(UV.y==0.?1.:UV.y==1.?30.:UV.y==2.?120.:UV.y==3.?1000.:10000.);
		}
		float distance=max(.25,length(relative));
		if(UV.y<=6.){
			// Même contournement de l'Arche que berth(), dans keepout.gd.
			float berth=(9.6+UV.x*physical/old_depth*6.7)/distance;
			relative/=distance;
			distance*=pow(1.+berth*berth*berth*berth,.25);
			relative*=distance;
		}
		float depth=depth_for(distance);
		current_distance=distance;
		center=relative/distance*depth;
		scale_ratio=(depth/distance)/(old_depth/physical);
	}
	float c=cos(ship_heading),s=sin(ship_heading);
	center=vec3(center.x*c-center.z*s,center.y,center.x*s+center.z*c);
	center+=viewer_offset*(1.-min(1.,length(center)/max(.25,current_distance)));
	vec4 view_center=VIEW_MATRIX*vec4(center,1.);
	POSITION=PROJECTION_MATRIX*view_center;
	float diameter_px=UV.x*scale_ratio*VIEWPORT_SIZE.y*PROJECTION_MATRIX[1][1]/max(.1,-view_center.z);
	POINT_SIZE=clamp(diameter_px,1.,64.);
	tint=COLOR.rgb;
	seed=fract(sin(dot(anchor,vec3(1.37,7.31,13.13)))*43758.5);
	// Couleur de l'étoile selon sa température, tant que l'univers se construit.
	if(sparkle>0. && UV.y>=7. && UV.y<=12.){
		vec3 heat=UV.y<8.?vec3(1.,.40,.22):UV.y<9.?vec3(1.,.66,.40):UV.y<10.?vec3(1.,.93,.78):UV.y<11.?vec3(.62,.76,1.):vec3(.84,.91,1.);
		tint=mix(tint,heat,sparkle);
	}
	if(sparkle>0. && diameter_px<3.){
		// Un point sur vingt ressort ; les autres forment une poussière discrète.
		float flux=pow(fract(seed*7.13),18.);
		tint*=mix(1.,.22+1.5*flux,sparkle);
		POINT_SIZE=max(POINT_SIZE,1.+sparkle*2.6*flux*VIEWPORT_SIZE.y/1000.);
	}
	if(celestial_focus>-.5){
		// Famille recherchée : points plus gros et plus clairs, le reste s'efface.
		if(abs(UV.y-celestial_focus)<.5){
			POINT_SIZE=max(POINT_SIZE,7.);
			tint=mix(tint,vec3(1.),.4);
		}else tint*=.17;
	}
	body_kind=UV.y;
}
void fragment(){
	vec2 p=(POINT_COORD-.5)*2.;
	float r=length(p);
	float angle=atan(p.y,p.x);
	if(body_kind<=3.){
		float outline=.91+.06*sin(angle*5.+seed*21.)+.035*cos(angle*9.+seed*40.);
		if(r>outline) discard;
		float relief=sqrt(max(0.,1.-r*r));
		float lit=max(.12,dot(normalize(vec3(p,relief)),normalize(vec3(-.6,.7,.5))));
		float speck=.78+.22*sin(p.x*39.+p.y*23.+seed*91.)*cos(p.y*37.-seed*31.);
		ALBEDO=tint*(.27+.73*lit)*speck;
	}else{
		if(r>1.) discard;
		float limb=sqrt(max(0.,1.-r*r));
		ALBEDO=tint*(.63+.37*limb);
		if(body_kind>=7.) ALBEDO=tint*mix(.78,1.,limb);
	}
}
