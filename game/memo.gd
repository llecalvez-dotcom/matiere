extends Control
## Une feuille du laboratoire : le même dessin que dans l'Atlas, ce qu'on y apprend,
## son coût et sa durée. paperwork.gd l'imprime puis la pose sur le bureau.
const PAGE:=Vector2(560,728)
const PAPER:=Color("f3ecdc")
const INK:=Color("1d2420")
const SOFT:=Color("6d756d")
const Plates=preload("plates.gd")
const MARGIN:=36.
const WIDE:=488.
const PICTURE:=Vector2(616,400)*WIDE/616.
static var heavy:SystemFont
static var regular:SystemFont
var spec:={}
var heading:TextParagraph
var reading:TextParagraph

static func fonts():
	if heavy!=null: return
	var model=preload("interface.gd").new() # Mêmes polices que le reste du jeu.
	heavy=model.heavy
	regular=model.regular
	model.free()

## spec : {tag, title, body, plate, facts, cost, time}
func compose(data:Dictionary):
	fonts()
	spec=data
	mouse_filter=MOUSE_FILTER_IGNORE
	var cut:=Plates.new()
	cut.scene=spec.plate
	cut.facts=spec.get("facts",{})
	add_child(cut)
	cut.position=Vector2(MARGIN,168)
	cut.size=Vector2(616,400)
	cut.scale=PICTURE/cut.size
	cut.clip_contents=true
	heading=fit(spec.title,heavy,[46,43,40,37,34,31,28],104.)
	reading=fit(spec.body,regular,[23,22,21,20,19,18,17],112.)
	queue_redraw()

func fit(words:String,font:Font,sizes:Array,tall:float)->TextParagraph:
	var block:=TextParagraph.new()
	for letters in sizes:
		block.clear()
		block.width=WIDE
		block.line_spacing=-2.
		block.add_string(words,font,letters)
		if block.get_size().y<=tall: break
	return block

func _draw():
	draw_rect(Rect2(Vector2.ZERO,PAGE),PAPER)
	if spec.is_empty(): return
	draw_string(heavy,Vector2(MARGIN,42),spec.tag,HORIZONTAL_ALIGNMENT_LEFT,-1,17,SOFT)
	heading.draw(get_canvas_item(),Vector2(MARGIN,106.-heading.get_size().y*.5),INK)
	reading.draw(get_canvas_item(),Vector2(MARGIN,506),Color("3a433d"))
	draw_rect(Rect2(Vector2(MARGIN,168),PICTURE).grow(3.),INK,false,2.)
	if spec.get("cost","")=="": return
	draw_line(Vector2(MARGIN,632),Vector2(MARGIN+WIDE,632),Color(INK,.22),1.5)
	for side in 2:
		var align:=HORIZONTAL_ALIGNMENT_LEFT if side==0 else HORIZONTAL_ALIGNMENT_RIGHT
		draw_string(regular,Vector2(MARGIN,660),["Coût","Durée"][side],align,WIDE,18,SOFT)
		draw_string(heavy,Vector2(MARGIN,694),spec.cost if side==0 else spec.time,align,WIDE,28,INK)
