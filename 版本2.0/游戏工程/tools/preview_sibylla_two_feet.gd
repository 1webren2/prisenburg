extends SceneTree

func _initialize(): run.call_deferred()

func key(code: int,pressed: bool):
	var event=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)

func run():
	root.size=Vector2i(768,480)
	root.content_scale_size=Vector2i(768,480)
	var route=load("res://scenes/arrival_route.tscn").instantiate()
	root.add_child(route)
	for child in route.get_children():
		if child is CanvasLayer: child.visible=false
	route.player.position=Vector2(896,1500)
	route.camera.zoom=Vector2(2,2) # Review magnification only, not runtime model scaling.
	route.update_camera()
	await physics_frame
	var captured=0
	for direction in [KEY_W,KEY_S]:
		key(direction,true)
		for step in range(108):
			await physics_frame
			if step%6==0:
				await process_frame
				RenderingServer.force_draw()
				root.get_texture().get_image().save_png("res://artifacts/two_feet_motion_%02d.png"%captured)
				captured+=1
		key(direction,false)
		await physics_frame
	route.queue_free()
	await process_frame
	print("Actual W/S preview: ",captured," rendered samples")
	quit()
