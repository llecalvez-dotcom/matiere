extends "res://interface.gd"
## Crédits et licences, affichés dans le jeu. À tenir à jour avec docs/credits.md.
const LINES:=[
	["Création","Léon Le Calvez","Idée, direction du jeu et direction artistique"],
	["Moteur","Godot Engine 4.5.1","Juan Linietsky, Ariel Manzur et contributeurs  ·  licence MIT"],
	["Galaxie","NGC 1232, photographie eso9845d","ESO  ·  CC BY 4.0  ·  image recadrée et recolorée dans le jeu"],
	["Débris","Particules éjectées de Bennu","NASA/Goddard/University of Arizona/Lockheed Martin"],
	["Astéroïde","Bennu, mosaïque OSIRIS-REx","NASA/Goddard/University of Arizona"],
	["Lune","Face visible","NASA/GSFC/Arizona State University"],
	["Terre","Blue Marble 2002","NASA/Goddard Scientific Visualization Studio"],
	["Jupiter","Mosaïque de Cassini","NASA/JPL/Space Science Institute"],
	["Soleil","Solar Dynamics Observatory","NASA/GSFC/SDO"],
	["Musique et sons","Synthèse originale","Aucun enregistrement extérieur"]]
signal closed
var licences:RichTextLabel

func build():
	size=Vector2(1440,880)
	var shade:Control=Frame.cover(panel(self,0,0,1440,880,Color("04080acc"),CLEAR,0))
	shade.mouse_filter=MOUSE_FILTER_STOP
	var card:=screen(self,220,90,1000,700,36,.74)
	label(card,"Crédits",36,20,500,50,29,WHITE,true)
	icon_action(card,"close",930,24,44,func(): closed.emit(); queue_free(),"Fermer   ·   Échap")
	panel(card,24,84,952,1,DIM,CLEAR,0)
	for i in LINES.size():
		var y:=98.+i*45.
		label(card,LINES[i][0],36,y,160,40,15,SAND,true)
		label(card,LINES[i][1],200,y,300,40,16,WHITE,true)
		label(card,LINES[i][2],506,y,460,40,14,Color("cdd5cf"))
	paragraph(card,"La NASA et l’ESO n’ont ni produit ni approuvé ce jeu. Les autres planètes, étoiles et galaxies sont dessinées par le jeu.",36,556,928,44,14)
	var swap:=action(card,"Licences des logiciels inclus",36,618,320,48,show_licences.bind(card),false,16)
	swap.pressed.connect(func(): swap.text="Retour aux crédits" if is_instance_valid(licences) else "Licences des logiciels inclus")
	action(card,"Fermer",664,618,300,48,func(): closed.emit(); queue_free(),true,17)

# Textes fournis par le moteur lui-même : ils suivent toujours sa version.
func show_licences(card:Control):
	if is_instance_valid(licences):
		licences.get_parent().queue_free()
		licences=null
		return
	var sheet:=panel(card,24,92,952,512,Color("121816"),DIM,14)
	licences=RichTextLabel.new()
	licences.add_theme_font_override("normal_font",regular)
	licences.add_theme_font_size_override("normal_font_size",13)
	licences.add_theme_color_override("default_color",Color("cdd5cf"))
	var text:="GODOT ENGINE\n\n"+Engine.get_license_text()+"\n\nCOMPOSANTS TIERS DU MOTEUR\n"
	for item in Engine.get_copyright_info():
		text+="\n"+str(item.name)
		for part in item.parts: text+="\n    © "+", ".join(part.copyright)+"  —  "+str(part.license)
		text+="\n"
	var full:=Engine.get_license_info()
	for key in full: text+="\n\n"+str(key).to_upper()+"\n\n"+str(full[key])
	licences.text=text
	put(sheet,licences,16,12,920,488)

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		closed.emit()
		queue_free()
