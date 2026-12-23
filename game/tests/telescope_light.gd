extends SceneTree
## Le ciel garde la même lumière à l'œil nu et au télescope, en cours de partie
## comme à la fin. Demande une fenêtre : sans affichage, rien n'est dessiné.
## godot --path game --script res://tests/telescope_light.gd
var failures:=0

func _initialize(): run.call_deferred()

func mean(half:int)->Vector3:
	var image:=root.get_texture().get_image()
	var total:=Vector3.ZERO
	var count:=0
	for x in range(image.get_width()/2-half,image.get_width()/2+half,2):
		for y in range(image.get_height()/2-half,image.get_height()/2+half,2):
			var color:=image.get_pixel(x,y)
			total+=Vector3(color.r,color.g,color.b)
			count+=1
	return total/count

func run():
	if DisplayServer.get_name()=="headless":
		print("Test ignoré : il faut une fenêtre")
		return quit_with(0)
	root.size=Vector2i(1152,704)
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.current=true
	for finished in [false,true]:
		var sky=load("res://horizon.gd").new()
		root.add_child(sky)
		sky.camera=camera
		sky.points=ShaderMaterial.new()
		sky.points.shader=load("res://navigating_points.gdshader")
		var bodies:=[]
		var quotas:=[]
		for i in 18:
			bodies.append("900000000" if i<9 else "0")
			quotas.append("1"+"0".repeat(22))
		sky.grow(bodies,quotas,finished)
		sky.wake({},0.,true)
		for node in sky.get_children():
			if node is GeometryInstance3D and node.material_override!=sky.sky: node.hide()
		for yaw in [0.,-60.,120.]:
			camera.rotation=Vector3(deg_to_rad(8.),deg_to_rad(yaw),0.)
			var seen:=[]
			for zoom in [1.,2.]:
				camera.fov=rad_to_deg(2.*atan(tan(deg_to_rad(33.))/zoom))
				sky.zoom=zoom
				for i in 80:
					sky.advance(.034,0.,Vector3.ZERO)
					# Même peinture que l'image de base : seule la lumière est comparée.
					for view in sky.lens.views: view.material.set_shader_parameter("sharp",0.)
					await process_frame
				await RenderingServer.frame_post_draw
				seen.append(mean(int(38*zoom*root.get_texture().get_height()/704.)))
			var gap:float=(seen[1]-seen[0]).length()/maxf(.05,seen[0].length())
			if gap>.08:
				failures+=1
				print("ÉCHEC  %s, direction %d° : %s à l'œil nu, %s au télescope" % ["fin" if finished else "en cours",yaw,seen[0],seen[1]])
		sky.queue_free()
		await process_frame
	print("Même lumière à l'œil nu et au télescope" if failures==0 else "%d écarts" % failures)
	quit_with(1 if failures>0 else 0)

func quit_with(code:int): quit(code)
