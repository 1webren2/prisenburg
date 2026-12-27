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
	lab.animated = true
	for costume in range(3):
		lab.set_costume(costume)
		lab.set_controlled(1)
		var image = lab.sib_sprite.texture.get_image()
		check(image.get_size() == Vector2i(320,384),"costume%s atlas" % costume)
		var partial = 0
		for y in range(384):
			for x in range(320):
				var a = image.get_pixel(x,y).a
				if a > 0 and a < 1: partial += 1
		check(partial == 0,"costume%s alpha" % costume)
		for row in range(4):
			var distinct = {}
			var valid = true
			for col in range(5):
				var frame = image.get_region(Rect2i(col*64,row*96,64,96))
				var b = frame.get_used_rect()
				valid = valid and b.size.y >= 70 and b.end.y == 92 and b.position.x > 0 and b.end.x < 64
				distinct[hash(frame.get_data())] = true
			check(valid and distinct.size() == 5,"costume%s row%s bounds, anchor and distinct poses" % [costume,row])
		for spec in [[Vector2.DOWN,0],[Vector2.UP,1],[Vector2.RIGHT,2],[Vector2.LEFT,3]]:
			lab.sibylla.position = Vector2(180,240)
			lab.sibylla.model_travel = 0
			lab.sibylla.demo_input = spec[0]
			var seen = {}
			for i in range(65):
				await physics_frame
				seen[lab.sibylla.frame] = true
			check(lab.sibylla.facing == spec[1] and lab.sib_sprite.region_rect.position.y == spec[1]*96 and seen.size() == 5,"costume%s direction%s animation" % [costume,spec[1]])
			lab.sibylla.demo_input = Vector2.ZERO
			await physics_frame
			await physics_frame
			check(lab.sibylla.frame == 2,"costume%s direction%s idle" % [costume,spec[1]])
	lab.set_formation(0)
	lab.set_controlled(1)
	var a_start = lab.player.position
	var s_start = lab.sibylla.position
	Input.action_press("move_right")
	for i in range(8): await physics_frame
	Input.action_release("move_right")
	check(lab.player.position == a_start and lab.sibylla.position.x > s_start.x,"input controls only selected Sibylla")
	lab.original = true
	lab.set_costume(0)
	check(lab.controlled == 0 and lab.sibylla.use_latest and lab.sib_sprite.texture.get_size() == Vector2(64,96),"original static comparison disables Sibylla control")
	print("SIBYLLA WALK TEST: ",checks," checks, ",failures," failures")
	lab.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
