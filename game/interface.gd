extends Control
## Langage visuel commun : verre dépoli, boutons en pilule, peu de texte.
## Le sauge sert à agir et à suivre une progression, le sable signale un rang ou
## une action sur place, l'abricot ce qui manque. Rien d'autre n'est coloré.

const Frame = preload("frame.gd")
const WHITE = Color("f7f6f1")
const MUTED = Color("c9d3cd")
const SAGE = Color("b4cfb9")
const SAGE_UP = Color("cbe0ce")
const DIM = Color(1,1,1,.11)
const BG = Color("161d1b")
const TILE = Color(1,1,1,.055)
const TILE_UP = Color(1,1,1,.12)
const WELL = Color(0,0,0,.22)
const CHOSEN = Color(.706,.812,.725,.24)
const CHOSEN_UP = Color(.706,.812,.725,.34)
const FADED = Color("9aa6a0")
const INK = Color("14241b")
const CLEAR = Color(0,0,0,0)
const GOLD = Color("eab48c")
const SAND = Color("e3d0a8")
const LACQUER = Color("c8372b")
const PLURALS := ["Débris","Astéroïdes","Comètes","Satellites naturels","Planètes rocheuses","Sous-Neptunes","Géantes gazeuses","Naines rouges","Étoiles orangées","Étoiles solaires","Étoiles massives","Naines blanches","Étoiles à neutrons","Trous noirs stellaires","Nébuleuses planétaires","Systèmes stellaires","Galaxies","Amas de galaxies"]
var regular:Font = type(false)
var heavy:Font = type(true)
var portraits:Node # Images des 18 familles, partagées par tous les écrans.

## Police du système, précédée de nos exposants : la sienne n'en a qu'une partie, et les
## puissances de dix se confondaient. Voir tools/exposants.py.
static var typefaces := {}
static func type(bold:bool)->Font:
	if typefaces.has(bold): return typefaces[bold]
	var body := SystemFont.new()
	body.font_names = PackedStringArray(["Avenir Next","Segoe UI","Helvetica Neue","Arial"])
	body.font_weight = 650 if bold else 500
	var face := FontVariation.new()
	face.base_font = preload("res://exposants_gras.ttf") if bold else preload("res://exposants.ttf")
	face.fallbacks = [body]
	typefaces[bold] = face
	return face

# Bulles d'aide du système, au même style que les panneaux.
func tip_theme() -> Theme:
	var look := Theme.new()
	var pill := box(Color(BG,.96),DIM,12)
	pill.content_margin_left = 14
	pill.content_margin_right = 14
	pill.content_margin_top = 7
	pill.content_margin_bottom = 7
	look.set_stylebox("panel","TooltipPanel",pill)
	look.set_font("font","TooltipLabel",regular)
	look.set_font_size("font_size","TooltipLabel",14)
	look.set_color("font_color","TooltipLabel",WHITE)
	return look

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

# Panneau de verre dépoli. La vitre est un enfant interne : elle suit la taille,
# la visibilité et la transparence du panneau, et `clear` ne l'efface pas.
func screen(parent,x,y,w,h,radius := 28,opacity := .60) -> Panel:
	var face := panel(parent,x,y,w,h,CLEAR,CLEAR,radius)
	frost(face,radius,opacity)
	return face

# Les graphismes légers remplacent le verre dépoli par une teinte unie.
static var plain_glass := false
static func glass_shader() -> Shader:
	return preload("glass_plain.gdshader") if plain_glass else preload("frost.gdshader")

func frost(face:Control,radius := 28,opacity := .60):
	var pane := ColorRect.new()
	pane.mouse_filter = MOUSE_FILTER_IGNORE
	pane.material = ShaderMaterial.new()
	pane.material.shader = glass_shader()
	pane.add_to_group("glass")
	pane.material.set_shader_parameter("tint",Color(Color("18201d"),opacity))
	pane.show_behind_parent = true
	face.add_child(pane,false,Node.INTERNAL_MODE_FRONT)
	var fit := func():
		pane.size = face.size
		pane.material.set_shader_parameter("extent",face.size)
		pane.material.set_shader_parameter("radius",minf(radius,minf(face.size.x,face.size.y)*.5))
	fit.call()
	face.resized.connect(fit)

