extends SceneTree

func _initialize():
	var path=ProjectSettings.globalize_path("res://../美术源文件/伊莎贝尔/伊莎贝尔_大厅坐姿_v1.png")
	var image=Image.load_from_file(path)
	if image==null or image.is_empty(): push_error("Missing seated Isabelle source");quit(1);return
	image.convert(Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var color=image.get_pixel(x,y);color.a=1.0 if color.a>=0.5 else 0.0;image.set_pixel(x,y,color)
	var crop=image.get_used_rect()
	var pose=image.get_region(crop)
	var width=roundi(pose.get_width()*62.0/pose.get_height())
	pose.resize(width,62,Image.INTERPOLATE_NEAREST)
	var frame=Image.create(64,96,false,Image.FORMAT_RGBA8);frame.fill(Color.TRANSPARENT)
	frame.blit_rect(pose,Rect2i(Vector2i.ZERO,pose.get_size()),Vector2i(32-width/2,31))
	var result=frame.save_png("res://assets/characters/isabelle/seated_hall_v1.png")
	var preview=frame.duplicate();preview.resize(384,576,Image.INTERPOLATE_NEAREST)
	preview.save_png("res://artifacts/isabelle_seated_native_preview.png")
	print("ISABELLE SEATED: crop=",crop," native=",pose.get_size()," result=",result)
	quit(0 if result==OK else 1)
