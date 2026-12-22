extends Control
## Langage visuel commun : le pupitre des machines, agrandi.
## Cadre d'émail ivoire, écran noir, texte clair ; turquoise pour agir,
## laiton pour les rangs, orange pour ce qui manque.

const WHITE = Color("f4f0e7")
const MUTED = Color("a6b5b8")
const MINT = Color("74dcd5")
const DIM = Color("2d3d43")
const BG = Color("10181b")
const TILE = Color("1a2529")
const TILE_UP = Color("26353a")
const INK = Color("06211f")
const CLEAR = Color(0,0,0,0)
const GOLD = Color("f4ab6a")
const BRASS = Color("d8b06a")
const ENAMEL = Color("eeeae0")
const LACQUER = Color("c8372b")
const PLURALS := ["Débris","Astéroïdes","Comètes","Satellites naturels","Planètes rocheuses","Sous-Neptunes","Géantes gazeuses","Naines rouges","Étoiles orangées","Étoiles solaires","Étoiles massives","Naines blanches","Étoiles à neutrons","Trous noirs stellaires","Nébuleuses planétaires","Systèmes stellaires","Galaxies","Amas de galaxies"]
var regular := SystemFont.new()
var heavy := SystemFont.new()
var portraits:Node # Images des 18 familles, partagées par tous les écrans.

func _init():
	regular.font_names = PackedStringArray(["Avenir Next","Segoe UI","Helvetica Neue"])
	regular.font_weight = 500
	heavy.font_names = regular.font_names
	heavy.font_weight = 650

func put(parent: Node, child: Control,x,y,w,h):
	parent.add_child(child)
	child.position = Vector2(x,y)
	child.size = Vector2(w,h)
	child.mouse_filter = MOUSE_FILTER_IGNORE
	return child

func box(color: Color,border := CLEAR,radius := 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1 if border.a>0. else 0)
	style.set_corner_radius_all(radius)
	style.corner_detail = 12
	style.anti_aliasing = true
	return style

func panel(parent,x,y,w,h,color := BG,border := DIM,radius := 16) -> Panel:
	var child := Panel.new()
	child.add_theme_stylebox_override("panel",box(color,border,radius))
	return put(parent,child,x,y,w,h)

# Écran noir serti dans l'émail, comme les pupitres de l'Arche.
func screen(parent,x,y,w,h,rim := 7,radius := 20,opacity := .97) -> Panel:
	var frame := box(ENAMEL,Color("ffffff"),radius+rim)
	frame.shadow_color = Color(0.,.02,.03,.42)
	frame.shadow_size = 26
	frame.shadow_offset = Vector2(0,8)
	frame.bg_color.a = 1.
	# L'émail est un anneau : l'écran garde sa transparence.
	frame.draw_center = opacity>=.96
	frame.set_border_width_all(rim)
	frame.border_color = ENAMEL
	var bezel := Panel.new()
	bezel.add_theme_stylebox_override("panel",frame)
	put(parent,bezel,x-rim,y-rim,w+2*rim,h+2*rim)
	var face := panel(parent,x,y,w,h,Color(BG,opacity),Color(BRASS,.55),radius)
	face.set_meta("bezel",bezel)
	face.visibility_changed.connect(func(): bezel.visible=face.visible)
	return face

func label(parent,content,x,y,w,h,font_size := 18,color := WHITE,bold := false,align := 0) -> Label:
	var child := Label.new()
	child.text = content
	child.add_theme_font_override("font",heavy if bold else regular)
	child.add_theme_font_size_override("font_size",font_size)
	child.add_theme_color_override("font_color",color)
	child.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	child.horizontal_alignment = align
	return put(parent,child,x,y,w,h)

func paragraph(parent,content,x,y,w,h,font_size := 18,color := MUTED) -> Label:
	var child := label(parent,"",x,y,w,h,font_size,color)
	child.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	child.clip_text = true
	child.text = content
	child.size = Vector2(w,h)
	child.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return child

func text_height(content:String,width:float,font_size:int) -> float:
	return regular.get_multiline_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,width,font_size).y+font_size*.45

func dress(btn:Button,base:Color,hover:Color,border:Color,ink:Color,radius := 12):
	btn.add_theme_stylebox_override("normal",box(base,border,radius))
	btn.add_theme_stylebox_override("hover",box(hover,Color(border.lightened(.25),maxf(border.a,.6)),radius))
	btn.add_theme_stylebox_override("pressed",box(base.darkened(.22),border,radius))
	btn.add_theme_stylebox_override("disabled",box(Color("151f22"),Color("253237"),radius))
	for state in ["font_color","font_pressed_color","font_hover_color","font_focus_color","font_hover_pressed_color"]:
		btn.add_theme_color_override(state,ink)
	btn.add_theme_color_override("font_disabled_color",Color("7f9094"))

