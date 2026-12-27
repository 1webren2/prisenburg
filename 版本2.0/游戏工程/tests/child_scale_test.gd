extends SceneTree
var checks = 0
var failures = 0
func check(ok,title):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",title)
func _initialize(): run.call_deferred()
func run():
	var lab = load("res://scenes/child_scale_lab.tscn").instantiate()
	root.add_child(lab)
	await process_frame
	check(lab.artwork_version == 3,"revised child artwork is the default")
	check(lab.sprites.size() == 4 and lab.world.y_sort_enabled,"four figures share projected ground and foot sorting")
	for direction in range(4):
		lab.set_facing(direction)
		var heights = []
		var feet = []
		for i in range(4):
			var sprite = lab.sprites[i]
			var frame = sprite.texture.get_image().get_region(Rect2i(sprite.region_rect))
			var b = frame.get_used_rect()
			heights.append(b.size.y)
			check(b.end.y == 92 and b.position.x > 0 and b.end.x < 64,"pixel artwork retains foot anchor and cell margin")
			feet.append(sprite.to_global(Vector2(32,92)).y)
			check(sprite.scale == Vector2(2,2/0.65),"same display scale and camera compensation")
		check(heights[2] >= 60 and heights[2] <= 68 and heights[3] >= 52 and heights[3] <= 60,"child trial heights stay in specified ranges")
		check(heights[3] < heights[2] and heights[2] < mini(heights[0],heights[1]),"seven-year-old below ten-year-old, both below adults")
		check(absf(feet[0]-feet[1]) < 0.01 and absf(feet[1]-feet[2]) < 0.01 and absf(feet[2]-feet[3]) < 0.01,"age scale difference does not move ground plane")
		if "--visual" in OS.get_cmdline_user_args():
			await process_frame
			RenderingServer.force_draw()
			check(root.get_texture().get_image().save_png("res://artifacts/child_scale_view%s_v3.png" % direction) == OK,"capture view"+str(direction))
	for key in ["haier","isabelle"]:
		var image = load("res://assets/characters/%s/standing_child_v3.png" % key).get_image()
		check(image.get_size() == Vector2i(256,96),key+" actual four-view standing atlas")
		var hashes = {}
		for col in range(4): hashes[hash(image.get_region(Rect2i(col*64,0,64,96)).get_data())] = true
		check(hashes.size() == 4,key+" distinct front rear and side images")
		var alpha_ok = true
		for y in range(96):
			for x in range(256):
				var a = image.get_pixel(x,y).a
				if a > 0 and a < 1: alpha_ok = false
		check(alpha_ok,key+" binary pixel alpha")
	# A/B只替换两名儿童贴图，成人、位置、投影保持一致。
	lab.set_facing(0)
	var adult_texture = lab.sprites[0].texture
	var child_texture = lab.sprites[2].texture
	var child_ground = lab.sprites[2].to_global(Vector2(32,92))
	var toggle = InputEventKey.new()
	toggle.pressed = true
	toggle.physical_keycode = KEY_F5
	lab._unhandled_key_input(toggle)
	check(lab.artwork_version == 2 and lab.sprites[2].texture.resource_path.ends_with("standing_child_v2.png"),"F5 switches to preserved previous child artwork")
	check(lab.sprites[0].texture == adult_texture and lab.sprites[2].to_global(Vector2(32,92)) == child_ground,"A/B retains adult art and child ground position")
	lab._unhandled_key_input(toggle)
	check(lab.artwork_version == 3 and lab.sprites[2].texture == child_texture,"F5 returns to revised child artwork")
	lab.pixel_mode = false
	lab.set_facing(0)
	check(not lab.sprites[2].visible and lab.dummies[2].visible and lab.sprites[0].visible,"diagram comparison keeps adult artwork and identifies child mannequins")
	lab.pixel_mode = true
	lab.set_facing(0)
	check(lab.sprites[2].visible and not lab.dummies[2].visible,"pixel mode restores actual child artwork")
	lab.display_scale = 1
	lab.set_facing(0)
	check(lab.sprites[0].scale == lab.sprites[2].scale and lab.sprites[2].scale == lab.sprites[3].scale,"one-times preview scales everyone together")
	lab.queue_free()
	await process_frame
	print("CHILD SCALE: ",checks," checks, ",failures," failures; standing trial only; anatomy and likeness need author review")
	quit(0 if failures == 0 else 1)
