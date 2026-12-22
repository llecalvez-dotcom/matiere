extends SceneTree
## Peint le fond du ciel : un panorama, une planche de seize galaxies et les
## nuages froids du début de partie. À relancer seulement pour changer ce décor.
## godot --path game --script ../tools/horizon.gd [-- <dossier absolu>]
const HEAD="""shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://horizon_paint.gdshaderinc"
vec3 toward(vec2 uv){
	float lon=(uv.x-.5)*TAU,latitude=(.5-uv.y)*PI;
	return vec3(sin(lon)*cos(latitude),sin(latitude),-cos(lon)*cos(latitude));
}
void fragment(){"""
const SKY="""
	vec3 light=paint_sky(toward(UV),0.);
	light+=(hash1(vec3(FRAGCOORD.xy,5.))-.5)/255.;
	COLOR=vec4(pow(max(light,vec3(0.)),vec3(1./2.2)),1.);
}"""
const GALAXIES="""
	vec2 grid=UV*4.;
	int id=int(floor(grid.y))*4+int(floor(grid.x));
	COLOR=vec4(pow(paint_galaxy(id,(fract(grid)-.5)*2.16,0.),vec3(1./2.2)),1.);
}"""
const MATTER="""
	vec4 veils=paint_matter(toward(UV),0.);
	COLOR=vec4(sqrt(veils.rgb),1.);
}"""
const ORDER="""
	COLOR=vec4(vec3(paint_matter(toward(UV),0.).a),1.);
}"""

func _initialize(): run.call_deferred()

func paint(code:String,size:Vector2i,path:String):
	code=HEAD+code
	var view:=SubViewport.new()
	view.size=size
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	var shader:=Shader.new()
	shader.code=code
	var material:=ShaderMaterial.new()
	material.shader=shader
	var sheet:=ColorRect.new()
	sheet.size=size
	sheet.material=material
	view.add_child(sheet)
	root.add_child(view)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var image:=view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_webp(path,true,.93)
	print(path.get_file(),"  ",size)
	view.queue_free()

func run():
	var arguments:=OS.get_cmdline_user_args()
	var folder:=arguments[0] if not arguments.is_empty() else ProjectSettings.globalize_path("res://")
	await paint(SKY,Vector2i(4096,2048),folder.path_join("horizon_sky.webp"))
	await paint(GALAXIES,Vector2i(2048,2048),folder.path_join("horizon_galaxies.webp"))
	await paint(MATTER,Vector2i(3072,1536),folder.path_join("horizon_matter.webp"))
	await paint(ORDER,Vector2i(512,256),folder.path_join("horizon_order.webp"))
	quit()
