extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var scene := load("res://Main.tscn") as PackedScene
	var world := scene.instantiate()
	root.add_child(world)
	for i in range(12):
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image==null or image.is_empty():
		push_error("VISUAL TEST FAILED: empty framebuffer")
		quit(1)
		return
	var path := OS.get_environment("LW_SCREENSHOT")
	if path.is_empty(): path="user://pixel_world.png"
	if image.save_png(path)!=OK:
		push_error("VISUAL TEST FAILED: screenshot")
		quit(1)
		return
	print("VISUAL TEST: framebuffer captured ",image.get_size())
	quit(0)
