extends Control
## Une page du livre ancien : titre, planche dessinée ou portrait d'un astre, initiale ornée.
const PAGE:=Vector2(800,1050)
const INK:=Color("26170d")
const RUBRIC:=Color("8b2a1b")
const FADED:=Color(.42,.29,.17,.62)
const PALE:=Color("f0dfb8")
const Woodcuts=preload("woodcuts.gd")
const Plates=preload("plates.gd")
const COLUMN:=616.
const PLATE:=Vector2(616,318)
static var roman_font:SystemFont
static var slanted:SystemFont
static var strong:SystemFont
static var digits:=RegEx.create_from_string("(\\d) (\\d)") # « 67 800 » ne se coupe ni ne s'étire.
var spec:={}
var plate:=PLATE # Taille de l'image de cette page.
var top:=172.
var clear:=Rect2() # Portrait : ses couleurs restent intactes sur le parchemin (0 à 1).
var left:=0.
var text:TextParagraph
var body_top:=0.
var leading:=36.
var initial:=""
var body_size:=26

static func family(italic:=false,weight:=400)->SystemFont:
	var font:=SystemFont.new()
	font.font_names=PackedStringArray(["Hoefler Text","Iowan Old Style","Palatino","Palatino Linotype","Book Antiqua","Georgia","Times New Roman"])
	font.font_italic=italic
	font.font_weight=weight
	return font

static func fonts():
	if roman_font!=null: return
	roman_font=family()
	slanted=family(true)
	strong=family(false,700)

static func roman(value:int)->String:
	var out:=""
	for pair in [[100,"C"],[90,"XC"],[50,"L"],[40,"XL"],[10,"X"],[9,"IX"],[5,"V"],[4,"IV"],[1,"I"]]:
		while value>=pair[0]:
			out+=pair[1]
			value-=pair[0]
	return out

func compose(data:Dictionary):
	fonts()
	spec=data
	mouse_filter=MOUSE_FILTER_IGNORE
	# La marge du pli est plus large : la page y plonge.
	left=80. if spec.get("side",0)==0 else 104.
	top=204. if spec.has("date") else 172.
	var drawn:bool=spec.has("plate") and Plates.new_has(spec.plate)
	plate=Vector2(COLUMN,400.) if drawn else PLATE
	if spec.has("body"):
		var body:String=spec.body
		for mark in [":",";","?","!"]: body=body.replace(" "+mark,"\u202f"+mark)
		body=digits.sub(body,"$1\u202f$2",true)
		initial=body.left(1)
		# Un portrait prend toute la place que le texte lui laisse.
		for tall in ([460.,430.,400.,370.,344.,318.] if spec.has("picture") else [plate.y]):
			plate.y=tall
			body_top=top+plate.y+58.
			if settle(body,[29,28,27,26,25,24] if tall>318. else [27,26,25,24,23,22,21]): break
	if spec.has("plate"): draw_plate(Plates.new() if drawn else Woodcuts.new())
	elif spec.has("picture"): hang(spec.picture)
	queue_redraw()

# Le texte se serre un peu s'il le faut, sans jamais sortir de la page.
func settle(body:String,sizes:Array)->bool:
	for attempt in sizes:
		body_size=attempt
		leading=roundf(attempt*1.38)
		lay(body)
		if body_top+text.get_line_count()*leading<972.: return true
	return false

func draw_plate(cut:Control):
	cut.scene=spec.plate
	cut.facts=spec.get("facts",{})
	add_child(cut)
	cut.position=Vector2(left,top)
	cut.size=plate
	cut.clip_contents=true

