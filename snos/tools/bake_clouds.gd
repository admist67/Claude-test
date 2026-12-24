extends SceneTree
## Counts the clouds of a look into one texture. Needs a real renderer:
## godot --path . -s res://tools/bake_clouds.gd -- LOOK

const SIZE := 2048


func _initialize() -> void:
	var look := StyleVariants.named(OS.get_cmdline_user_args()[-1])
	var turn := Vector3(-deg_to_rad(look.elevation), PI - deg_to_rad(look.azimuth), 0)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://materials/clouds.gdshader")
	paint.set_shader_parameter("sun", Basis.from_euler(turn).z)
	paint.set_shader_parameter("cover", look.cover)
	paint.set_shader_parameter("gap", look.get("gap", 0.0))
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
	var file: String = "res://materials/textures/%s.webp" % look.get("clouds", "clouds")
	view.get_texture().get_image().save_webp(file, false)
	print("clouds: baked ", file)
	OS.kill(OS.get_process_id())
