extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var files = ["西比拉_蓝白常服_站立_v1.png","西比拉_白衣黑背心_站立_v1.png","西比拉_仆人服_站立_v1.png"]
	var version = 2 if "--v2" in OS.get_cmdline_user_args() else 1
	if "--v3" in OS.get_cmdline_user_args(): version = 3
	if version == 2:
		files = ["西比拉_蓝白常服_同屏校准_v2.png","西比拉_白衣黑背心_同屏校准_v2.png","西比拉_仆人服_同屏校准_v2.png"]
	if version == 3:
		files = ["西比拉_蓝白常服_运行比例_v3.png","西比拉_白衣黑背心_运行比例_v3.png","西比拉_仆人服_运行比例_v3.png"]
	var keys = ["everyday","vest","servant"]
	var frames = []
	for i in range(3):
		var path = ProjectSettings.globalize_path("res://").path_join("../美术源文件/西比拉/"+files[i]).simplify_path()
		var image = Image.load_from_file(path)
		if image == null:
			quit(1)
			return
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				if image.get_pixel(x,y).a < 0.7:
					image.set_pixel(x,y,Color.TRANSPARENT)
		image = image.get_region(image.get_used_rect())
		var width = roundi(86.0*image.get_width()/image.get_height())
		if width > 60 or width < 15:
			push_error("Unexpected costume bounds")
			quit(1)
			return
		image.resize(width,86,Image.INTERPOLATE_NEAREST)
		var frame = Image.create_empty(64,96,false,Image.FORMAT_RGBA8)
		for y in range(86):
			for x in range(width):
				var c = image.get_pixel(x,y)
				c.a = 1.0 if c.a >= 0.7 else 0.0
				frame.set_pixel(x+32-width/2,y+6,c if c.a > 0 else Color.TRANSPARENT)
		var err = frame.save_png("res://assets/characters/sibylla/idle_%s_v%s.png" % [keys[i],version])
		if err != OK:
			quit(1)
			return
		frames.append(frame)
		print("COSTUME PREVIEW: ",keys[i]," 64x96, opaque crop ",frame.get_used_rect())
	if "--prepare-only" in OS.get_cmdline_user_args():
		quit(0)
		return
	var lab = load("res://scenes/view_lab.tscn").instantiate()
	root.add_child(lab)
	await physics_frame
	lab.set_physics_process(false)
	lab.player.queue_free()
	await process_frame
	for i in range(3):
		var host = Node2D.new()
		host.position = Vector2(180+i*195,260)
		lab.world.add_child(host)
		var sprite = Sprite2D.new()
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.texture = ImageTexture.create_from_image(frames[i])
		sprite.position = Vector2(-64,-184/lab.depth)
		sprite.scale = Vector2(2,2/lab.depth)
		host.add_child(sprite)
	lab.make_label("西比拉 · 蓝白常服 / 白衣黑背心 / 仆人服 · 同尺寸静态草稿",Vector2(44,218),15)
	lab.model_label.text = "三套站立稿 · 尚无行走动画"
	lab.animation_label.text = "服装与缩小效果预览\n不代表正式身高已确定"
	await lab.capture("res://artifacts/sibylla_three_costumes.png")
