extends "res://interface.gd"

const Drifter=preload("drifter.gd")

func build(resume:bool,start:Callable,quit_game:Callable):
	var sky:=ColorRect.new()
	var material:=ShaderMaterial.new()
	material.shader=preload("menu_sky.gdshader")
	sky.material=material
	put(self,sky,0,0,1440,880)
	sky.resized.connect(func(): material.set_shader_parameter("aspect",sky.size.x/880.))
	Frame.cover(sky)
	put(self,Drifter.new(),490,30,400,400)
	var pale:=WHITE
	var muted:=MUTED
	label(self,"A R C H E    /    0 1",87,66,620,43,20,muted,true)
	label(self,"MATIÈRE",86,290,730,115,91,pale,true)
	label(self,"Reconstruire l’univers, une découverte à la fois.",91,411,670,58,24,Color("cdd5cf"))
	var card:=screen(self,892,232,452,372,36)
	label(card,"Bienvenue à bord",36,26,380,46,29,pale,true)
	paragraph(card,"Reprends ta mission et observe la naissance d’un nouvel univers." if resume else "Rejoins l’Arche pour une ultime mission. La matière sera ton premier outil.",36,82,380,84,18,muted)
	action(card,"Reprendre la mission" if resume else "Embarquer",36,186,380,68,start,true,21)
	action(card,"Quitter",36,268,380,54,quit_game,false,17)
	label(card,"Entrée pour "+("reprendre" if resume else "commencer"),36,328,380,28,14,muted,false,1)
	label(self,"Ce jeu contient des éclairs lumineux. Tu peux les adoucir dans les réglages.",744,804,600,39,15,muted,false,2)
	label(self,"Version "+str(ProjectSettings.get_setting("application/config/version")).trim_suffix(".0"),90,804,600,39,15,muted)
