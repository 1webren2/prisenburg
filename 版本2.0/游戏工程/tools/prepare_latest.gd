extends SceneTree

func _initialize():
	var source = ProjectSettings.globalize_path("res://").path_join("../美术源文件/奥布里/奥布里_下身体积校正_20261101_v4.png").simplify_path()
	var output = "res://assets/characters/aubrey/latest_static.png"
	if "--coarse" in OS.get_cmdline_user_args():
		source = ProjectSettings.globalize_path("res://").path_join("../美术源文件/奥布里/奥布里_粗像素风格试稿_20261101_v5.png").simplify_path()
		output = "res://assets/characters/aubrey/coarse_static.png"
	if "--projection" in OS.get_cmdline_user_args():
		source = ProjectSettings.globalize_path("res://").path_join("../美术源文件/奥布里/奥布里_粗像素俯视结构_20261101_v6.png").simplify_path()
		output = "res://assets/characters/aubrey/projection_static.png"
	var image = Image.load_from_file(source)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x,y).a < 0.7: image.set_pixel(x,y,Color.TRANSPARENT)
	image = image.get_region(image.get_used_rect())
	var width = roundi(86.0 * image.get_width() / image.get_height())
	image.resize(width,86,Image.INTERPOLATE_NEAREST)
	var frame = Image.create_empty(64,96,false,Image.FORMAT_RGBA8)
	frame.fill(Color.TRANSPARENT)
	for y in range(86):
		for x in range(width):
			var c = image.get_pixel(x,y)
			c.a = 1.0 if c.a >= 0.7 else 0.0
			frame.set_pixel(x+32-width/2,y+6,c if c.a > 0 else Color.TRANSPARENT)
	quit(frame.save_png(output))
