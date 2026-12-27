extends SceneTree
var checks = 0
var failures = 0
func check(ok,title):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",title)
func _initialize(): run.call_deferred()
func photo(name):
	if "--visual" not in OS.get_cmdline_user_args(): return
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/brown_"+name+".png") == OK,"capture "+name)
func run():
	var lab = load("res://scenes/brown_lab.tscn").instantiate()
	root.add_child(lab)
	await physics_frame
	check(lab.actors.size() == 5 and lab.controlled == 4,"five actors; Brown initially controlled")
	var actor = lab.actors[4]
	var atlas = actor.animation_texture.get_image()
	var idle = actor.idle_texture.get_image()
	check(atlas.get_size() == Vector2i(320,384) and idle.get_size() == Vector2i(256,96),"walk and independent four-view idle atlases")
	var binary = true
	var red = 0
	for y in range(384):
		for x in range(320):
			var c = atlas.get_pixel(x,y)
			if c.a > 0 and c.a < 1: binary = false
			if c.a > 0 and c.r > 0.85 and c.g < 0.2 and c.b < 0.2: red += 1
	check(binary and red == 0,"opaque pixel edges; no red generation artifacts")
	for row in range(4):
		var hashes = {}
		for col in range(5):
			var cell = atlas.get_region(Rect2i(col*64,row*96,64,96))
			var b = cell.get_used_rect()
			check(b.size.y >= 74 and b.size.y <= 80 and b.end.y == 92 and b.position.x > 0 and b.end.x < 64,"frame grounded and adult sized %s/%s" % [row,col])
			hashes[hash(cell.get_data())] = true
		check(hashes.size() == 5,"five distinct poses row"+str(row))
		check(atlas.get_region(Rect2i(128,row*96,64,96)).get_data() == idle.get_region(Rect2i(row*64,0,64,96)).get_data(),"neutral exactly matches idle row"+str(row))
		lab.face_all(row)
		await photo("standing_"+str(row))
		for other in lab.actors:
			if other != actor: other.position = Vector2(650+lab.actors.find(other)*70,610)
		actor.position = Vector2(220,500)
		actor.model_travel = 0
		actor.demo_input = [Vector2.DOWN,Vector2.UP,Vector2.RIGHT,Vector2.LEFT][row]
		var seen = {}
		for n in range(28):
			await physics_frame
			seen[actor.frame] = true
			if n == 14: await photo("walking_"+str(row))
		check(actor.facing == row and seen.size() == 5,"real walking plays all five poses direction"+str(row))
		actor.demo_input = Vector2.ZERO
		await physics_frame
		await physics_frame
		check(not actor.moving and actor.sprite.texture == actor.idle_texture and actor.sprite.region_rect.position == Vector2(row*64,0),"release selects directional grounded idle"+str(row))
		lab.reset()
	var bodies = lab.area.find_children("*","CollisionObject2D",true,false)
	for body in bodies: body.collision_layer = 0
	for other_index in range(4):
		for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			for other in lab.actors:
				other.set_physics_process(false)
				other.position = Vector2(100+lab.actors.find(other)*70,350)
			var other = lab.actors[other_index]
			other.position = Vector2(530,560)
			actor.position = other.position-direction*100
			await physics_frame
			var hit = actor.move_and_collide(direction*200)
			check(hit != null and hit.get_collider() == other,"Brown blocked by actor%s %s" % [other_index,direction])
			actor.position = Vector2(530,560)
			other.position = actor.position-direction*100
			await physics_frame
			hit = other.move_and_collide(direction*200)
			check(hit != null and hit.get_collider() == actor,"actor%s blocked by Brown %s" % [other_index,direction])
	lab.queue_free()
	await process_frame
	print("BROWN MODEL TEST: ",checks," checks, ",failures," failures")
	quit(0 if failures == 0 else 1)