func action(parent,content,x,y,w,h,callback: Callable,primary := false,font_size := 17) -> Button:
	var btn := Button.new()
	btn.text = content
	if primary: dress(btn,MINT,Color("98efe9"),CLEAR,INK)
	else: dress(btn,TILE_UP,Color("33464c"),Color("3d5158"),WHITE)
	btn.add_theme_font_override("font",heavy)
	btn.add_theme_font_size_override("font_size",font_size)
	btn.focus_mode = FOCUS_NONE
	btn.pressed.connect(callback)
	put(parent,btn,x,y,w,h)
	btn.mouse_filter = MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	return btn

# Bouton sans texte, à remplir : tuile, ligne de liste, emplacement de la barre.
func tile(parent,x,y,w,h,callback:Callable,chosen := false,radius := 14) -> Button:
	var btn := action(parent,"",x,y,w,h,callback)
	mark(btn,chosen,radius)
	return btn

func mark(btn:Button,chosen:bool,radius := 14):
	if chosen: dress(btn,Color("1f3d3f"),Color("28494b"),MINT,WHITE,radius)
	else: dress(btn,TILE,TILE_UP,Color(1.,1.,1.,.055),WHITE,radius)

func icon_action(parent,key:String,x,y,size,callback:Callable,hint := "",primary := false) -> Button:
	var btn := action(parent,"",x,y,size,size,callback,primary)
	icon(btn,key,size*.5-13.,size*.5-13.,INK if primary else WHITE,.93)
	btn.tooltip_text = hint
	return btn

# Choix exclusif : un seul segment allumé.
func segments(parent,options:Array,chosen,x,y,w,h,callback:Callable,font_size := 16) -> Array:
	panel(parent,x,y,w,h,Color("0a1012"),DIM,int(h/2.))
	var buttons:Array = []
	var width := (float(w)-6.)/options.size()
	for i in options.size():
		var value = options[i][0]
		var btn := action(parent,options[i][1],x+3+i*width,y+3,width,h-6,callback.bind(value),false,font_size)
		var active:bool = value==chosen
		dress(btn,MINT if active else CLEAR,Color("98efe9") if active else TILE_UP,CLEAR,INK if active else WHITE,int(h/2.-3.))
		buttons.append(btn)
	return buttons

func keycap(parent,content:String,x,y,w := 34.,h := 30.):
	panel(parent,x,y+2,w,h,Color("060a0c"),CLEAR,8)
	var cap := panel(parent,x,y,w,h-2,Color("e8e3d7"),Color("ffffff"),8)
	label(cap,content,0,0,w,h-2,14,Color("243136"),true,1)

class Gauge extends Control:
	var value := 0.
	var color := Color("74dcd5")
	func set_value(next:float,tint = null):
		next = clampf(next,0.,1.)
		if tint!=null and tint!=color:
			color = tint
			queue_redraw()
		if absf(next-value)<.0004: return
		value = next
		queue_redraw()
	func bar(width:float,tint:Color):
		var r := size.y*.5
		var w := maxf(width,size.y)
		draw_circle(Vector2(r,r),r,tint,true,-1.,true)
		draw_circle(Vector2(w-r,r),r,tint,true,-1.,true)
		if w>size.y: draw_rect(Rect2(r,0.,w-size.y,size.y),tint)
	func _draw():
		bar(size.x,Color("0a1113"))
		if value>.0005: bar(size.x*value,color)

func gauge(parent,x,y,w,h := 6.,value := 0.,color := MINT) -> Gauge:
	var child := Gauge.new()
	put(parent,child,x,y,w,h)
	child.color = color
	child.value = clampf(value,0.,1.)
	return child

class Pips extends Control:
	var count := 5
	var filled := 0
	func set_filled(next:int):
		if next==filled: return
		filled = next
		queue_redraw()
	func _draw():
		var step := size.x/count
		for i in count:
			var on := i<filled
			draw_circle(Vector2(step*(i+.5),size.y*.5),minf(step*.36,size.y*.5),Color("d8b06a") if on else Color("3a4b51"),on,-1. if on else 1.4,true)

func pips(parent,x,y,w,count:int,filled:int,h := 9.) -> Pips:
	var child := Pips.new()
	child.count = count
	child.filled = filled
	return put(parent,child,x,y,w,h)

