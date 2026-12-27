extends SceneTree
var checks = 0
var failures = 0
func check(ok,title):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",title)
func _initialize(): run.call_deferred()
func run():
	var visual = "--visual" in OS.get_cmdline_user_args()
	var room = load("res://scenes/study_room.tscn").instantiate()
	root.add_child(room)
	room.actor_locations[0] = "study"
	room.load_area("study")
	room.player.position = Vector2(780,540)
	room.sibylla.position = Vector2(570,500)
	room.update_actors()
	room.set_physics_process(false)
	for i in range(3):
		var key = ["everyday","vest","servant"][i]
		room.set_costume(i)
		var actor = room.sibylla
		var walk = actor.animation_texture
		var original = walk.get_image().get_region(Rect2i(128,96,64,96))
		actor.facing = 1
		actor.moving = false
		actor.update_frame()
		var idle = actor.sprite.texture.get_image()
		check(actor.sprite.texture == actor.back_idle_texture and idle.get_size() == Vector2i(64,96),key+" rear stop selects dedicated idle")
		check(actor.pose_count() == 5 and actor.idle_frame() == 2,key+" idle texture does not change gait dimensions")
		check(original.get_region(Rect2i(0,0,64,78)).get_data() == idle.get_region(Rect2i(0,0,64,78)).get_data(),key+" hair, headband and upper body unchanged")
		check(idle.get_used_rect().end.y == 92,key+" idle keeps ground anchor")
		var groups = 0
		var inside = false
		for x in range(64):
			var solid = false
			for y in range(89,92):
				if idle.get_pixel(x,y).a > 0: solid = true
			if solid and not inside: groups += 1
			inside = solid
		check(groups == 2,key+" two separated heel contacts at ground level")
		actor.moving = true
		actor.update_frame()
		check(actor.sprite.texture == walk and actor.sprite.region_rect.position.y == 96,key+" rear movement restores untouched walking atlas")
		actor.moving = false
		actor.facing = 2
		actor.update_frame()
		check(actor.sprite.texture == walk,key+" other direction idle unchanged")
		actor.facing = 1
		actor.demo_input = Vector2.UP
		actor.set_physics_process(true)
		for n in range(8): await physics_frame
		actor.demo_input = Vector2.ZERO
		await physics_frame
		await physics_frame
		check(actor.sprite.texture == actor.back_idle_texture and not actor.moving,key+" real rear movement stops on grounded idle")
		actor.set_physics_process(false)
		if visual:
			await process_frame
			RenderingServer.force_draw()
			check(root.get_texture().get_image().save_png("res://artifacts/back_idle_%s_v8.png" % key) == OK,"capture "+key)
	room.queue_free()
	await process_frame
	print("BACK IDLE TEST: ",checks," checks, ",failures," failures")
	quit(0 if failures == 0 else 1)