# Bouton posé directement sur la scène : même verre que les panneaux.
func floating(parent,x,y,w,h,callback:Callable,radius := 28) -> Button:
	var btn := action(parent,"",x,y,w,h,callback)
	dress(btn,CLEAR,Color(1,1,1,.10),CLEAR,WHITE,radius)
	frost(btn,radius)
	return btn

# Fond de bouton : dégradé vertical et liseré éclairé par le haut.
class Soft extends StyleBox:
	var top:Color
	var bottom:Color
	var rim:Color
	var radius:float
	func _init(from := Color.WHITE,to := Color.WHITE,line := Color.WHITE,corner := 22.):
		top = from
		bottom = to
		rim = line
		radius = corner
	func _draw(item:RID,rect:Rect2):
		if (top.a<=0. and rim.a<=0.) or rect.size.x<2. or rect.size.y<2.: return
		var r := minf(radius,minf(rect.size.x,rect.size.y)*.5)
		var points := PackedVector2Array([rect.get_center()])
		var fill := PackedColorArray([top.lerp(bottom,.5)])
		var edge := PackedVector2Array()
		var lines := PackedColorArray()
		var inner := rect.grow(-.6)
		for corner in 4:
			var center := Vector2(rect.end.x-r if corner in [0,3] else rect.position.x+r,rect.end.y-r if corner<2 else rect.position.y+r)
			for k in 11:
				var way := Vector2.from_angle(PI*.5*(corner+k/10.))
				var at := center+way*(r-.6)
				var share := clampf((at.y-rect.position.y)/rect.size.y,0.,1.)
				points.append(at)
				fill.append(top.lerp(bottom,share))
				edge.append(at.clamp(inner.position,inner.end))
				lines.append(Color(rim,rim.a*lerpf(1.,.38,share)))
		var order := PackedInt32Array()
		var count := points.size()-1
		for i in count: order.append_array([0,1+i,1+(i+1)%count])
		if top.a>0. or bottom.a>0.: RenderingServer.canvas_item_add_triangle_array(item,order,points,fill)
		edge.append(edge[0])
		lines.append(lines[0])
		# Le trait adouci sert aussi d'anticrénelage au remplissage.
		if rim.a>0.: RenderingServer.canvas_item_add_polyline(item,edge,lines,1.1,true)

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

# Une ligne qui doit tenir : elle rapetisse un peu, puis finit par « … ».
func fit_line(target:Label,text:String,width:float,largest:int,smallest:=12):
	var font:=target.get_theme_font("font")
	var chosen:=largest
	while chosen>smallest and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,chosen).x>width: chosen-=1
	target.add_theme_font_size_override("font_size",chosen)
	target.clip_text=true
	target.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	target.text=text
	target.size.x=width

func text_height(content:String,width:float,font_size:int) -> float:
	# Un Label ajoute 3 points entre deux lignes ; sans eux, la dernière était coupée.
	var tall:=regular.get_multiline_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,width,font_size).y
	return tall+3.*roundf(tall/regular.get_height(font_size)-1.)+font_size*.45

func soft(color:Color,border:Color,radius) -> Soft:
	var bright := color.a>.8 and color.get_luminance()>.35
	if bright: return Soft.new(color.lightened(.26),color.darkened(.10),Color(1,1,1,.75),radius)
	return Soft.new(Color(color,color.a*1.25),Color(color,color.a*.80),border,radius)

func dress(btn:Button,base:Color,hover:Color,border:Color,ink:Color,radius := 22):
	btn.add_theme_stylebox_override("normal",soft(base,border,radius))
	btn.add_theme_stylebox_override("hover",soft(hover,Color(1,1,1,.42) if hover.a<.8 else border,radius))
	btn.add_theme_stylebox_override("pressed",soft(base.darkened(.14) if base.a>.8 else Color(1,1,1,.07),border,radius))
	btn.add_theme_stylebox_override("disabled",soft(Color(1,1,1,.035),Color(1,1,1,.08),radius))
	for state in ["font_color","font_pressed_color","font_hover_color","font_focus_color","font_hover_pressed_color"]:
		btn.add_theme_color_override(state,ink)
	btn.add_theme_color_override("font_disabled_color",FADED)

