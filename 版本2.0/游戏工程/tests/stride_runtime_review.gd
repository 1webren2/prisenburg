extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var route=load("res://scenes/arrival_route.tscn").instantiate()
	root.add_child(route)
	await physics_frame
	for code in [KEY_W,KEY_S]:
		route.player.position=Vector2(896,1500)
		var down=InputEventKey.new(); down.physical_keycode=code; down.pressed=true
		Input.parse_input_event(down)
		for i in range(12):
			await create_timer(0.125).timeout
			await process_frame
			RenderingServer.force_draw()
			root.get_texture().get_image().save_png("res://artifacts/walk_runtime_%s_%s.png"%[code,i])
		var up=InputEventKey.new(); up.physical_keycode=code
		Input.parse_input_event(up)
		await physics_frame
	route.queue_free()
	await process_frame
	print("Actual W/S input, physics and rendered map review complete")
	quit()