# Portrait rond d'une famille, serti de laiton, avec une couronne de progression.
func medallion(parent,kind:int,x,y,size,known := true,arc := 0.,arc_color := MINT,rim := BRASS) -> TextureRect:
	var child := TextureRect.new()
	child.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	child.stretch_mode = TextureRect.STRETCH_SCALE
	if is_instance_valid(portraits): child.texture = portraits.image(kind)
	var skin := ShaderMaterial.new()
	skin.shader = preload("medallion.gdshader")
	child.material = skin
	put(parent,child,x,y,size,size)
	set_medallion(child,known,arc,arc_color,rim)
	return child

func set_medallion(child:TextureRect,known:bool,arc := 0.,arc_color := MINT,rim := BRASS):
	var skin:ShaderMaterial = child.material
	skin.set_shader_parameter("lit",1. if known else 0.)
	skin.set_shader_parameter("arc",clampf(arc,0.,1.))
	skin.set_shader_parameter("arc_color",arc_color)
	skin.set_shader_parameter("rim",rim if known else Color("46565b"))

# Les 18 familles en vignettes. Une famille absente de l'univers reste éteinte.
func family_grid(parent,x,y,columns:int,cell_w:float,cell_h:float,size:float,quantities:Array,chosen:int,callback:Callable) -> Array:
	var rules = preload("campaign.gd")
	var buttons:Array = []
	for i in rules.NAMES.size():
		var present:bool = quantities[i]!="0"
		var btn := tile(parent,x+(i%columns)*cell_w,y+floorf(float(i)/columns)*cell_h,cell_w-6.,cell_h-6.,callback.bind(i),i==chosen,12)
		btn.disabled = not present
		btn.tooltip_text = "%s   ·   %s" % [PLURALS[i],rules.compact(quantities[i])]
		medallion(btn,i,(cell_w-6.-size)*.5,6,size,present,0.,MINT,MINT if i==chosen else BRASS)
		if cell_h>size+34.:
			var title := paragraph(btn,PLURALS[i],2,size+6.,cell_w-10.,44,13,WHITE if present else Color("6d7d82"))
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label(btn,amount(quantities[i]) if present else "—",2,size+50.,cell_w-10.,18,13,MINT if present else Color("6d7d82"),true,1)
		buttons.append(btn)
	return buttons

# Quantité exacte et lisible : 6 577, puis 1,2 × 10¹² au-delà du million.
func amount(quantity:String) -> String:
	if quantity.length()>6: return preload("campaign.gd").compact(quantity)
	return quantity.insert(quantity.length()-3," ") if quantity.length()>3 else quantity

func counted(quantity:String,kind:int) -> String:
	var rules = preload("campaign.gd")
	return "%s %s" % [amount(quantity),rules.NAMES[kind] if quantity=="1" else PLURALS[kind]]

# Jauge des grandes quantités : les objectifs vont jusqu'à 10³⁴, une échelle
# linéaire resterait vide presque toute la partie.
func magnitude(done:String,goal:String) -> float:
	if done=="0": return 0.
	if done==goal: return 1.
	return clampf(log(1.+float(done))/log(1.+float(goal)),.02,.985)