func action(parent,content,x,y,w,h,callback: Callable,primary := false,font_size := 17) -> Button:
	var btn := Button.new()
	btn.text = content
	if primary:
		dress(btn,SAGE,SAGE_UP,CLEAR,INK)
		btn.set_meta("main",true) # Entrée l'actionne aussi.
	else: dress(btn,Color(1,1,1,.085),Color(1,1,1,.15),Color(1,1,1,.26),WHITE)
	btn.add_theme_font_override("font",heavy)
	btn.add_theme_font_size_override("font_size",font_size)
	btn.focus_mode = FOCUS_NONE
	btn.pressed.connect(callback)
	put(parent,btn,x,y,w,h)
	btn.mouse_filter = MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	return btn

# Bouton sans texte, à remplir : tuile, ligne de liste, emplacement de la barre.
func tile(parent,x,y,w,h,callback:Callable,chosen := false,radius := 18) -> Button:
	var btn := action(parent,"",x,y,w,h,callback)
	mark(btn,chosen,radius)
	return btn

func mark(btn:Button,chosen:bool,radius := 18):
	if chosen: dress(btn,CHOSEN,CHOSEN_UP,Color(SAGE,.85),WHITE,radius)
	else: dress(btn,TILE,TILE_UP,Color(1,1,1,.13),WHITE,radius)

# Bouton rond.
func icon_action(parent,key:String,x,y,size,callback:Callable,hint := "",primary := false) -> Button:
	var btn := action(parent,"",x,y,size,size,callback,primary)
	icon(btn,key,size*.5-13.,size*.5-13.,INK if primary else WHITE,.93)
	btn.tooltip_text = hint
	return btn

# Choix exclusif : un seul segment allumé.
func segments(parent,options:Array,chosen,x,y,w,h,callback:Callable,font_size := 16) -> Array:
	panel(parent,x,y,w,h,WELL,CLEAR,int(h/2.))
	var buttons:Array = []
	var width := (float(w)-6.)/options.size()
	for i in options.size():
		var value = options[i][0]
		var btn := action(parent,options[i][1],x+3+i*width,y+3,width,h-6,callback.bind(value),false,font_size)
		var active:bool = value==chosen
		dress(btn,SAGE if active else CLEAR,SAGE_UP if active else TILE_UP,CLEAR,INK if active else WHITE,int(h/2.-3.))
		buttons.append(btn)
	return buttons

func keycap(parent,content:String,x,y,w := 34.,h := 30.):
	var cap := panel(parent,x,y,w,h,TILE_UP,Color(1,1,1,.22),10)
	label(cap,content,0,0,w,h,14,WHITE,true,1)

class Gauge extends Control:
	var value := 0.
	var color := SAGE
	func set_value(next:float,tint = null):
		next = clampf(next,0.,1.)
		if tint!=null and tint!=color:
			color = tint
			queue_redraw()
		if absf(next-value)<.0004: return
		value = next
		queue_redraw()
	func bar(width:float,tint:Color):
		var shape := StyleBoxFlat.new()
		shape.bg_color = tint
		shape.set_corner_radius_all(ceili(size.y*.5))
		draw_style_box(shape,Rect2(0.,0.,maxf(width,size.y),size.y))
	func _draw():
		bar(size.x,Color(1,1,1,.13))
		if value>.0005: bar(size.x*value,color)

func gauge(parent,x,y,w,h := 6.,value := 0.,color := SAGE) -> Gauge:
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
			draw_circle(Vector2(step*(i+.5),size.y*.5),minf(step*.36,size.y*.5),SAND if on else Color(1,1,1,.24),on,-1. if on else 1.4,true)

func pips(parent,x,y,w,count:int,filled:int,h := 9.) -> Pips:
	var child := Pips.new()
	child.count = count
	child.filled = filled
	return put(parent,child,x,y,w,h)

