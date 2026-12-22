extends "res://interface.gd"
const C=preload("campaign.gd")

var state
var rows:Array=[]
var total_label:Label
var tooltip_hint:Label
var goals:Array=[]
const COLUMNS:=[24,230,440,560,680,860,1050]
const WIDTHS:=[200,190,150,110,170,180,190]

func build(economy,leave:Callable,find:Callable):
	state=economy
	panel(self,0,0,1440,880,Color("060b0e"),CLEAR,0)
	var sheet:=screen(self,40,26,1360,828,7,20)
	var disc:=panel(sheet,20,15,48,48,TILE_UP,CLEAR,24)
	icon(disc,"ledger",10,10,MINT,1.)
	label(sheet,"Registre des lancements",82,12,560,32,24,WHITE,true)
	total_label=label(sheet,"",82,43,900,24,15,MINT)
	action(sheet,"Retour à bord",1180,18,160,44,leave,true,16)
	var headings:=["Famille","Envoyés en tout","Objectif de la mission","À la main","Automates","Ancien historique","Ciel actuel"]
	for k in headings.size(): label(sheet,headings[k],COLUMNS[k],78,WIDTHS[k],28,13,MUTED,true,0 if k in [0,2] else 2)
	panel(sheet,16,108,1328,1,DIM,CLEAR,0)
	for i in C.NAMES.size():
		var y:=113+i*37
		if i%2==0: panel(sheet,16,y,1328,36,Color("162024"),CLEAR,9)
		medallion(sheet,i,24,y+3,30,state.credited[i]!="0")
		label(sheet,C.NAMES[i],64,y,210,36,16,WHITE if state.credited[i]!="0" else MUTED,true)
		goals.append(gauge(sheet,COLUMNS[2],y+16,WIDTHS[2]-14,6.,0.,BRASS))
		var cells:Array=[]
		for k in [1,3,4,5,6]:
			var cell:=label(sheet,"",COLUMNS[k],y,WIDTHS[k],36,16 if k==1 else 15,MINT if k==1 else Color("d3dbd9"),k==1,2)
			cell.mouse_filter=MOUSE_FILTER_STOP
			cell.mouse_default_cursor_shape=CURSOR_POINTING_HAND
			cell.gui_input.connect(func(event):
				if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
					DisplayServer.clipboard_set(cell.tooltip_text)
					tooltip_hint.text="Quantité exacte copiée.")
			cells.append(cell)
		rows.append(cells)
		var show:=action(sheet,"Voir",1262,y+3,76,30,find.bind(i),false,14)
		show.disabled=state.bodies[i]=="0"
		show.tooltip_text="Montrer cette famille dans le ciel"
	tooltip_hint=label(sheet,"« Voir » illumine la famille dans ton ciel. Clique sur un nombre pour copier la quantité exacte.",24,787,1300,32,14,MUTED)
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
	total_label.text="%s objets envoyés depuis le départ   ·   %s dans le ciel actuel" % [pretty(state.sent),pretty(state.cycle_count)]
	for i in rows.size():
		var quantities:=[state.credited[i],state.manual_sent[i],state.automatic_sent[i],state.legacy_sent[i],state.bodies[i]]
		goals[i].set_value(magnitude(state.credited[i],C.TARGETS[i]))
		for j in quantities.size():
			var cell:Label=rows[i][j]
			var digits:String=quantities[j]
			if cell.tooltip_text!=digits:
				cell.tooltip_text=digits
				cell.text=pretty(digits)
