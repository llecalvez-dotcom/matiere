extends Control

var key:=""
var ink:=Color("e4ece6")
var faint:=Color(1,1,1,.05)
var fill:=Color(.71,.81,.73,.38)

func configure(value:String):
	key=value
	queue_redraw()

func line(a:Vector2,b:Vector2,width:=1.5):
	draw_line(a,b,ink,width,true)

func arrow(a:Vector2,b:Vector2):
	line(a,b,1.8)
	var direction:=(b-a).normalized()
	line(b,b-direction.rotated(.5)*9.)
	line(b,b-direction.rotated(-.5)*9.)

func ellipse(center:Vector2,radius:Vector2,angle:=0.):
	var points:=PackedVector2Array()
	for j in 65:
		var theta:=TAU*j/64.
		points.append(center+Vector2(cos(theta)*radius.x,sin(theta)*radius.y).rotated(angle))
	draw_polyline(points,ink,1.5,true)

func shape(rect:Rect2):
	draw_rect(rect,fill)
	draw_rect(rect,ink,false,1.8)

func caption(text:String,position:Vector2):
	draw_string(ThemeDB.fallback_font,position,text,HORIZONTAL_ALIGNMENT_LEFT,-1,12,ink)

func _draw():
	for x in range(20,int(size.x),32): draw_line(Vector2(x,0),Vector2(x,size.y),faint,1.)
	for y in range(20,int(size.y),32): draw_line(Vector2(0,y),Vector2(size.x,y),faint,1.)
	var center:=size*.5
	match key:
		"inertia":
			for i in 5: draw_circle(Vector2(45+i*54.,center.y),7.,fill)
			arrow(Vector2(38.,center.y),Vector2(size.x-35.,center.y))
			caption("v = constante",Vector2(45.,center.y-22.))
		"gravity","kepler":
			for i in 3: ellipse(center,Vector2(42.+i*37.,24.+i*22.),-.3)
			draw_circle(center+Vector2(-24.,10.),17.,fill)
			draw_circle(center+Vector2(103.,-30.),6.,ink)
			arrow(center+Vector2(103.,-30.),center+Vector2(30.,-6.))
			caption("F = G m₁ m₂ / r²" if key=="gravity" else "T² ∝ a³",Vector2(28.,size.y-24.))
		"angular":
			draw_circle(center,40.,fill)
			line(center+Vector2(-37.,95.),center+Vector2(37.,-95.))
			ellipse(center,Vector2(75.,35.),-.4)
			arrow(center+Vector2(64.,20.),center+Vector2(39.,35.))
			caption("L = I ω",Vector2(24.,size.y-24.))
		"fusion":
			for i in 4: draw_circle(center+Vector2.from_angle(i*TAU/4.)*64.,16.,fill)
			for i in 4: arrow(center+Vector2.from_angle(i*TAU/4.)*40.,center+Vector2.from_angle(i*TAU/4.)*18.)
			draw_circle(center,23.,ink)
			caption("H → He + énergie",Vector2(24.,size.y-24.))
		"radiation":
			draw_circle(Vector2(65.,center.y),27.,fill)
			for y in [-37.,0.,37.]: arrow(Vector2(102.,center.y+y),Vector2(235.,center.y+y))
			draw_circle(Vector2(258.,center.y),16.,ink)
			arrow(Vector2(280.,center.y),Vector2(326.,center.y))
			caption("Flux de photons",Vector2(22.,size.y-24.))
		"relativity":
			for j in range(-4,5):
				var points:=PackedVector2Array()
				for i in 41:
					var x:float=float(i-20)*7.
					var y:float=j*20.-45.*exp(-(x*x+float(j*j)*160.)/2500.)
					points.append(center+Vector2(x,y))
				draw_polyline(points,ink,1.,true)
			draw_circle(center+Vector2(0,-45),18.,ink)
			caption("Courbure de l’espace-temps",Vector2(20.,size.y-24.))
		_:
			if key.begins_with("auto:") or key=="automates":
				for i in 12:
					var p:=center+Vector2((i%4-1.5)*42.,(floori(i/4.)-1)*51.)
					shape(Rect2(p-Vector2(15.,18.),Vector2(30.,36.)))
					draw_circle(p,5.,ink)
				caption("Modules de fabrication",Vector2(21.,size.y-24.))
			elif key.begins_with("forge") or key=="foundry":
				for i in 4: ellipse(center,Vector2(28.+i*20.,23.+i*15.))
				for i in 5: draw_circle(center+Vector2.from_angle(i*TAU/5.)*40.,7.,fill)
				arrow(center+Vector2(0.,-103.),center+Vector2(0.,-43.))
				caption("Chambre d’assemblage",Vector2(24.,size.y-24.))
			elif key.begins_with("pole"):
				for i in 4: draw_rect(Rect2(center-Vector2(112.,82.)*(1.-i*.22),Vector2(224.,164.)*(1.-i*.22)),ink,false,1.5)
				for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]: line(center+corner*Vector2(112.,82.),center+corner*Vector2(112.,82.)*.34,1.)
				shape(Rect2(center-Vector2(112.,82.)*.34,Vector2(224.,164.)*.34))
				caption("Corridor",Vector2(24.,size.y-10.))
			elif key=="archives":
				shape(Rect2(center-Vector2(108.,66.),Vector2(103.,132.)))
				shape(Rect2(center+Vector2(5.,-66.),Vector2(103.,132.)))
				for side in [-1,1]:
					for i in 5: line(center+Vector2(side*17.,-43.+i*20.),center+Vector2(side*90.,-43.+i*20.))
				caption("Registres et pages",Vector2(24.,size.y-24.))
			else:
				for i in 4:
					var width:=138.-float(i)*17.
					shape(Rect2(center.x-width*.5,center.y+70.-i*42.,width,31.))
					line(Vector2(center.x+width*.5+9.,center.y+84.-i*42.),Vector2(center.x+121.,center.y+84.-i*42.))
				line(center+Vector2(0,-95),center+Vector2(0,105),1.)
				caption("Cœur de collecte" if not key.begins_with("click") else "Amplification du signal",Vector2(24.,size.y-10.))