# Portrait rond d'une famille, avec une couronne de progression.
func medallion(parent,kind:int,x,y,size,known := true,arc := 0.,arc_color := SAGE,rim := Color(1,1,1,.30)) -> TextureRect:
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

func set_medallion(child:TextureRect,known:bool,arc := 0.,arc_color := SAGE,rim := Color(1,1,1,.30)):
	var skin:ShaderMaterial = child.material
	skin.set_shader_parameter("lit",1. if known else 0.)
	skin.set_shader_parameter("arc",clampf(arc,0.,1.))
	skin.set_shader_parameter("arc_color",arc_color)
	skin.set_shader_parameter("rim",rim if known else Color(1,1,1,.12))

# Les 18 familles en vignettes. Une famille absente de l'univers reste éteinte.
func family_grid(parent,x,y,columns:int,cell_w:float,cell_h:float,size:float,quantities:Array,chosen:int,callback:Callable) -> Array:
	var rules = preload("campaign.gd")
	var buttons:Array = []
	for i in quantities.size():
		var present:bool = quantities[i]!="0"
		var btn := tile(parent,x+(i%columns)*cell_w,y+floorf(float(i)/columns)*cell_h,cell_w-6.,cell_h-6.,callback.bind(i),i==chosen,12)
		btn.disabled = not present
		btn.tooltip_text = "%s   ·   %s" % [PLURALS[i],rules.compact(quantities[i])]
		medallion(btn,i,(cell_w-6.-size)*.5,6,size,present,0.,SAGE,SAGE if i==chosen else Color(1,1,1,.30))
		if cell_h>size+34.:
			var title := paragraph(btn,PLURALS[i],2,size+6.,cell_w-10.,44,14,WHITE if present else FADED)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			fit_line(label(btn,"",2,size+50.,cell_w-10.,18,14,SAGE if present else FADED,true,1),amount(quantities[i]) if present else "—",cell_w-10.,13,10)
		buttons.append(btn)
	return buttons

# Quantité exacte et lisible : 6 577, puis 1,2 × 10¹² au-delà du million.
func amount(quantity:String) -> String:
	if quantity.length()>6: return preload("campaign.gd").compact(quantity)
	return quantity.insert(quantity.length()-3," ") if quantity.length()>3 else quantity

func counted(quantity:String,kind:int) -> String:
	var rules = preload("campaign.gd")
	var name_of:String=rules.NAMES[kind] if quantity in ["0","1"] else PLURALS[kind]
	return "%s %s" % [amount(quantity),name_of.left(1).to_lower()+name_of.substr(1)]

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
	"scatter":[[3,6,11,3,14,11,6,14,3,6],[17,4,25,6,23,14,15,12,17,4],[8,18,16,16,18,24,10,26,8,18]],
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
	"shield":[[14,3,24,7,24,14,21,20,14,25,7,20,4,14,4,7,14,3],[9,14,13,18,19,10]],
	"dodge":[[3,20,9,20,19,8,25,8],[20,3,25,8,20,13],[4,8,8,8],[4,13,7,13]],
	"aim":[[14,2,14,9],[14,19,14,26],[2,14,9,14],[19,14,26,14]],
	"wrench":[[5,24,16,13],[16,13,15,8,19,4,22,4,19,8,21,10,25,7,25,10,21,14,16,13]],
	"left":[[17,5,8,14,17,23]],
	"right":[[11,5,20,14,11,23]],
	"plus":[[14,5,14,23],[5,14,23,14]],
	"minus":[[5,14,23,14]],
	"lamp":[[10,20,10,17,7,13,7,9,10,5,14,4,18,5,21,9,21,13,18,17,18,20,10,20],[11,23,17,23],[12,26,16,26]],
	"filter":[[3,5,25,5,17,14,17,23,11,25,11,14,3,5]],
	"badge":[[14,2,17.4,10.2,26,10.9,19.4,16.5,21.5,25,14,20.4,6.5,25,8.6,16.5,2,10.9,10.6,10.2,14,2]],
	"seat":[[6,4,6,16,20,16,22,24],[6,16,4,24],[20,16,20,12]],
}
func icon(parent,key,x,y,color := SAGE,scale_factor := 1.0):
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
