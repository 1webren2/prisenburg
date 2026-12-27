extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var source = ProjectSettings.globalize_path("res://").path_join("../美术源文件/奥布里/奥布里_正侧结构优化_20261101_v7.png").simplify_path()
	var image = Image.load_from_file(source)
	if image == null:
		quit(1)
		return
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x,y).a < 0.7:
				image.set_pixel(x,y,Color.TRANSPARENT)
	var half = image.get_width() / 2
	var cells = [image.get_region(Rect2i(0,0,half,image.get_height())),image.get_region(Rect2i(half,0,half,image.get_height()))]
	var bounds = [cells[0].get_used_rect(),cells[1].get_used_rect()]
	if bounds[0].size.y == 0 or bounds[1].size.y == 0:
		push_error("Missing figure in pair study")
		quit(1)
		return
	var top = mini(bounds[0].position.y,bounds[1].position.y)
	var bottom = maxi(bounds[0].end.y,bounds[1].end.y)
	# 两张共用缩放比例和纵向基准，不分别拉到同高掩盖原稿差异。
	var ratio = minf(86.0/(bottom-top),60.0/maxi(bounds[0].size.x,bounds[1].size.x))
	var frames = []
	for i in range(2):
		var crop = cells[i].get_region(bounds[i])
		var size = Vector2i(roundi(crop.get_width()*ratio),roundi(crop.get_height()*ratio))
		crop.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		var frame = Image.create_empty(64,96,false,Image.FORMAT_RGBA8)
		var offset = Vector2i(32-size.x/2,6+roundi((bounds[i].position.y-top)*ratio))
		for y in range(size.y):
			for x in range(size.x):
				var c = crop.get_pixel(x,y)
				c.a = 1.0 if c.a >= 0.7 else 0.0
				frame.set_pixel(x+offset.x,y+offset.y,c if c.a > 0 else Color.TRANSPARENT)
		frame.save_png("res://artifacts/v7_%s_frame.png" % ["front","side"][i])
		frames.append(frame)
	var front_v8 = "--front-v8" in OS.get_cmdline_user_args()
	if front_v8:
		var new_source = ProjectSettings.globalize_path("res://").path_join("../美术源文件/奥布里/奥布里_按侧面校准正面_20261101_v8.png").simplify_path()
		var new_image = Image.load_from_file(new_source)
		if new_image == null:
			quit(1)
			return
		for y in range(new_image.get_height()):
			for x in range(new_image.get_width()):
				if new_image.get_pixel(x,y).a < 0.7:
					new_image.set_pixel(x,y,Color.TRANSPARENT)
		new_image = new_image.get_region(new_image.get_used_rect())
		var w = roundi(86.0*new_image.get_width()/new_image.get_height())
		if w > 64:
			push_error("Front study exceeds frame")
			quit(1)
			return
		new_image.resize(w,86,Image.INTERPOLATE_NEAREST)
		var new_frame = Image.create_empty(64,96,false,Image.FORMAT_RGBA8)
		for y in range(86):
			for x in range(w):
				var c = new_image.get_pixel(x,y)
				c.a = 1.0 if c.a >= 0.7 else 0.0
				new_frame.set_pixel(x+32-w/2,y+6,c if c.a > 0 else Color.TRANSPARENT)
		frames[0] = new_frame
		new_frame.save_png("res://artifacts/v8_front_frame.png")
	print("PAIR STUDY: common scale=",ratio,"; source sole-baseline difference at native scale=",abs(bounds[0].end.y-bounds[1].end.y)*ratio," px")
	var lab = load("res://scenes/view_lab.tscn").instantiate()
	root.add_child(lab)
	await physics_frame
	lab.player.select_latest(true)
	lab.player.sprite.texture = ImageTexture.create_from_image(frames[0])
	lab.place_player(Vector2(275,260))
	var side = load("res://scripts/player.gd").new()
	side.position = Vector2(475,260)
	lab.world.add_child(side)
	side.set_projection(lab.depth,false)
	side.select_latest(true)
	side.sprite.texture = ImageTexture.create_from_image(frames[1])
	var caption = "v8 正面校准（左） / 原 v7 侧面（右） · 正面等比适配86像素高度" if front_v8 else "v7 结构优化 · 正面（左） / 侧面（右） · 共用缩放，保留原稿比例差异"
	lab.make_label(caption,Vector2(44,218),14)
	var ok = side.sprite.texture.get_size() == Vector2(64,96) and side.position.y == lab.player.position.y and side.sprite.scale == lab.player.sprite.scale
	print("PAIR STUDY: frame dimensions, placement and scale = ",ok)
	if not ok:
		quit(1)
		return
	if "--check" in OS.get_cmdline_user_args():
		quit(0)
		return
	await lab.capture("res://artifacts/v8_pair_comparison.png" if front_v8 else "res://artifacts/v7_pair_comparison.png")
