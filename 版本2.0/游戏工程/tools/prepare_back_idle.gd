extends SceneTree
func _initialize():
	var path = ProjectSettings.globalize_path("res://../美术源文件/西比拉/背向站立_三套_v8.png").simplify_path()
	var source = Image.load_from_file(path)
	if not source:
		quit(1)
		return
	for y in range(source.get_height()):
		for x in range(source.get_width()):
			var c = source.get_pixel(x,y)
			source.set_pixel(x,y,Color(c.r,c.g,c.b,1) if c.a >= 0.7 else Color.TRANSPARENT)
	for i in range(3):
		var key = ["everyday","vest","servant"][i]
		var x0 = i*source.get_width()/3
		var x1 = (i+1)*source.get_width()/3
		var cell = source.get_region(Rect2i(x0,0,x1-x0,source.get_height()))
		var rect = cell.get_used_rect()
		if rect.size.y < 50 or rect.position.x == 0 or rect.end.x == cell.get_width():
			push_error("Review idle source spacing: "+key)
			quit(1)
			return
		var frame = cell.get_region(rect)
		var old = load("res://assets/characters/sibylla/walk_%s_v7.png" % key).get_image().get_region(Rect2i(128,96,64,96))
		var ratio = minf(float(old.get_used_rect().size.y)/rect.size.y,60.0/rect.size.x)
		var size = Vector2i(roundi(rect.size.x*ratio),roundi(rect.size.y*ratio))
		frame.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		var idle = Image.create_empty(64,96,false,Image.FORMAT_RGBA8)
		idle.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i(32-size.x/2,92-size.y))
		# 只采用新图的裙摆下缘与双脚；头发、发带、上身保持原静止帧原像素。
		var preserved = old.duplicate()
		preserved.blit_rect(idle,Rect2i(0,78,64,18),Vector2i(0,78))
		idle = preserved
		var out = "res://assets/characters/sibylla/idle_back_%s_v8" % key
		var result = idle.save_png(out+".png")
		var meta = FileAccess.open(out+".json",FileAccess.WRITE)
		meta.store_string(JSON.stringify({"source_sha256":FileAccess.get_sha256(path),"frame_size":[64,96],"anchor":[32,92],"preserved_upper_rows":78,"use":"backward stationary only","source_column":i,"scale":ratio},"\t"))
		print("BACK IDLE: ",key," size=",size," result=",result)
	quit(0)
