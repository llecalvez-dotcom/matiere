extends SceneTree
## Marche, sprint et saut dans l'Arche.
## godot --headless --path game --script res://tests/movement.gd
const SAVE="user://test-movement.json"
var game
var space
func _initialize(): run.call_deferred()

func press(code:Key,shift:=false,down:=true):
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.shift_pressed=shift
	event.pressed=down
	game._input(event)

func travel(sprint:bool,seconds:float)->float:
	space.player_position=space.POLE_HOME+Vector3(-1.5,0,0)
	space.yaw=90. # Vers le corridor, en ligne droite.
	space.pace=space.WALK_SPEED
	for i in int(seconds*60.):
		space.walk(Vector2(0,-1),1./60.,sprint)
		space.advance_body(1./60.)
	return space.player_position.x-space.POLE_HOME.x+1.5

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	game.state.solved=[0]
	game.close_dialog()
	game.state.sound=false
	game.state.researched["pole:industry"]=true
	game.refresh()
	space=game.space
	game.set_process(false)
	space.set_process(false)
	# Le sprint double presque l'allure, puis la vitesse normale revient seule.
	var slow:=travel(false,1.)
	var fast:=travel(true,1.)
	assert(absf(slow-2.15)<.02 and fast>slow*1.7 and fast<4.35)
	for i in 30: space.advance_body(1./60.)
	assert(space.pace==space.WALK_SPEED and not space.sprinting)
	# Saut : hauteur sous plafond, une seule impulsion, retour exact au sol.
	for rate in [30.,60.,144.]:
		press(KEY_SPACE)
		assert(space.airborne and not space.jump())
		var peak:=0.
		var time:=0.
		while space.airborne:
			space.advance_body(1./rate)
			space.update_camera()
			peak=maxf(peak,space.camera.position.y)
			time+=1./rate
			assert(time<1.)
		assert(peak>.36 and peak<.50,"Hauteur %.3f" % peak)
		for i in 60: space.advance_body(1./60.)
		space.update_camera()
		assert(is_zero_approx(space.camera.position.y) and space.player_position.y==0.)
	# Course dans tous les sens : on glisse sur les bords sans jamais sortir.
	var random:=RandomNumberGenerator.new()
	random.seed=11
	for open in [true,false]:
		space.industry_open=open
		space.player_position=space.POLE_HOME
		for i in 6000:
			if i%25==0: space.yaw=random.randf_range(-180.,180.)
			if i%70==0: space.jump()
			space.walk(Vector2(0,-1),1./60.,true)
			space.advance_body(1./60.)
			assert(space.can_stand(space.player_position) and space.player_position.y==0.)
	space.industry_open=true
	space.player_position=space.POLE_HOME+Vector3(0,0,-1.6)
	space.yaw=60.
	var stuck:Vector3=space.player_position
	for i in 20: space.walk(Vector2(0,-1),1./60.,true)
	assert(space.player_position.distance_to(stuck)>.3,"Le joueur doit glisser le long de la vitre")
	# Le pied du Big Bang se contourne ; s'il apparaît sur le joueur, il peut en sortir.
	game.state.big_bang_discovered=true
	space.update_unlocks(game.state)
	for lane in [-.85,-.7,-.5,-.1]: # Contre la paroi comme au milieu du corridor.
		space.player_position=Vector3(1.5,0,lane)
		space.yaw=-90.
		for i in 110: space.walk(Vector2(0,-1),1./60.)
		assert(space.player_position.x<-.5,"Le joueur doit passer le Big Bang depuis %.2f" % lane)
	space.player_position=Vector3(1.5,0,-.8)
	space.yaw=-90.
	for i in 90:
		space.walk(Vector2(0,-1),1./60.)
		assert(space.player_position.distance_to(space.BUZZER)>=space.BUZZER_RADIUS)
	assert(space.player_position.x<-.5,"Le joueur doit glisser autour du Big Bang")
	space.player_position=space.BUZZER+Vector3(.1,0,.1)
	space.yaw=180.
	for i in 40: space.walk(Vector2(0,-1),1./60.)
	assert(space.player_position.distance_to(space.BUZZER)>.5)
	# Trajet guidé d'un pôle à l'autre : départ et arrêt doux, jamais à travers une cloison.
	space.player_position=space.POLE_HOME+Vector3(-1.,0,-1.2)
	space.travel_to(3)
	space.walk_to(space.POLE_INDUSTRY+Vector3(.4,0,-1.),space.POLE_INDUSTRY+Vector3(.4,0,-3.))
	var before:Vector3=space.player_position
	var speed:=0.
	var trip:=0
	while not space.transit.is_empty():
		space.advance_transit(1./60.)
		var now:float=space.player_position.distance_to(before)*60.
		assert(space.can_stand(space.player_position) and now<5.6 and now-speed<.5)
		before=space.player_position
		speed=now
		trip+=1
		assert(trip<240,"Le trajet doit finir en moins de quatre secondes")
	assert(speed<1.6 and space.player_position.distance_to(space.POLE_INDUSTRY+Vector3(.4,0,-1.))<.03)
	# Ni saut derrière un écran, ni caméra décalée dans l'observatoire.
	game.settings()
	press(KEY_SPACE)
	assert(not space.airborne)
	game.close_dialog()
	press(KEY_SPACE)
	space.advance_body(.1)
	space.set_observation(true)
	assert(space.camera.position==Vector3.ZERO and not space.jump())
	space.advance_body(.1)
	assert(space.lift==0. and not space.airborne)
	space.set_observation(false)
	# La position enregistrée ne dépend pas du saut.
	space.jump()
	space.advance_body(.2)
	game.snapshot_layout()
	assert(game.state.navigation_state.cabin_position==[space.player_position.x,space.player_position.z])
	print("Déplacements validés : marche, sprint, saut, glissement et limites.")
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	quit()
