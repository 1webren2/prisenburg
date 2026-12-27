extends SceneTree

var checks = 0
var failures = 0
var lab

func check(value: bool, label: String):
	checks += 1
	if not value:
		failures += 1
		push_error("FAIL: " + label)
	else:
		print("PASS: " + label)

func _initialize():
	run.call_deferred()

func run():
	var atlas = load("res://assets/characters/aubrey/walk_preview.png").get_image()
	check(atlas != null and atlas.get_size() == Vector2i(192,384), "12 frames in exact 64x96 cells")
	var partial = 0
	for y in range(atlas.get_height()):
		for x in range(atlas.get_width()):
			var a = atlas.get_pixel(x,y).a
			if a > 0 and a < 1: partial += 1
	check(partial == 0,"derived alpha is binary")
	for row in range(4):
		for col in range(3):
			var rect = atlas.get_region(Rect2i(col*64,row*96,64,96)).get_used_rect()
			check(rect.size.x > 10 and rect.size.y > 60 and rect.end.y <= 92, "frame %s/%s present and inside foot baseline" % [row,col])
	lab = load("res://scenes/view_lab.tscn").instantiate()
	root.add_child(lab)
	await physics_frame
	await physics_frame
	check(lab.mode == 1,"default is low oblique ground projection")
	check(is_equal_approx(lab.player.sprite.scale.y * lab.depth,2.0),"upright sprite not vertically squashed")
	var start = lab.player.position
	Input.action_press("move_right")
	await create_timer(0.25).timeout
	Input.action_release("move_right")
	check(lab.player.position.x > start.x + 20,"right input actually moves player")
	await physics_frame
	check(lab.player.facing == 2,"right animation row selected")
	await physics_frame
	check(lab.player.frame == 1,"idle retains facing and passing frame")
	lab.place_player(Vector2(375,260))
	await physics_frame
	Input.action_press("move_up")
	await create_timer(0.9).timeout
	Input.action_release("move_up")
	check(lab.player.position.y >= 195 and lab.player.position.y < 220,"foot collider stops at front of table")
	check(lab.world.y_sort_enabled,"foot-based Y sorting enabled")
	lab.set_mode(0)
	await physics_frame
	await physics_frame
	var locked_y = lab.player.position.y
	Input.action_press("move_up")
	await create_timer(0.12).timeout
	Input.action_release("move_up")
	check(is_equal_approx(lab.player.position.y,locked_y),"side comparison has no vertical ground travel")
	lab.set_mode(2)
	await physics_frame
	await physics_frame
	check(is_equal_approx(lab.depth,0.9),"higher ground projection switches independently")
	check(is_equal_approx(lab.player.sprite.scale.y*lab.depth,2.0),"higher mode does not squash character")
	lab.player.position = Vector2(697,290)
	Input.action_press("move_right")
	await create_timer(0.15).timeout
	Input.action_release("move_right")
	check(lab.player.position.x <= 698,"room boundary clamps player")
	lab.reset_player()
	check(lab.player.position == Vector2(375,260),"reset remains inside room")
	lab.queue_free()
	await process_frame
	print("VIEW LAB: %s checks, %s failures" % [checks,failures])
	quit(0 if failures == 0 else 1)
