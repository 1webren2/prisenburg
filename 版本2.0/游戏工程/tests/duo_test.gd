extends SceneTree

var checks = 0
var failures = 0
func check(ok: bool, label: String):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",label)
func _initialize(): run.call_deferred()
func run():
	var lab = load("res://scenes/duo_lab.tscn").instantiate()
	root.add_child(lab)
	await physics_frame
	lab.set_physics_process(false)
	check(lab.depth == 0.65 and lab.world.y_sort_enabled,"fixed projection with foot-based sorting")
	for i in range(3):
		lab.set_costume(i)
		check(lab.sib_sprite.texture.get_size() == Vector2(64,96),"costume%s frame size" % i)
		var image = lab.sib_sprite.texture.get_image()
		var partial = 0
		for y in range(96):
			for x in range(64):
				var a = image.get_pixel(x,y).a
				if a > 0 and a < 1: partial += 1
		check(partial == 0 and image.get_used_rect().end.y == 92,"costume%s alpha and bottom baseline" % i)
		lab.original = true
		lab.set_costume(i)
		check(lab.sib_sprite.texture.resource_path.ends_with("v1.png"),"original costume retained%s" % i)
		lab.original = false
		lab.set_costume(i)
	for scale in [1,2]:
		lab.sprite_scale = scale
		lab.apply_character_scale()
		check(lab.sib_sprite.scale == lab.player.sprite.scale and lab.sib_sprite.position == lab.player.sprite.position,"matching scale and frame origin%s" % scale)
	for f in range(4):
		lab.set_formation(f)
		await physics_frame
		var ay = lab.player.position.y
		var sy = lab.sibylla.position.y
		check((f == 0 and ay == sy) or (f == 1 and ay < sy) or (f == 2 and ay > sy) or (f == 3 and ay == 95 and sy == 95),"formation%s ground ordering" % f)
	lab.set_formation(0)
	lab.player.position = Vector2(450,295)
	lab.player.demo_input = Vector2.UP
	for i in range(30): await physics_frame
	check(lab.player.position.y >= 291,"Sibylla lower-body collider blocks crossing")
	if "--motion" in OS.get_cmdline_user_args():
		lab.player.demo_input = Vector2.ZERO
		lab.set_formation(0)
		lab.set_physics_process(true)
		lab.automatic = true
		lab.waypoint = 0
		var segments = {}
		var facings = {}
		var completed_loop = false
		var previous_waypoint = 0
		# 按实际物理帧给预算；要求真正绕回第一点，不能只在最后一段入口卡住。
		for i in range(1600):
			await physics_frame
			segments[lab.waypoint] = true
			facings[lab.player.facing] = true
			if previous_waypoint == lab.waypoints.size()-1 and lab.waypoint == 0:
				completed_loop = true
				break
			previous_waypoint = lab.waypoint
		if not completed_loop: print("ROUTE DIAGNOSTIC: ",lab.player.position," waypoint=",lab.waypoint," segments=",segments.keys()," facings=",facings.keys())
		check(completed_loop and segments.size() == lab.waypoints.size() and facings.size() == 4,"automatic route clears partners and pillars and completes full loop")
	print("DUO TEST: ",checks," checks, ",failures," failures (technical only; art requires visual review)")
	lab.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
