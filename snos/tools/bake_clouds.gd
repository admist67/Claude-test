extends SceneTree
## Counts the clouds of the look the game has into one texture. Needs a real renderer:
## godot --path . -s res://tools/bake_clouds.gd

const SIZE := 2048


func _initialize() -> void:
	var look: Dictionary = StyleVariants.ALL[0]
	var turn := Vector3(-deg_to_rad(look.elevation), PI - deg_to_rad(look.azimuth), 0)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://materials/clouds.gdshader")
	paint.set_shader_parameter("sun", Basis.from_euler(turn).z)
	paint.set_shader_parameter("cover", look.cover)
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var sheet := ColorRect.new()
	sheet.size = view.size
	sheet.material = paint
	view.add_child(sheet)
	root.add_child(view)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_webp("res://materials/textures/clouds.webp", false)
	print("clouds: baked")
	OS.kill(OS.get_process_id())
