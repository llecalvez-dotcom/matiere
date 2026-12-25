extends "res://interface.gd"
const C=preload("campaign.gd")

var state
var rows:Array=[]
var total_label:Label
var tooltip_hint:Label
var goals:Array=[]
var families:=C.NAMES.size() # Familles nommées : celles qu'on connaît, plus la suivante.
const COLUMNS:=[36,290,550,720,890]
const WIDTHS:=[220,200,170,150,190]

func build(economy,leave:Callable,find:Callable):
	state=economy
	Frame.cover(panel(self,0,0,1440,880,Color("0b0f0d"),CLEAR,0))
	var sheet:=screen(self,92,26,1256,828,36,.70)
	label(sheet,"Registre",36,16,400,44,26,WHITE,true)
	total_label=label(sheet,"",300,16,700,44,15,MUTED)
	action(sheet,"Retour à bord",1068,18,160,46,leave,true,16)
	var headings:=["","Envoyés","Objectif","À la main","Automates"]
	for k in headings.size(): label(sheet,headings[k],COLUMNS[k],76,WIDTHS[k],28,14,MUTED,false,0 if k in [0,2] else 2)
	var shown:int=families
	if shown<C.NAMES.size(): label(sheet,"%d famille%s à découvrir" % [C.NAMES.size()-shown,"s" if C.NAMES.size()-shown>1 else ""],82,113+shown*37,600,36,15,FADED)
	for i in shown:
		var y:=113+i*37
		medallion(sheet,i,36,y+2,32,state.credited[i]!="0")
		var known:bool=state.credited[i]!="0" or state.atlas.has(C.NAMES[i]) or i<=state.foundry_rank
		label(sheet,C.NAMES[i] if known else "À découvrir",82,y,210,36,16,WHITE if state.credited[i]!="0" else FADED,known)
		goals.append(gauge(sheet,COLUMNS[2],y+17,WIDTHS[2]-14,4.))
		var cells:Array=[]
		for k in [1,3,4]:
			var cell:=label(sheet,"",COLUMNS[k],y,WIDTHS[k],36,16 if k==1 else 15,WHITE if k==1 else MUTED,k==1,2)
			cell.mouse_filter=MOUSE_FILTER_STOP
			cell.mouse_default_cursor_shape=CURSOR_POINTING_HAND
			cell.gui_input.connect(func(event):
				if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
					DisplayServer.clipboard_set(cell.tooltip_text)
					tooltip_hint.text="Quantité exacte copiée.")
			cells.append(cell)
		rows.append(cells)
		var show:=action(sheet,"Voir",1152,y+3,76,30,find.bind(i),false,14)
		show.disabled=state.bodies[i]=="0"
		show.visible=not show.disabled
		show.tooltip_text="Montrer cette famille dans le ciel"
	tooltip_hint=label(sheet,"",36,787,1300,32,14,MUTED)
	update()

func pretty(digits:String)->String:
	if digits.length()>15: return C.compact(digits)
	var groups:=PackedStringArray()
	var remaining:=digits
	while remaining.length()>3:
		groups.insert(0,remaining.right(3))
		remaining=remaining.left(remaining.length()-3)
	groups.insert(0,remaining)
	return " ".join(groups)

func update():
	total_label.text="%s objets envoyés   ·   %s de l’univers" % [pretty(state.sent),state.progress_text]
	for i in rows.size():
		var quantities:=[state.credited[i],state.manual_sent[i],state.automatic_sent[i]]
		goals[i].set_value(magnitude(state.credited[i],C.TARGETS[i]))
		for j in quantities.size():
			var cell:Label=rows[i][j]
			var digits:String=quantities[j]
			if cell.tooltip_text!=digits:
				cell.tooltip_text=digits
				cell.text=pretty(digits) if digits!="0" else "–"
				cell.add_theme_color_override("font_color",FADED if digits=="0" else WHITE if j==0 else MUTED)
