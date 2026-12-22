shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float clock = 0.0;
uniform float elapsed = 0.0;
uniform float formation_seconds = 6.5;
uniform float materialization = 0.0;
uniform int surface_count = 22000;
// 0 machines et roches, 1 planète, 2 étoile, 3 trou noir, 4 gaz et galaxies, 5 système
uniform int staging = 0;
uniform float kind_rock = 0.;
uniform vec3 hot : source_color = vec3(1.,.45,.12);

varying flat vec3 bead_color;
varying flat float bead_visibility;
varying flat float bead_energy;

float hash(float n) {
	return fract(sin(n*12.9898+78.233)*43758.5453);
}

void vertex() {
	float id = float(INSTANCE_ID);
	float seed = INSTANCE_CUSTOM.w;
	vec3 target = INSTANCE_CUSTOM.xyz - vec3(.5);
	vec3 surface_normal = normalize(COLOR.rgb*2.-1.+vec3(.0001));
	float order = id / float(surface_count-1);
	float is_flux = step(float(surface_count)-.5,id);
	float drift = hash(id*.71+seed*939.);
	float flight_seconds = .83+seed*.42;
	float start = order*max(.1,formation_seconds-1.30);
	float age = elapsed-start;
	float portion = clamp(age/flight_seconds,0.,1.);

	// Three narrow rotating streams feed the particle cloud from the pedestal.
	float channel = floor(hash(id+31.)*3.);
	float turn = channel*2.0943951+seed*.42+clock*.93+portion*6.2831853;
	float swirl_radius = mix(.34,.14,smoothstep(0.,.48,portion));
	swirl_radius += .075*sin(portion*3.14159265);
	vec3 flow = vec3(cos(turn)*swirl_radius,-.44+.69*portion,sin(turn)*swirl_radius);
	float overall=clamp(elapsed/max(.1,formation_seconds),0.,1.);
	if(staging==1 || staging==5){
		// Disque d'accrétion : la matière spirale à plat avant de rejoindre le globe.
		float a=turn*1.35+drift*6.2831853+clock*.5;
		float reach=mix(.54,.30,portion)*(.78+.30*drift);
		flow=vec3(cos(a)*reach,(drift-.5)*.035,sin(a)*reach);
	}else if(staging==2){
		// Protoétoile : deux cônes de gaz tombent vers le centre.
		float side=step(.5,hash(id*1.37+4.))*2.-1.;
		float a=drift*6.2831853+clock*.8+portion*3.6;
		float height=mix(.50,.05,portion);
		float reach=(.05+height*.72)*(.72+.34*seed);
		flow=vec3(cos(a)*reach,side*height,sin(a)*reach);
	}else if(staging==3){
		float a=drift*6.2831853+clock*1.6+portion*13.;
		float reach=mix(.52,.10,portion*portion)*(.80+.25*seed);
		flow=vec3(cos(a)*reach,sin(a*1.+seed)*.05*reach,sin(a)*reach);
	}else if(staging==4){
		// Le gaz se déploie depuis le centre en ouvrant ses bras.
		float a=atan(target.z,target.x)-(1.-portion)*5.4;
		flow=target*portion*.35+vec3(cos(a),0.,sin(a))*.05*portion;
	}else if(kind_rock>.5){
		// Agglomération : des grappes de grains arrivent de toutes parts.
		float clump=floor(hash(id*.013+2.)*26.);
		vec3 from=normalize(vec3(hash(clump+1.)-.5,hash(clump+7.)-.5,hash(clump+13.)-.5)+vec3(.001));
		flow=from*mix(.66,.30,portion)+(vec3(hash(id+3.),hash(id+5.),hash(id+9.))-.5)*.10;
		flow=mix(flow,flow.zyx*vec3(1.,1.,-1.),.25*sin(clock*.7+clump));
	}
	vec3 tangent = normalize(cross(surface_normal,vec3(.13,1.,.04))+vec3(.0001));
	float approach = smoothstep(.34,.96,portion);
	vec3 position = mix(flow,target,approach);
	if(staging==4) position.xy=mat2(vec2(cos((1.-approach)*2.6),sin((1.-approach)*2.6)),vec2(-sin((1.-approach)*2.6),cos((1.-approach)*2.6)))*position.xy;
	// Un trou noir comprime sa matière avant de se former.
	if(staging==3) position*=mix(1.,.30,smoothstep(.80,1.,overall));
	if(staging==2) position*=mix(1.12,1.,smoothstep(.55,1.,overall))*(1.+.012*sin(clock*7.)*overall);
	float spring = exp(-max(age-flight_seconds,0.)*7.)*sin(max(age-flight_seconds,0.)*22.);
	position += surface_normal*spring*.014;
	float ripple = sin(target.y*28.-clock*4.4+atan(target.z,target.x)*1.6);
	float micro = sin(clock*2.7+seed*42.)*sin(clock*1.1+drift*14.);
	position += (surface_normal*(.0028*ripple+.002*micro)+tangent*.0015*micro)*approach*(1.-materialization);
	float visibility = smoothstep(-.08,.055,age);
	float scan_y = mix(-.44,.44,materialization);
	float merge = smoothstep(-.018,.027,scan_y-target.y);
	float surface_remaining = 1.-merge*step(.0001,materialization);

	// Additional loose grains move through the outer magnetic field continuously.
	if (is_flux>.5) {
		float loop = fract(clock*(.23+drift*.07)+seed);
		float a = channel*2.0943951+loop*11.8+clock*.65+seed*.27;
		float radius = .31+.16*sin(loop*3.14159)-.13*pow(loop,2.)+.012*sin(id);
		position = vec3(cos(a)*radius,mix(-.43,.27,loop),sin(a)*radius);
		position += vec3(cos(clock+id)*.008,0.,sin(clock*.9+id)*.008);
		float packet=.40+.60*pow(.5+.5*sin(loop*19.-clock*4.5),4.);
		visibility = smoothstep(0.,.13,loop)*(1.-smoothstep(.72,1.,loop))*smoothstep(0.,.32,elapsed)*packet;
		surface_remaining = 1.-smoothstep(0.,.74,materialization);
	}

	float stripe = pow(max(0.,1.-abs(sin(target.y*14.-clock*2.4))),12.);
	float spectral = .52+.48*drift;
	vec3 facing = normalize((MODELVIEW_MATRIX*vec4(surface_normal,0.)).xyz);
	float normal_light = max(0.,dot(facing,normalize(vec3(-.66,.72,.44))));
	float silhouette = pow(1.-abs(facing.z),2.1);
	float shade = .18+.55*normal_light+.68*silhouette+.12*spectral;
	shade *= mix(.53,1.,smoothstep(-.30,.20,facing.z));
	bead_color = mix(vec3(.12,.23,.27),vec3(.78,.92,.94),clamp(shade,0.,1.));
	float arrival_flash=exp(-abs(age-flight_seconds)*4.5);
	bead_energy = .37*stripe*approach + .20*(1.-approach) + .13*drift+.31*arrival_flash*visibility;
	if (is_flux>.5) {
		bead_color = mix(vec3(.18,.37,.40),vec3(.53,.82,.84),drift);
		bead_energy *= .8;
	}
	if(staging>0){
		// La matière s'échauffe en se rassemblant.
		float warmth=staging==4?.55+.35*drift:smoothstep(.05,.85,overall*(.55+.6*approach));
		if(staging==5) warmth*=1.-smoothstep(.10,.22,length(target));
		bead_color=mix(bead_color,hot*(.45+.75*shade),warmth*(staging==4?.80:.92));
		bead_energy+=warmth*(staging==2?.95:staging==3?.75:.42);
	}
	bead_visibility = visibility*surface_remaining;
	float radius = (.0030+.0017*pow(drift,1.8))*sqrt(max(.0,bead_visibility));
	radius *= mix(1.0,.62,is_flux);
	// A perspective-correct billboard with an analytically shaded spherical surface.
	// MODELVIEW_MATRIX contains the instance target and the assembly's own rotation.
	vec3 displacement = position - target;
	vec4 center_view = MODELVIEW_MATRIX * vec4(displacement,1.);
	center_view.xy += VERTEX.xy*radius;
	POSITION = PROJECTION_MATRIX*center_view;
}

void fragment() {
	vec2 p = UV*2.-1.;
	float rr = dot(p,p);
	if (rr>1. || bead_visibility<.006) discard;
	vec3 n = vec3(p,sqrt(max(0.,1.-rr)));
	vec3 key = normalize(vec3(-.58,.65,.68));
	float diffuse = max(dot(n,key),0.);
	float edge = pow(clamp(1.-n.z,0.,1.),1.8);
	float highlight = pow(max(0.,dot(n,normalize(vec3(-.3,.35,1.)))),20.);
	vec3 shade = bead_color*(.45+.70*diffuse)+vec3(.35,.52,.56)*edge*.42;
	shade += vec3(.88,.96,1.)*highlight*.38;
	shade += bead_color*bead_energy;
	// Feather the outer rim while preserving depth testing between beads.
	ALBEDO = shade*mix(.40,1.,(1.-smoothstep(.64,1.,rr)));
}
