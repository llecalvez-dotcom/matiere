extends RefCounted
## Arche follows a curved route through the local cloud. Coordinates are
## physical metres around a floating origin; the camera stays inside the ship.
var time:=0.
var position:=Vector3.ZERO
var velocity:=Vector3(1.4,.28,1.3)
var travelled:=0.

func advance(dt:float,obstacles:Array):
	if dt<=0.: return
	time+=dt
	var target:=Vector3(38.*sin(time*.037),12.*sin(time*.023),42.*sin(time*.031))
	var tangent:=Vector3(38.*.037*cos(time*.037),12.*.023*cos(time*.023),42.*.031*cos(time*.031))
	var desired:=tangent+(target-position)*.12
	var avoidance:=Vector3.ZERO
	var nearest:Dictionary={}
	var nearest_distance:=INF
	for entry in obstacles:
		# A body that has not finished being deployed follows its own safe path.
		if not entry.get("settled",true): continue
		var delta:Vector3=position-entry.anchor
		var distance:=delta.length()
		var clearance:float=8.+entry.diameter_m*.5
		if distance<nearest_distance:
			nearest_distance=distance
			nearest=entry
		if distance<clearance+8. and distance>.001:
			var pressure:=pow(clampf(1.-(distance-clearance)/8.,0.,1.),2.)
			avoidance+=delta/distance*pressure*3.2
	desired+=avoidance.limit_length(3.2)
	if desired.length()<.40:
		desired=velocity.normalized()*.40 if velocity.length()>.01 else Vector3.FORWARD*.40
	velocity=velocity.lerp(desired.limit_length(3.0),1.-exp(-dt*1.6))
	var next:=position+velocity*dt
	if not nearest.is_empty():
		var radial:Vector3=position-nearest.anchor
		var clearance:float=8.+nearest.diameter_m*.5
		if radial.length()>.001 and next.distance_to(nearest.anchor)<clearance and next.distance_to(nearest.anchor)<radial.length():
			var normal:=radial.normalized()
			velocity-=normal*minf(0.,velocity.dot(normal))
			if velocity.length()<.3: velocity+=normal*.45
			next=position+velocity*dt
	travelled+=position.distance_to(next)
	position=next

func heading()->float:
	return wrapf(time*.015,-PI,PI)

func world_to_ship(direction:Vector3)->Vector3:
	return direction.rotated(Vector3.UP,-heading())

func encode()->Dictionary:
	return {"time":time,"position":[position.x,position.y,position.z],"velocity":[velocity.x,velocity.y,velocity.z],"travelled":travelled}

func restore(data:Dictionary):
	time=float(data.get("time",0.))
	travelled=float(data.get("travelled",0.))
	var p:Array=data.get("position",[0.,0.,0.])
	var v:Array=data.get("velocity",[1.4,.28,1.3])
	position=Vector3(p[0],p[1],p[2])
	velocity=Vector3(v[0],v[1],v[2])

func reset():
	time=0.
	position=Vector3.ZERO
	velocity=Vector3(1.4,.28,1.3)
	travelled=0.
