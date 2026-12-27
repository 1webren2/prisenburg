extends SceneTree
var checks = 0
var failures = 0
func _initialize(): run.call_deferred()
func check(ok,title):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",title)
func photo(name):
	if "--visual" not in OS.get_cmdline_user_args(): return
	await process_frame
	RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/cast_"+name+"_v4.png") == OK,"capture "+name)
func key(code):
	var e = InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	e = InputEventKey.new()
	e.physical_keycode = code
	Input.parse_input_event(e)
	await process_frame
func run():
	var lab = load("res://scenes/cast_lab.tscn").instantiate()
	root.add_child(lab)
	await physics_frame
	check(lab.actors.size() == 4 and lab.world.y_sort_enabled,"four characters share one projection and foot sorting")
	for i in [2,3]:
		var actor = lab.actors[i]
		var name = lab.NAMES[i]
		var image = actor.animation_texture.get_image()
		check(image.get_size() == Vector2i(320,384) and actor.pose_count() == 5,name+" four-direction five-pose atlas")
		var partial = 0
		for y in range(384):
			for x in range(320):
				var alpha = image.get_pixel(x,y).a
				if alpha > 0 and alpha < 1: partial += 1
		check(partial == 0,name+" crisp binary alpha")
		for row in range(4):
			var unique = {}
			var valid = true
			for col in range(5):
				var frame = image.get_region(Rect2i(col*64,row*96,64,96))
				var b = frame.get_used_rect()
				valid = valid and b.size.y >= (60 if i == 2 else 52) and b.size.y <= (66 if i == 2 else 58) and b.end.y == 92 and b.position.x > 0 and b.end.x < 64
				unique[hash(frame.get_data())] = true
			check(valid and unique.size() == 5,name+" row"+str(row)+" five distinct unclipped poses / ground anchor")
			var standing = actor.idle_texture.get_image().get_region(Rect2i(row*64,0,64,96))
			check(image.get_region(Rect2i(128,row*96,64,96)).get_data() == standing.get_data(),name+" neutral preserves approved standing pixels")
		lab.select_actor(i)
		for spec in [[Vector2.DOWN,0],[Vector2.UP,1],[Vector2.RIGHT,2],[Vector2.LEFT,3]]:
			# 隔离步态取样，避免上一名角色留在起点或走到场景边界。
			for other in lab.actors:
				if other != actor: other.position = Vector2(650+lab.actors.find(other)*70,610)
			actor.position = Vector2(220,500)
			actor.model_travel = 0
			actor.demo_input = spec[0]
			var seen = {}
			for n in range(28):
				await physics_frame
				seen[actor.frame] = true
				if n == 14: await photo(name+"_walk_"+str(spec[1]))
			check(actor.facing == spec[1] and seen.size() == 5,name+" actual walking direction"+str(spec[1]))
			actor.demo_input = Vector2.ZERO
			await physics_frame
			await physics_frame
			check(actor.frame == 2 and not actor.moving,name+" returns to standing idle")
			check(actor.sprite.texture == actor.idle_texture and actor.sprite.region_rect.position == Vector2(spec[1]*64,0),name+" stops on dedicated directional grounded pose")
	# 实际选人键与移动；其他三个角色不被遥控。
	lab.reset()
	await key(KEY_TAB)
	await key(KEY_TAB)
	check(lab.controlled == 2,"Tab selects Haier")
	var other_positions = [lab.actors[0].position,lab.actors[1].position,lab.actors[3].position]
	var old = lab.actors[2].position
	Input.action_press("move_left")
	for n in range(10): await physics_frame
	Input.action_release("move_left")
	await physics_frame
	check(lab.actors[2].position.x < old.x and other_positions == [lab.actors[0].position,lab.actors[1].position,lab.actors[3].position],"input moves only selected character")
	for selected in [2,3]:
		lab.reset()
		lab.select_actor(selected)
		var actor = lab.actors[selected]
		actor.position = Vector2(530,580)
		await physics_frame
		var hit = actor.move_and_collide(Vector2(-180,0))
		check(hit != null and hit.get_collider() == lab.actors[1],lab.NAMES[selected]+" is blocked by Sibylla rather than walking through")
	# 成人从四方向主动接近两名儿童，验证不是单向防穿越。
	# 隔离角色碰撞：家具和其他同伴不能先截住这条长距离扫掠。
	var static_layers = []
	for body in lab.area.find_children("*","CollisionObject2D",true,false):
		static_layers.append([body,body.collision_layer,body.collision_mask])
		body.collision_layer = 0
		body.collision_mask = 0
	for child_index in [2,3]:
		for adult_index in [0,1]:
			for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
				lab.reset()
				for other in lab.actors:
					other.set_physics_process(false)
					other.position = Vector2(120+lab.actors.find(other)*80,350)
				var child = lab.actors[child_index]
				var adult = lab.actors[adult_index]
				child.position = Vector2(530,560)
				adult.position = child.position-direction*100
				await physics_frame
				var hit = adult.move_and_collide(direction*200)
				check(hit != null and hit.get_collider() == child,"adult%s cannot cross child%s %s" % [adult_index,child_index,direction])
	for entry in static_layers:
		entry[0].collision_layer = entry[1]
		entry[0].collision_mask = entry[2]
	lab.reset()
	for spec in [[KEY_1,"front"],[KEY_2,"back"],[KEY_3,"right"],[KEY_4,"left"]]:
		await key(spec[0])
		await photo(spec[1])
	lab.queue_free()
	await process_frame
	print("NEW NPC TEST: ",checks," checks, ",failures," failures")
	quit(0 if failures == 0 else 1)