# Un astre : l'image telle quelle, sur le noir du ciel.
func hang(path:String):
	var night:=ColorRect.new()
	night.color=Color.BLACK
	add_child(night)
	var image:=TextureRect.new()
	var cut:=AtlasTexture.new()
	cut.atlas=load(path)
	# Certains clichés gardent un filet clair ou une date au bord : on les rogne.
	var inset:float=0. if not spec.get("photo",false) else cut.atlas.get_width()*(.034 if path.ends_with("sun.jpg") else .005)
	cut.region=Rect2(Vector2.ZERO,cut.atlas.get_size()).grow(-inset)
	image.texture=cut
	image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	var wide:float=cut.region.size.aspect()
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED if wide>1.2 or path.ends_with("ngc1232.jpg") else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.clip_contents=true
	if spec.get("photo",false) and not path.ends_with("ngc1232.jpg"):
		var skin:=ShaderMaterial.new()
		skin.shader=preload("photo.gdshader")
		var whole:Vector2=cut.atlas.get_size()
		skin.set_shader_parameter("region",Vector4(cut.region.position.x/whole.x,cut.region.position.y/whole.y,cut.region.size.x/whole.x,cut.region.size.y/whole.y))
		skin.set_shader_parameter("feather",.13 if path.ends_with("sun.jpg") else 0.)
		image.material=skin
	add_child(image)
	for item in [night,image]:
		item.mouse_filter=MOUSE_FILTER_IGNORE
		item.position=Vector2(left,top)
		item.size=plate
	clear=Rect2(Vector2(left,top)/PAGE,plate/PAGE)

func lay(body:String):
	text=TextParagraph.new()
	text.width=COLUMN
	text.alignment=HORIZONTAL_ALIGNMENT_FILL
	var letter:=strong.get_string_size(initial,HORIZONTAL_ALIGNMENT_LEFT,-1,40)
	var tall:=roman_font.get_height(body_size)*3.-6.
	text.set_dropcap(initial,strong,40,Rect2(0,0,leading*3.+6.-letter.x,tall-letter.y))
	text.add_string(body.substr(1).strip_edges(),roman_font,body_size)

func centred(words:String,y:float,font:Font,largest:int,color:Color,width:=COLUMN):
	var chosen:=largest
	while chosen>14 and font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,chosen).x>width: chosen-=1
	draw_string(font,Vector2(left+COLUMN*.5-width*.5,y),words,HORIZONTAL_ALIGNMENT_CENTER,width,chosen,color)

func _draw():
	if spec.is_empty() or roman_font==null: return
	# Réglure du copiste, presque effacée.
	var rule:=Color(.55,.30,.20,.17)
	for x in [left-13.,left-9.,left+COLUMN+9.]: draw_line(Vector2(x,18),Vector2(x,PAGE.y-18),rule,1.,true)
	for y in [78.,PAGE.y-66.]: draw_line(Vector2(20,y),Vector2(PAGE.x-20,y),rule,1.,true)
	# Titre courant et numéro de feuillet, au bord libre.
	centred(spec.get("chapter",""),62,slanted,22,Color(INK,.70))
	var number:=roman(spec.get("folio",0))
	if number!="":
		var outer:bool=spec.get("side",0)==0
		draw_string(roman_font,Vector2(left if outer else left+COLUMN-120.,62),number,HORIZONTAL_ALIGNMENT_LEFT if outer else HORIZONTAL_ALIGNMENT_RIGHT,120,24,RUBRIC)
	if spec.get("mode","")=="title": return title_page()
	if spec.get("mode","")=="faded": return faded_page()
	if spec.get("mode","")=="blank": return blank_page()
	centred(spec.title,138,strong,44,INK)
	if spec.has("date"): centred(spec.date,177,slanted,25,RUBRIC)
	frame(Rect2(Vector2(left,top),plate))
	centred(spec.get("caption",""),top+plate.y+33.,slanted,20,Color(INK,.80))
	if text!=null:
		var indent:=text.get_dropcap_size().x
		var tall:=3 # La lettrine occupe trois lignes, quelle que soit la police.
		for i in text.get_line_count():
			text.draw_line(get_canvas_item(),Vector2(left+(indent if i<tall else 0.),body_top+i*leading),i,INK)
		drop_letter(Rect2(left,body_top+3.,leading*3.-5.,leading*3.-5.))
		var bottom:=body_top+text.get_line_count()*leading
		if bottom<900.: flourish(Vector2(left+COLUMN*.5,(bottom+990.)*.5+4.),minf(1.,(990.-bottom)/120.))
	centred(spec.get("source",""),1012,slanted,17,Color(INK,.62))

func frame(area:Rect2):
	draw_rect(area.grow(5.),INK,false,2.6,true)
	draw_rect(area.grow(1.),INK,false,1.,true)

