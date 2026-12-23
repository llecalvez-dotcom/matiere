extends RefCounted

# Representative diameters in metres, not population averages.
# The fictional room is seven metres wide and belongs to a 24-metre ship.
const SHIP_M := 24.0
const LY := 9.46073047258e15
const AU := 149597870700.0
const DIAMETER := [0.50,492.0,4000.0,3474800.0,12742000.0,30000000.0,139820000.0,278000000.0,974000000.0,1391400000.0,6957000000.0,12742000.0,20000.0,60000.0,1.0*LY,80.0*AU,100000.0*LY,5000000.0*LY]
# Explicit fictional deployment distances. Large objects are deployed farther out
# so the ship can observe them without being swallowed by their geometry.
const DISTANCE := [12.0,2400.0,25000.0,26000000.0,70000000.0,145000000.0,640000000.0,2.0*AU,4.0*AU,3.0*AU,9.0*AU,180000000.0,800000.0,5617021.276595745,7.0*LY,650.0*AU,1200000.0*LY,60000000.0*LY]

static func diameter(kind:int) -> float:
	return DIAMETER[kind]

static func distance(kind:int) -> float:
	return DISTANCE[kind]

static func render_distance(metres:float) -> float:
	# Nonlinear depth remapping retains the angle D/d and the order of depths.
	# Near the cabin 1 Godot unit = 1 m.
	if metres<=30.0: return metres
	return 30.0+log(metres/30.0)/log(10.0)*3.5

static func projected_diameter(kind:int,metres:float) -> float:
	return DIAMETER[kind]/metres*render_distance(metres)

# Trois chiffres utiles, milliers groupés, puis millions et milliards en toutes lettres.
static func readable(value:float) -> String:
	for step in [[1e9,"milliard"],[1e6,"million"]]:
		if value>=step[0]: return "%s %s%s d’" % [brief(value/step[0]),step[1],"s" if value>=2.*step[0] else ""]
	return brief(value)+" "

static func brief(value:float) -> String:
	if value<100.: return ("%.2f" % value).rstrip("0").rstrip(".").replace(".",",")
	var digits:=str(roundi(value))
	for cut in range(digits.length()-3,0,-3): digits=digits.insert(cut," ")
	return digits

static func length_text(metres:float) -> String:
	if metres>=LY: return readable(metres/LY)+"al"
	if metres>=AU: return readable(metres/AU)+"UA"
	if metres>=1000.0:
		if metres>=1e9: return ("%.2f" % (metres/1e9)).replace(".",",")+" M km"
		# Au-delà de mille kilomètres, l'entier groupé par milliers se lit mieux.
		if metres>=1e6:
			var digits:=str(roundi(metres/1000.0))
			for cut in range(digits.length()-3,0,-3): digits=digits.insert(cut," ")
			return digits+" km"
		return ("%.2f" % (metres/1000.0)).rstrip("0").rstrip(".").replace(".",",")+" km"
	return ("%.2f" % metres).rstrip("0").rstrip(".").replace(".",",")+" m"
