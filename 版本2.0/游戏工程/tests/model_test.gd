extends SceneTree

var checks = 0
var failures = 0

func check(ok: bool, label: String):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",label)

func _initialize():
	run.call_deferred()

func run():
	var version = 2 if "--v2" in OS.get_cmdline_user_args() else 1
	var image = load("res://assets/characters/aubrey/model_v%s.png" % version).get_image()
	check(image.get_size() == Vector2i(192,384),"model atlas dimensions")
	var partial = 0
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var a = image.get_pixel(x,y).a
			if a > 0 and a < 1: partial += 1
	check(partial == 0,"binary runtime alpha")
	for row in range(4):
		var hashes = {}
		for col in range(3):
			var frame = image.get_region(Rect2i(col*64,row*96,64,96))
			var b = frame.get_used_rect()
			check(b.size.y >= 70 and b.end.y == 92 and b.position.x > 0 and b.end.x < 64,"frame %s/%s present, unclipped, baseline92" % [row,col])
			hashes[hash(frame.get_data())] = true
		check(hashes.size() == 3,"three distinct source poses row%s" % row)
	var lab = load("res://scenes/view_lab.tscn").instantiate()
	root.add_child(lab)
	await physics_frame
	lab.player.select_model(version)
	check(lab.player.sprite.texture.resource_path.ends_with("model_v%s.png" % version),"new model actually selected")
	for spec in [[Vector2.DOWN,0],[Vector2.UP,1],[Vector2.RIGHT,2],[Vector2.LEFT,3]]:
		lab.place_player(Vector2(180,250))
		var start = lab.player.position
		# Disable the lab controller while injecting deterministic movement.
		lab.set_physics_process(false)
		lab.player.demo_input = spec[0]
		var seen = {}
		for i in range(45):
			await physics_frame
			seen[lab.player.frame] = true
		check(lab.player.facing == spec[1] and lab.player.sprite.region_rect.position.y == spec[1]*96,"direction selects row%s" % spec[1])
		check((lab.player.position-start).dot(spec[0]) > 5 and seen.size() == 3,"movement and three-frame playback row%s" % spec[1])
		lab.player.demo_input = Vector2.ZERO
		await physics_frame
		await physics_frame
		check(lab.player.frame == 1 and not lab.player.moving,"idle pose row%s" % spec[1])
	# 物理边界不应让模型持续跑步，也不应积累虚假的行走距离。
	lab.player.position = Vector2(22,250)
	lab.player.demo_input = Vector2.LEFT
	for i in range(5): await physics_frame
	check(not lab.player.moving and lab.player.frame == 1 and lab.player.model_travel == 0.0,"blocked movement stops gait")
	lab.player.position = Vector2(180,250)
	lab.player.model_travel = 0.0
	lab.player.demo_input = Vector2.RIGHT
	var start = lab.player.position
	for i in range(10): await physics_frame
	check(absf(lab.player.model_travel - lab.player.position.distance_to(start)) < 0.1,"gait phase follows actual distance")
	print("MODEL TEST: ",checks," checks, ",failures," failures")
	lab.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
