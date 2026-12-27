extends SceneTree
var checks = 0
var failures = 0
func check(ok,title):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",title)
func _initialize(): run.call_deferred()
func run():
	var canvas = Node2D.new()
	root.add_child(canvas)
	var font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei"])
	for i in range(3):
		var key = ["everyday","vest","servant"][i]
		var old = load("res://assets/characters/sibylla/walk_%s_v5.png" % key).get_image()
		var texture = load("res://assets/characters/sibylla/walk_%s_v6.png" % key)
		var image = texture.get_image()
		check(old.get_region(Rect2i(0,0,192,192)).get_data() == image.get_region(Rect2i(0,0,192,192)).get_data(),key+" front and back unchanged")
		check(old.get_region(Rect2i(0,192,192,192)).get_data() != image.get_region(Rect2i(0,192,192,192)).get_data(),key+" side rows actually changed")
		for col in range(4):
			var sprite = Sprite2D.new()
			sprite.texture = load("res://assets/characters/sibylla/walk_%s_v5.png" % key) if col < 2 else texture
			sprite.region_enabled = true
			sprite.region_rect = Rect2(64,192+(col%2)*96,64,96)
			sprite.scale = Vector2(2.5,2.5)
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.position = Vector2(150+col*225,145+i*225)
			canvas.add_child(sprite)
			var label = Label.new()
			label.add_theme_font_override("font",font)
			label.text = ("旧版 " if col < 2 else "新版 ")+("右侧" if col%2 == 0 else "左侧")
			label.position = Vector2(90+col*225,20+i*225)
			canvas.add_child(label)
	if "--visual" in OS.get_cmdline_user_args():
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://artifacts/sibylla_profile_v6_compare.png") == OK,"capture old/new profile comparison")
		canvas.hide()
		var room = load("res://scenes/study_room.tscn").instantiate()
		root.add_child(room)
		room.actor_locations[0] = "study"
		room.load_area("study")
		room.player.position = Vector2(780,520)
		room.sibylla.position = Vector2(570,480)
		room.update_actors()
		room.player.facing = 3
		room.player.update_frame()
		for i in range(3):
			room.set_costume(i)
			room.sibylla.facing = 2
			room.sibylla.update_frame()
			await process_frame
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("res://artifacts/sibylla_profile_v6_room_%s.png" % i) == OK,"capture profile in actual room "+str(i))
		room.queue_free()
	print("PROFILE TEST: ",checks," checks, ",failures," failures")
	canvas.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
