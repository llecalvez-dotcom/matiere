extends "res://interface.gd"
const C=preload("campaign.gd")

var state
var rows:Array=[]
var total_label:Label
var tooltip_hint:Label

func build(economy,leave:Callable):
	state=economy
	panel(self,0,0,1440,880,Color("f7f9fa"),CLEAR,0)
	label(self,"Registre des lancements",40,19,850,55,34,WHITE,true)
	action(self,"Retour   L",1190,25,210,48,leave,true)
	total_label=label(self,"",40,76,1110,39,19,MINT,true)
	var headings:=["Objet","Total cumulé","Manuel","Automatique","Ancien historique","Cycle actuel"]
	var columns:=[40,320,535,735,935,1163]
	var widths:=[270,210,190,190,220,237]
	for i in headings.size():
		label(self,headings[i],columns[i],121,widths[i],33,15,MUTED,true,0 if i==0 else 2)
	panel(self,40,155,1360,1,DIM,CLEAR,0)
	for i in C.NAMES.size():
		var y:=163+i*32
		if i%2==0: panel(self,39,y,1361,31,Color("eaf0f2"),CLEAR,5)
		label(self,C.NAMES[i],49,y,260,31,17,WHITE,true)
		var cells:Array=[]
		for j in range(1,6):
			var cell:=label(self,"",columns[j],y,widths[j],31,16,MINT if j==1 else WHITE,j==1,2)
			cell.mouse_filter=MOUSE_FILTER_STOP
			cell.mouse_default_cursor_shape=CURSOR_POINTING_HAND
			cell.gui_input.connect(func(event):
				if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
					DisplayServer.clipboard_set(cell.tooltip_text)
					tooltip_hint.text="Quantité exacte copiée dans le presse-papiers.")
			cells.append(cell)
		rows.append(cells)
	tooltip_hint=label(self,"Clique sur un nombre pour le copier exactement. Les lancements antérieurs à cette version sont comptés dans l’ancien historique.",40,755,1360,46,16,MUTED)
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
	total_label.text="%s objets envoyés depuis le départ  ·  %s dans le cycle actuel" % [pretty(state.sent),pretty(state.cycle_count)]
	for i in rows.size():
		var quantities:=[state.credited[i],state.manual_sent[i],state.automatic_sent[i],state.legacy_sent[i],state.bodies[i]]
		for j in quantities.size():
			var cell:Label=rows[i][j]
			var digits:String=quantities[j]
			if cell.tooltip_text!=digits:
				cell.tooltip_text=digits
				cell.text=pretty(digits)
