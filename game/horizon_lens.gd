extends Node
## Vue agrandie du fond du ciel. Quand le télescope grossit, la région regardée est
## repeinte à la résolution de l'écran, bande par bande pour ne pas figer l'image,
## puis fondue sur la précédente.
const SIZE:=Vector2i(2560,1600)
const STRIPS:=40
const MARGIN:=1.30   # Marge autour du champ de vision.
const START:=1.35    # Zoom à partir duquel l'image de base manque de détail.
var views:Array=[]   # Deux vues : l'une affichée, l'autre en préparation.
var shown:=-1
var painting:=-1
var line:=0
var order:Texture2D

func prepare(order_map:Texture2D):
	order=order_map
	for i in 2:
		var view:=SubViewport.new()
		view.size=SIZE
		view.disable_3d=true
		view.render_target_clear_mode=SubViewport.CLEAR_MODE_NEVER
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		var material:=ShaderMaterial.new()
		material.shader=preload("horizon_lens.gdshader")
		material.set_shader_parameter("order_map",order)
		var sheet:=ColorRect.new()
		sheet.material=material
		view.add_child(sheet)
		add_child(view)
		views.append({"view":view,"sheet":sheet,"material":material,"frame":Basis.IDENTITY,"reach":Vector2.ONE,"weight":0.,"levels":[]})

# Tranche suivante de la vue en préparation.
func paint_strip():
	var item:Dictionary=views[painting]
	var height:=ceili(float(SIZE.y)/STRIPS)
	item.sheet.position=Vector2(0,line*height)
	item.sheet.size=Vector2(SIZE.x,height)
	item.material.set_shader_parameter("strip",Vector4(0.,float(line*height)/SIZE.y,1.,float(height)/SIZE.y))
	item.view.render_target_update_mode=SubViewport.UPDATE_ONCE
	line+=1

func covers(item:Dictionary,forward:Vector3,half:Vector2)->bool:
	var z:float=forward.dot(item.frame.z)
	if z<=.05: return false
	var at:=Vector2(forward.dot(item.frame.x),forward.dot(item.frame.y))/z
	return absf(at.x)+half.x<item.reach.x*.93 and absf(at.y)+half.y<item.reach.y*.93

## half : tangentes des demi-angles de champ. levels : réglages du mélange.
func advance(dt:float,zoom:float,view_basis:Basis,half:Vector2,levels:Dictionary)->void:
	if views.is_empty(): return
	if zoom<START:
		for item in views: item.weight=maxf(0.,item.weight-dt*3.)
		painting=-1
		if views[0].weight<=0. and views[1].weight<=0.: shown=-1
		return
	var forward:=-view_basis.z
	if painting>=0:
		if line<STRIPS:
			for i in 2:
				if line<STRIPS: paint_strip()
				break
		else:
			# La dernière bande est dessinée : cette vue passe devant.
			shown=painting
			painting=-1
	else:
		var stale:=true
		if shown>=0:
			var item:Dictionary=views[shown]
			var loose:bool=item.reach.x>half.x*MARGIN*1.75
			stale=loose or not covers(item,forward,half) or item.levels!=levels.values()
		if stale:
			painting=1-maxi(shown,0) if shown>=0 else 0
			line=0
			var item:Dictionary=views[painting]
			item.weight=0.
			item.frame=Basis(view_basis.x,view_basis.y,forward)
			item.reach=half*MARGIN
			item.levels=levels.values()
			item.material.set_shader_parameter("frame",item.frame)
			item.material.set_shader_parameter("reach",item.reach)
			item.material.set_shader_parameter("sharp",smoothstep(1.3,5.,zoom))
			item.material.set_shader_parameter("deep",smoothstep(3.5,14.,zoom))
			for key in levels: item.material.set_shader_parameter(key,levels[key])
			paint_strip()
	for i in 2:
		if i==shown: views[i].weight=minf(1.,views[i].weight+dt*3.5)
		elif i!=painting: views[i].weight=maxf(0.,views[i].weight-dt*(3.5 if shown<0 or views[shown].weight>=1. else 0.))

func apply(material:ShaderMaterial):
	for i in views.size():
		var letter:="a" if i==0 else "b"
		var item:Dictionary=views[i]
		material.set_shader_parameter("weight_"+letter,item.weight)
		if item.weight<=0.: continue
		material.set_shader_parameter("sharp_"+letter,item.view.get_texture())
		material.set_shader_parameter("frame_"+letter,item.frame)
		material.set_shader_parameter("reach_"+letter,item.reach)
