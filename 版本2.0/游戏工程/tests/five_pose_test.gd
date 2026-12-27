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
	var font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei"])
	for key in ["aubrey","everyday","vest","servant"]:
		var path = "res://assets/characters/aubrey/model_v3.png" if key == "aubrey" else "res://assets/characters/sibylla/walk_%s_v7.png" % key
		var old_path = "res://assets/characters/aubrey/model_v2.png" if key == "aubrey" else "res://assets/characters/sibylla/walk_%s_v6.png" % key
		var texture = load(path)
		var image = texture.get_image()
		var old = load(old_path).get_image()
		check(image.get_size() == Vector2i(320,384),key+" five columns")
		var canvas = Node2D.new()
		root.add_child(canvas)
		for row in range(4):
			var unique = {}
			for col in range(5):
				var frame = image.get_region(Rect2i(col*64,row*96,64,96))
				var bounds = frame.get_used_rect()
				check(bounds.size.y >= 70 and bounds.end.y == 92 and bounds.position.x > 0 and bounds.end.x < 64,key+" frame bounds "+str(row)+"/"+str(col))
				unique[hash(frame.get_data())] = true
				if col%2 == 0: check(frame.get_data() == old.get_region(Rect2i(col/2*64,row*96,64,96)).get_data(),key+" original pose preserved")
				if visual:
					var sprite = Sprite2D.new()
					sprite.texture = texture
					sprite.region_enabled = true
					sprite.region_rect = Rect2(col*64,row*96,64,96)
					sprite.scale = Vector2(1.5,1.5)
					sprite.position = Vector2(150+col*180,115+row*154)
					sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					canvas.add_child(sprite)
					var label = Label.new()
					label.add_theme_font_override("font",font)
					label.text = key+" · "+("原姿势" if col%2 == 0 else "新增过渡")+str(col+1)
					label.position = Vector2(90+col*180,22+row*154)
					canvas.add_child(label)
			check(unique.size() == 5,key+" five independently drawn poses row"+str(row))
		if visual:
			await process_frame
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("res://artifacts/five_pose_"+key+".png") == OK,"capture "+key)
		canvas.queue_free()
		await process_frame
	print("FIVE POSE TEST: ",checks," checks, ",failures," failures")
	quit(0 if failures == 0 else 1)
