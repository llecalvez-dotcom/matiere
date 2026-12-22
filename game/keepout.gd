extends RefCounted
## Enveloppe de l'Arche. Rien de ce qui vole ne doit y entrer.
const POLES:=[Vector3(-4.35,0.,0.),Vector3(4.35,0.,0.)]
const RADIUS:=3.55 # Parois, baies et buses comprises.
const HEIGHT:=2.05
const CORRIDOR:=1.35 # Demi-largeur du passage entre les pôles.

static func outside(flat:float,height:float)->float:
	return Vector2(maxf(0.,flat),maxf(0.,height)).length()+minf(0.,maxf(flat,height))

## Distance à la coque, en mètres ; négative à l'intérieur.
static func gap(point:Vector3)->float:
	var tall:=absf(point.y)-HEIGHT
	var best:=outside(maxf(absf(point.z)-CORRIDOR,absf(point.x)-4.35),tall)
	for pole in POLES: best=minf(best,outside(Vector2(point.x-pole.x,point.z).length()-RADIUS,tall))
	return best

## Écarte de la coque une sphère de rayon donné, dans la direction voulue.
static func push(point:Vector3,radius:float,way:Vector3,strength:=1.)->Vector3:
	for i in 6:
		var need:=radius-gap(point)
		if need<=.001: break
		point+=way*need*strength
	return point

## Un petit corps libre qui croise la route de l'Arche la contourne : à grande
## distance rien ne change, au plus près il ne descend pas sous ce plancher.
## La même formule sert aux points du ciel (navigating_points.gdshader).
static func berth(distance:float,diameter:float)->float:
	var least:=9.6+diameter*3.
	return distance*pow(1.+pow(least/distance,4.),.25)
