extends Control

const WHITE = Color("27343c")
const MUTED = Color("667780")
const MINT = Color("237e83")
const DIM = Color("dce3e6")
const BG = Color("fafbfc")
const INK = Color("ffffff")
const CLEAR = Color(0,0,0,0)
const GOLD = Color("b66d32")
var regular := SystemFont.new()
var heavy := SystemFont.new()

func _init():
	regular.font_names = PackedStringArray(["Avenir Next","Segoe UI","Helvetica Neue"])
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
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	return style

func panel(parent,x,y,w,h,color := BG,border := DIM,radius := 16) -> Panel:
	var child := Panel.new()
	child.add_theme_stylebox_override("panel",box(color,border,radius))
	return put(parent,child,x,y,w,h)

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

func action(parent,content,x,y,w,h,callback: Callable,primary := false,font_size := 17) -> Button:
	var btn := Button.new()
	btn.text = content
	btn.add_theme_stylebox_override("normal",box(MINT if primary else Color("edf0f2"),MINT if primary else Color("d7dfe3"),10))
	btn.add_theme_stylebox_override("hover",box(Color("369b9e") if primary else Color("e0e9eb"),MINT,10))
	btn.add_theme_stylebox_override("pressed",box(Color("176267") if primary else Color("d2e0e2"),MINT,10))
	btn.add_theme_stylebox_override("disabled",box(Color("eff1f2"),Color("e5e9ec"),10))
	for state in ["font_color","font_pressed_color","font_hover_color"]:
		btn.add_theme_color_override(state,INK if primary else WHITE)
	btn.add_theme_color_override("font_disabled_color",Color("82929e"))
	btn.add_theme_font_override("font",heavy)
	btn.add_theme_font_size_override("font_size",font_size)
	btn.focus_mode = FOCUS_NONE
	btn.pressed.connect(callback)
	put(parent,btn,x,y,w,h)
	btn.mouse_filter = MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	return btn

func icon(parent,key,x,y,color := MINT,scale_factor := 1.0):
	var canvas := Control.new()
	put(parent,canvas,x,y,28,28)
	canvas.scale = Vector2.ONE*scale_factor
	canvas.draw.connect(func():
		var paths := []
		match key:
			"atom":
				for i in 3:
					var pts := PackedVector2Array()
					for j in 49:
						pts.append(Vector2(14,14)+Vector2(14*cos(j*TAU/48),5*sin(j*TAU/48)).rotated(i*PI/3+0.35))
					canvas.draw_polyline(pts,color,1.5,true)
				canvas.draw_circle(Vector2(14,14),2.6,color)
			"bolt": paths = [[16,2,5,16,13,16,11,26,23,11,15,11,16,2]]
			"orbit":
				canvas.draw_arc(Vector2(14,14),10,0.15,5.25,36,color,1.7,true)
				canvas.draw_circle(Vector2(14,14),4,color,true,-1,true)
				canvas.draw_circle(Vector2(22,8),2.5,color,true,-1,true)
			"lab": paths = [[9,3,19,3],[11,4,11,11,4,23,5,25,23,25,24,23,17,11,17,4],[8,17,20,17]]
			"atlas": paths = [[14,7,9,4,2,4,2,22,9,22,14,25,19,22,26,22,26,4,19,4,14,7,14,25]]
			"bang":
				for i in 8:
					var axis := Vector2.from_angle(PI*i/4)
					canvas.draw_line(Vector2(14,14)+axis*4,Vector2(14,14)+axis*(13 if i%2==0 else 9),color,2,true)
			"settings": paths = [[3,7,8,7],[13,7,25,7],[3,15,16,15],[21,15,25,15],[3,23,6,23],[11,23,25,23],[8,4,8,10,13,10,13,4,8,4],[16,12,16,18,21,18,21,12,16,12],[6,20,6,26,11,26,11,20,6,20]]
			"cube": paths = [[14,1,26,8,26,21,14,27,2,21,2,8,14,1],[2,8,14,15,26,8],[14,15,14,27]]
			"layers": paths = [[2,9,14,2,26,9,14,15,2,9],[2,14,14,20,26,14],[2,19,14,25,26,19]]
			"launch": paths = [[3,13,25,3,16,25,12,16,3,13],[12,16,25,3]]
		for path in paths:
			var points := PackedVector2Array()
			for i in range(0,path.size(),2):
				points.append(Vector2(path[i],path[i+1]))
			canvas.draw_polyline(points,color,1.9,true)
	)
	return canvas

func clear(parent):
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
