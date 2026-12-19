shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float clock = 0.0;
uniform float elapsed = 0.0;
uniform float formation_seconds = 6.5;
uniform float materialization = 0.0;
uniform int surface_count = 22000;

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
	vec3 tangent = normalize(cross(surface_normal,vec3(.13,1.,.04))+vec3(.0001));
	float approach = smoothstep(.34,.96,portion);
	vec3 position = mix(flow,target,approach);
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