const ICONS := {
	"bolt":[[16,2,5,16,13,16,11,26,23,11,15,11,16,2]],
	"lab":[[9,3,19,3],[11,4,11,11,4,23,5,25,23,25,24,23,17,11,17,4],[8,17,20,17]],
	"atlas":[[14,7,9,4,2,4,2,22,9,22,14,25,19,22,26,22,26,4,19,4,14,7,14,25]],
	"settings":[[3,7,8,7],[13,7,25,7],[3,15,16,15],[21,15,25,15],[3,23,6,23],[11,23,25,23],[8,4,8,10,13,10,13,4,8,4],[16,12,16,18,21,18,21,12,16,12],[6,20,6,26,11,26,11,20,6,20]],
	"cube":[[14,1,26,8,26,21,14,27,2,21,2,8,14,1],[2,8,14,15,26,8],[14,15,14,27]],
	"layers":[[2,9,14,2,26,9,14,15,2,9],[2,14,14,20,26,14],[2,19,14,25,26,19]],
	"launch":[[3,13,25,3,16,25,12,16,3,13],[12,16,25,3]],
	"collector":[[8,3,20,3],[9,3,9,25,19,25,19,3],[9,15,14,13,19,15],[5,25,23,25],[12,19,16,19],[12,22,16,22]],
	"foundry":[[3,11,25,11],[5,11,7,20,11,24,17,24,21,20,23,11],[10,26,18,26]],
	"automates":[[3,3,12,3,12,12,3,12,3,3],[16,3,25,3,25,12,16,12,16,3],[3,16,12,16,12,25,3,25,3,16],[18,17,24,20.5,18,24,18,17]],
	"telescope":[[2,17,19,6,23,12,6,22,2,17],[14,16,9,26],[14,16,19,26],[19,6,22,4,26,10,23,12]],
	"ledger":[[4,3,24,3,24,25,4,25,4,3],[8,9,10,9],[13,9,20,9],[8,14,10,14],[13,14,20,14],[8,19,10,19],[13,19,20,19]],
	"walk":[[3,14,23,14],[15,6,23,14,15,22]],
	"lock":[[6,12,22,12,22,25,6,25,6,12],[9,12,9,8,11,4,14,3,17,4,19,8,19,12],[14,17,14,20]],
	"bell":[[5,20,8,17,8,11,10,6,14,4,18,6,20,11,20,17,23,20,5,20],[12,23,14,25,16,23]],
	"play":[[9,5,22,14,9,23,9,5]],
	"pause":[[10,5,10,23],[18,5,18,23]],
	"check":[[5,15,11,21,23,7]],
	"close":[[7,7,21,21],[21,7,7,21]],
	"left":[[17,5,8,14,17,23]],
	"right":[[11,5,20,14,11,23]],
	"plus":[[14,5,14,23],[5,14,23,14]],
	"minus":[[5,14,23,14]],
	"lamp":[[10,20,10,17,7,13,7,9,10,5,14,4,18,5,21,9,21,13,18,17,18,20,10,20],[11,23,17,23],[12,26,16,26]],
	"filter":[[3,5,25,5,17,14,17,23,11,25,11,14,3,5]],
	"seat":[[6,4,6,16,20,16,22,24],[6,16,4,24],[20,16,20,12]],
}
func icon(parent,key,x,y,color := MINT,scale_factor := 1.0):
	var canvas := Control.new()
	put(parent,canvas,x,y,28,28)
	canvas.scale = Vector2.ONE*scale_factor
	canvas.draw.connect(func():
		match key:
			"atom":
				for i in 3:
					var pts := PackedVector2Array()
					for j in 49:
						pts.append(Vector2(14,14)+Vector2(13*cos(j*TAU/48),5*sin(j*TAU/48)).rotated(i*PI/3+0.35))
					canvas.draw_polyline(pts,color,1.6,true)
				canvas.draw_circle(Vector2(14,14),2.8,color,true,-1,true)
			"orbit":
				canvas.draw_arc(Vector2(14,14),10,0.15,5.25,36,color,1.8,true)
				canvas.draw_circle(Vector2(14,14),4,color,true,-1,true)
				canvas.draw_circle(Vector2(22,8),2.5,color,true,-1,true)
			"foundry": canvas.draw_circle(Vector2(14,5.5),3.2,color,true,-1,true)
			"bang":
				for i in 8:
					var axis := Vector2.from_angle(PI*i/4)
					canvas.draw_line(Vector2(14,14)+axis*4.5,Vector2(14,14)+axis*(13 if i%2==0 else 9.5),color,2,true)
			"map":
				canvas.draw_arc(Vector2(14,14),11,0.,TAU,48,color,1.8,true)
				var pts := PackedVector2Array()
				for j in 41: pts.append(Vector2(14+4.6*cos(j*TAU/40),14+11*sin(j*TAU/40)))
				canvas.draw_polyline(pts,color,1.6,true)
				canvas.draw_line(Vector2(3,14),Vector2(25,14),color,1.6,true)
			"search":
				canvas.draw_arc(Vector2(12,12),8,0.,TAU,40,color,2.1,true)
				canvas.draw_line(Vector2(18,18),Vector2(25,25),color,2.6,true)
			"pin":
				canvas.draw_arc(Vector2(14,11),7.5,PI*.86,TAU+PI*.14,32,color,1.9,true)
				canvas.draw_polyline(PackedVector2Array([Vector2(7.4,14),Vector2(14,26),Vector2(20.6,14)]),color,1.9,true)
				canvas.draw_circle(Vector2(14,11),2.4,color,true,-1,true)
			"eye":
				var lid := PackedVector2Array()
				for j in 25: lid.append(Vector2(2+j,14-8*sin(j*PI/24)))
				for j in 25: lid.append(Vector2(26-j,14+8*sin(j*PI/24)))
				canvas.draw_polyline(lid,color,1.8,true)
				canvas.draw_circle(Vector2(14,14),3.6,color,true,-1,true)
		for path in ICONS.get(key,[]):
			var points := PackedVector2Array()
			for i in range(0,path.size(),2):
				points.append(Vector2(path[i],path[i+1]))
			canvas.draw_polyline(points,color,2.,true)
			for tip in [points[0],points[-1]]: canvas.draw_circle(tip,1.,color,true,-1,true)
	)
	return canvas

func clear(parent):
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
