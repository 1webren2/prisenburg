extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var lab = load("res://scenes/view_lab.tscn").instantiate()
	root.add_child(lab)
	await physics_frame
	lab.player.select_latest(true)
	lab.place_player(Vector2(150,260))
	lab.automatic = true
	var segments = {}
	for i in range(44):
		await create_timer(0.25).timeout
		segments[lab.waypoint] = true
	var ok = segments.size() == 4 and lab.player.use_latest and lab.player.sprite.region_rect.position == Vector2.ZERO
	print("STATIC TRIAL: four route segments=",segments.size(),"; static image retained=",lab.player.use_latest,"; result=",ok)
	lab.queue_free()
	await process_frame
	quit(0 if ok else 1)
