extends Node
## Imprime les pages du livre : chacune est composée une fois, puis gardée en image.
const Folio=preload("folio.gd")
const KEPT:=14
var press:={} # clé -> {view, age, left}
var clock:=0

## Rend {ink, clear, seed} : l'image, le cadre à laisser intact, la peau de cette page.
func print_page(spec:Dictionary,definition:=1.5)->Dictionary:
	clock+=1
	var key:="%s|%d|%.2f" % [spec.get("key",""),spec.get("side",0),definition]
	if press.has(key):
		press[key].age=clock
		return press[key].look
	var view:=SubViewport.new()
	view.size=Vector2i(Folio.PAGE*definition)
	view.size_2d_override=Vector2i(Folio.PAGE)
	view.size_2d_override_stretch=true
	view.transparent_bg=true
	view.disable_3d=true
	view.gui_disable_input=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(view)
	var page:=Folio.new()
	view.add_child(page)
	page.size=Folio.PAGE
	page.compose(spec)
	var look:={"ink":view.get_texture(),"clear":page.clear,"seed":fposmod(float(hash(str(spec.get("folio",0))+str(spec.get("chapter","")))%977)*.137,40.)}
	press[key]={"view":view,"page":page,"age":clock,"left":3,"look":look,"side":-1 if spec.has("mode") else spec.get("side",0)}
	while press.size()>KEPT:
		var oldest:=""
		for name in press: if oldest=="" or press[name].age<press[oldest].age: oldest=name
		press[oldest].view.queue_free()
		press.erase(oldest)
	return look

func ready_to_read()->bool:
	return press.values().all(func(item): return item.left<=0)

## Une page déjà imprimée, entrevue pendant qu'on saute des feuilles.
func glimpse(side:int,turn_at:int)->Dictionary:
	var done:=press.values().filter(func(item): return item.side==side and item.left<=0)
	return {} if done.is_empty() else done[turn_at%done.size()].look

func forget():
	for key in press: press[key].view.queue_free()
	press.clear()

func _process(_dt):
	for key in press:
		var item:Dictionary=press[key]
		if item.left<=0: continue
		item.left-=1
		if item.left==0:
			# L'image est faite : la composition ne sert plus.
			item.view.render_target_update_mode=SubViewport.UPDATE_DISABLED
			item.page.queue_free()
