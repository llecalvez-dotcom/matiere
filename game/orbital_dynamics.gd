extends RefCounted

# SI units, Newtonian two-body approximation. Lauretta et al. (Science 2019),
# doi:10.1126/science.aay3544, measured temporarily bound and escaping Bennu ejecta.
const G=6.67430e-11
const DENSITY=[2300.,1260.,500.,3344.,5514.,1800.,1326.]

static func mass(kind:int,diameter:float)->float:
	return PI/6.*pow(diameter,3.)*DENSITY[kind] if kind<DENSITY.size() else 1.98847e30*[.2,.7,1.,15.][clampi(kind-7,0,3)]

static func circular_speed(m:float,r:float)->float:
	return sqrt(gravitational_acceleration(m,Vector3(r,0.,0.)).length()*r)

static func escape_speed(m:float,r:float)->float:
	return sqrt(2.)*circular_speed(m,r)

static func specific_energy(m:float,r:float,speed:float)->float:
	return .5*speed*speed-G*m/r

static func gravitational_acceleration(m:float,relative:Vector3)->Vector3:
	var radius_squared:=relative.length_squared()
	if radius_squared<=.001: return Vector3.ZERO
	return -relative.normalized()*G*m/radius_squared

static func velocity(kind:int,slot:int)->Vector3:
	var angle:=float(slot)*2.399963+kind*.71
	var speed:=.10+float(posmod(slot,7))*.035 if kind==0 else .7+float(posmod(slot,11))*.25
	if kind==3: speed=600.+float(posmod(slot,11))*110.
	if kind in [4,5,6]: speed=6000.+float(posmod(slot,11))*3100.
	return Vector3(cos(angle),sin(angle*.73)*.35,sin(angle)).normalized()*speed

static func bound_position(parent:Vector3,initial:Vector3,axis:Vector3,mu:float,elapsed:float)->Vector3:
	var radius:=initial.length()
	return parent+initial.rotated(axis,sqrt(mu/pow(radius,3.))*elapsed)

# Initial vector is the periapsis. Solve Kepler's equation for an ellipse.
static func elliptical_position(parent:Vector3,initial:Vector3,axis:Vector3,mu:float,elapsed:float,eccentricity:float)->Vector3:
	if eccentricity<=0.: return bound_position(parent,initial,axis,mu,elapsed)
	var a:=initial.length()/(1.-eccentricity)
	var mean:=fposmod(sqrt(mu/pow(a,3.))*elapsed,TAU)
	var anomaly:=mean
	for iteration in 6:
		anomaly-=(anomaly-eccentricity*sin(anomaly)-mean)/(1.-eccentricity*cos(anomaly))
	var radial:=initial.normalized()
	var tangent:=axis.cross(radial).normalized()
	return parent+radial*a*(cos(anomaly)-eccentricity)+tangent*a*sqrt(1.-eccentricity*eccentricity)*sin(anomaly)


static func period(semi_major:float,mu:float)->float:
	return TAU*sqrt(pow(semi_major,3.)/mu) if mu>0. and semi_major>0. else 0.

static func hill_radius(periapsis:float,child_mass:float,parent_mass:float)->float:
	return periapsis*pow(child_mass/(3.*parent_mass),1./3.) if parent_mass>0. else 0.
