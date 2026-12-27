extends SceneTree
var checks = 0
var failures = 0
func check(ok,title):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",title)
func _initialize(): run.call_deferred()
func run():
	var room = load("res://scenes/study_room.tscn").instantiate()
	root.add_child(room)
	await physics_frame
	room.set_physics_process(false)
	for actor in [room.player,room.sibylla]:
		actor.visible = true
		actor.collision_mask = 0
		actor.control_enabled = false
		actor.movement_bounds = Rect2(0,0,1000,1000)
		actor.set_physics_process(true)
		actor.position = Vector2(200,500)
		actor.model_travel = 0
		actor.demo_input = Vector2.RIGHT
		var start = actor.position
		var last_frame = actor.frame
		var switches = 0
		var held = {0:0,1:0,2:0,3:0,4:0}
		# 实际物理帧采样一秒；中间姿势在周期中出现两次，所以占时约为另两姿势的两倍。
		for i in range(Engine.physics_ticks_per_second):
			await physics_frame
			held[actor.frame] += 1
			if actor.frame != last_frame: switches += 1
			last_frame = actor.frame
		check(actor.speed == 80 and absf(actor.position.x-start.x-80) < 3,"cadence change preserves travel speed")
		check(switches >= 18 and switches <= 22,"five-pose model switches about twenty times per second without speeding travel")
		check(held[0] > 0 and held[4] > 0 and held[1] > 0 and held[3] > 0,"step poses have balanced dwell times")
		check(held[2] >= 8 and held[2] <= 22,"neutral passing pose is included between both strides")
		actor.demo_input = Vector2.ZERO
		await physics_frame
		await physics_frame
		check(actor.frame == 2 and not actor.moving and actor.model_travel == 0,"stopping immediately returns to idle")
		actor.set_physics_process(false)
	room.queue_free()
	await process_frame
	var lab = load("res://scenes/duo_lab.tscn").instantiate()
	root.add_child(lab)
	lab.animated = true
	lab.set_costume(0)
	lab.set_physics_process(false)
	var a = lab.player.position
	var s = lab.sibylla.position
	for expected in [3,5]:
		var event = InputEventKey.new()
		event.physical_keycode = KEY_F7
		event.pressed = true
		Input.parse_input_event(event)
		await process_frame
		check(lab.player.pose_count() == expected and lab.sibylla.pose_count() == expected,"F7 switches both actors to "+str(expected)+" poses")
		check(lab.player.position == a and lab.sibylla.position == s,"comparison does not teleport actors")
	lab.queue_free()
	await process_frame
	print("WALK CADENCE: ",checks," checks, ",failures," failures")
	quit(0 if failures == 0 else 1)
