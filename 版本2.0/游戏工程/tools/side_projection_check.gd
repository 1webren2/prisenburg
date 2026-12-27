extends SceneTree

# 仅用于静态结构比较；不改正式素材，也不模拟侧面行走。
func _initialize():
	run.call_deferred()

func run():
	var source = ProjectSettings.globalize_path("res://").path_join("../美术源文件/奥布里/奥布里_侧面结构验证_20261101_v1.png").simplify_path()
	var image = Image.load_from_file(source)
	if image == null:
		quit(1)
		return
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x,y).a < 0.7:
				image.set_pixel(x,y,Color.TRANSPARENT)
	image = image.get_region(image.get_used_rect())
	var width = roundi(86.0 * image.get_width() / image.get_height())
	if width > 64:
		push_error("Side study exceeds comparison frame")
		quit(1)
		return
	image.resize(width,86,Image.INTERPOLATE_NEAREST)
	var frame = Image.create_empty(64,96,false,Image.FORMAT_RGBA8)
	for y in range(86):
		for x in range(width):
			var c = image.get_pixel(x,y)
			c.a = 1.0 if c.a >= 0.7 else 0.0
			frame.set_pixel(x+32-width/2,y+6,c if c.a > 0 else Color.TRANSPARENT)
	frame.save_png("res://artifacts/side_study_frame.png")
	var lab = load("res://scenes/view_lab.tscn").instantiate()
	root.add_child(lab)
	await physics_frame
	lab.player.select_latest(true)
	# 指定固定的 v6，避免启动参数影响比较基准。
	lab.player.sprite.texture = load("res://assets/characters/aubrey/projection_static.png")
	lab.place_player(Vector2(275,260))
	var side = load("res://scripts/player.gd").new()
	side.position = Vector2(475,260)
	lab.world.add_child(side)
	side.set_projection(lab.depth,false)
	side.select_latest(true)
	side.sprite.texture = ImageTexture.create_from_image(frame)
	lab.make_label("正面（左） / 侧面（右） · 同高度、同脚底基准；静态结构检查",Vector2(44,218),15)
	var ok = side.sprite.texture.get_size() == Vector2(64,96) and side.position.y == lab.player.position.y and side.sprite.scale == lab.player.sprite.scale and lab.world.y_sort_enabled
	print("SIDE STUDY: matching frame, ground baseline, display scale and sorting = ",ok)
	if not ok:
		quit(1)
		return
	if "--check" in OS.get_cmdline_user_args():
		quit(0)
		return
	await lab.capture("res://artifacts/side_projection_comparison.png")