# Lettre claire sur un carré rouge, entourée de rinceaux.
func drop_letter(area:Rect2):
	draw_rect(area,RUBRIC)
	draw_rect(area.grow(-4.),PALE,false,1.4,true)
	var c:=area.get_center()
	var r:=area.size.x*.5-9.
	for k in 4:
		var turn:=PI*.5*k+PI*.25
		var at:=c+Vector2.from_angle(turn)*r*1.02
		var curl:=PackedVector2Array()
		for i in 26:
			var t:=i/25.
			curl.append(at+Vector2.from_angle(turn+PI*.6+t*TAU*1.25)*lerpf(r*.40,1.5,t))
		draw_polyline(curl,Color(PALE,.72),1.5,true)
	var accent:bool=initial in ["À","É","È","Ê"]
	var size_at:=int(area.size.y*(.76 if accent else .92))
	var wide:=strong.get_string_size(initial,HORIZONTAL_ALIGNMENT_LEFT,-1,size_at)
	draw_string(strong,Vector2(c.x-wide.x*.5,c.y+strong.get_ascent(size_at)*.5-size_at*(.0 if accent else .085)),initial,HORIZONTAL_ALIGNMENT_LEFT,-1,size_at,PALE)

func flourish(at:Vector2,scale_to:=1.):
	for side in [-1.,1.]:
		var wave:=PackedVector2Array()
		for i in 50:
			var t:=i/49.
			wave.append(at+Vector2(side*(16.+t*122.),sin(t*TAU*1.15)*13.*(1.-t*.8))*scale_to)
		draw_polyline(wave,Color(INK,.72),2.2*scale_to,true)
		var curl:=PackedVector2Array()
		for i in 30:
			var t:=i/29.
			curl.append(at+(Vector2(side*52.,-7.)+Vector2.from_angle(side*t*TAU*1.2-PI*.5)*lerpf(15.,2.,t))*scale_to)
		draw_polyline(curl,Color(INK,.60),1.6*scale_to,true)
	Woodcuts.star(self,at,13.*scale_to,RUBRIC,8)

func title_page():
	Woodcuts.star(self,Vector2(left+COLUMN*.5,150),26,RUBRIC,12)
	centred("ATLAS",310,strong,118,INK)
	centred("où l’on trouve",372,slanted,29,Color(INK,.85))
	centred("Toute l’histoire du monde",432,strong,45,RUBRIC)
	centred("depuis son premier instant,",484,slanted,30,Color(INK,.9))
	centred("avec la figure de ses astres,",524,slanted,30,Color(INK,.9))
	centred("la vie des étoiles et les lois qui les tiennent",564,slanted,30,Color(INK,.9))
	flourish(Vector2(left+COLUMN*.5,640))
	centred("Recopié de main en main",742,roman_font,25,INK)
	centred("depuis les tablettes d’Uruk,",776,roman_font,25,INK)
	centred("et porté hors de l’Ancien Monde",810,roman_font,25,INK)
	centred("à bord de l’Arche",844,roman_font,25,INK)
	centred(spec.get("source",""),960,slanted,23,RUBRIC)

# L'encre est partie : il reste le creux des lignes et une promesse.
func faded_page():
	centred(spec.title,138,strong,44,Color(.50,.36,.22,.40))
	centred(spec.get("date",""),177,slanted,25,Color(.60,.32,.22,.40))
	var ghost:=Color(.50,.36,.22,.26)
	draw_rect(Rect2(left-4,200,COLUMN+8,PLATE.y+8),ghost,false,2.,true)
	var random:=RandomNumberGenerator.new()
	random.seed=hash(spec.title)
	for i in 13:
		var y:=594.+i*32.
		if absf(y-778.)<75.: continue
		var x:=left
		while x<left+COLUMN*(1. if i<12 else .5):
			var word:=random.randf_range(18.,74.)
			var trace:=PackedVector2Array()
			for k in 9: trace.append(Vector2(minf(x+word*k/8.,left+COLUMN),y+random.randf_range(-4.,4.)))
			draw_polyline(trace,ghost,2.4,true)
			x+=word+11.
	centred("L’encre reviendra",768,slanted,31,RUBRIC)
	centred(spec.get("promise",""),806,slanted,27,Color(INK,.86))

func blank_page():
	centred(spec.get("title","Page à écrire"),470,slanted,34,Color(INK,.62))
	centred(spec.get("promise","Elle se remplira avec tes découvertes."),514,slanted,24,Color(INK,.55))
	flourish(Vector2(left+COLUMN*.5,590),.9)
