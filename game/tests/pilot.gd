extends RefCounted
## Gestes communs aux tests : rejoindre une machine à pied et cliquer.

static func reach(game,id:int):
	game.space.travel_to(id)
	for i in 420: game.space._process(1./60.)
	game.space.update_camera()

static func click(root:Window,point:Vector2):
	for pressed in [true,false]:
		var mouse:=InputEventMouseButton.new()
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.position=point
		mouse.global_position=point
		mouse.pressed=pressed
		root.push_input(mouse,true)

static func press(root:Window,button:Control):
	click(root,button.global_position+button.size*.5)

# Point de l'écran où cliquer pour toucher une machine déjà rejointe.
static func aim(game,id:int)->Vector2:
	for y in range(300,760,20):
		for x in range(480,961,40):
			if game.space.hit(Vector2(x,y))==id: return Vector2(x,y)
	return Vector2(-1,-1)
