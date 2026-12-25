extends Control
## Fond d'étoiles des portraits de l'Atlas : nuit profonde, étoiles nettes et rares.
var seed_at:=1

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color(.010,.012,.020))
	var random:=RandomNumberGenerator.new()
	random.seed=seed_at
	var unit:=size.x/616.
	for i in int(330.*size.y/size.x/.75):
		var at:=Vector2(random.randf(),random.randf())*size
		var shine:=pow(random.randf(),5.)
		var color:=Color("cfdcff").lerp(Color("ffe2b8"),random.randf())
		draw_circle(at,unit*lerpf(.34,1.0,shine),Color(color,lerpf(.38,1.,shine)),true,-1.,true)
		if shine>.72:
			for k in 4: draw_circle(at,unit*(2.6-k*.5),Color(color,.045),true,-1.,true)
