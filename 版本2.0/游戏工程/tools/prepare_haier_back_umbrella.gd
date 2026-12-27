extends SceneTree

func _initialize():
	var image=Image.load_from_file(ProjectSettings.globalize_path("res://../美术源文件/海尔/海尔_背身持伞_v2.png"))
	if image==null: quit(1);return
	image.convert(Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c=image.get_pixel(x,y);c.a=1.0 if c.a>=0.5 else 0.0;image.set_pixel(x,y,c)
	var cut=image.get_region(image.get_used_rect())
	cut.resize(roundi(cut.get_width()*66.0/cut.get_height()),66,Image.INTERPOLATE_NEAREST)
	var pose=Image.create(64,96,false,Image.FORMAT_RGBA8);pose.fill(Color.TRANSPARENT)
	pose.blit_rect(cut,Rect2i(Vector2i.ZERO,cut.get_size()),Vector2i(32-cut.get_width()/2,27))
	pose.save_png("res://assets/characters/haier/umbrella_back_idle_v2.png")
	var original=preload("res://assets/characters/haier/walk_child_v4.png").get_image()
	var walk=Image.create(320,96,false,Image.FORMAT_RGBA8);walk.fill(Color.TRANSPARENT)
	for frame in range(5):
		# Reuse the approved animated hem/feet below the held upper-body pose.
		walk.blit_rect(original,Rect2i(frame*64,96,64,96),Vector2i(frame*64,0))
		walk.blit_rect(pose,Rect2i(0,0,64,78),Vector2i(frame*64,0))
	walk.save_png("res://assets/characters/haier/umbrella_back_walk_v2.png")
	var preview=walk.duplicate();preview.resize(1600,480,Image.INTERPOLATE_NEAREST)
	preview.save_png("res://artifacts/haier_back_umbrella_frames.png")
	print("BACK HOLD: generated upper-body pose + original five hem/foot frames; height66")
	quit(0)
