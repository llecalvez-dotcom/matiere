extends "res://interface.gd"

var astronaut:TextureRect
var clock:=0.

func build(resume:bool,start:Callable,quit_game:Callable):
	var sky:=ColorRect.new()
	var material:=ShaderMaterial.new()
	material.shader=preload("menu_sky.gdshader")
	sky.material=material
	put(self,sky,0,0,1440,880)
	astronaut=TextureRect.new()
	astronaut.texture=load("res://astronaut.png")
	astronaut.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	astronaut.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	astronaut.modulate=Color("b8d5e8c8")
	put(self,astronaut,515,72,360,360)
	var pale:=Color("eff7fb")
	var muted:=Color("a0b7c8")
	label(self,"A R C H E    /    0 1",87,66,620,43,20,muted,true)
	label(self,"MATIÈRE",86,290,730,115,91,pale,true)
	label(self,"Reconstruire l’univers, une découverte à la fois.",91,411,670,58,24,Color("bdd4db"))
	var card:=panel(self,889,220,455,398,Color("162b3bce"),Color("72949b90"),26)
	label(card,"Bienvenue à bord",39,30,377,65,33,pale,true)
	paragraph(card,"Reprends la mission scientifique d’Arche et observe la naissance d’un nouvel univers." if resume else "Rejoins Arche pour une ultime mission. La matière elle-même sera ton premier outil.",39,109,377,102,19,muted)
	var main_button:=action(card,"Reprendre la mission" if resume else "Embarquer",39,222,377,66,start,true,21)
	main_button.add_theme_stylebox_override("normal",box(Color("276b76"),Color("85d0d5"),13))
	main_button.add_theme_stylebox_override("hover",box(Color("378f9a"),Color("a3f7f5"),13))
	var exit:=action(card,"Quitter",39,307,377,53,quit_game,false,17)
	exit.add_theme_stylebox_override("normal",box(Color("23425290"),Color("618394"),12))
	exit.add_theme_stylebox_override("hover",box(Color("355567"),Color("90bbc8"),12))
	for status in ["font_color","font_hover_color","font_pressed_color"]:
		exit.add_theme_color_override(status,pale)
	label(self,"Prototype 0.17   ·   macOS",90,804,600,39,15,muted)


func _process(dt):
	if is_instance_valid(astronaut):
		clock+=dt
		astronaut.position.y=72.+8.*sin(clock*.65)
		astronaut.rotation=.035*sin(clock*.42)
