extends "res://tools/prepare_new_npcs.gd"

func _initialize():
	var source = ProjectSettings.globalize_path("res://../美术源文件/布朗/brown_四向五姿势_v1.png").simplify_path()
	var img = Image.load_from_file(source)
	if not img:
		quit(1)
		return
	var red = 0
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c = img.get_pixel(x,y)
			if c.a >= 0.7 and c.r > 0.85 and c.g < 0.2 and c.b < 0.2: red += 1
			img.set_pixel(x,y,Color(c.r,c.g,c.b,1) if c.a >= 0.7 else Color.TRANSPARENT)
	print("Opaque red artifact pixels: ",red)
	var xs = cuts(img,5,true)
	var ys = cuts(img,4,false)
	if xs.is_empty() or ys.is_empty():
		quit(1)
		return
	var frames: Array = []
	var max_h = 0
	var max_w = 0
	for row in range(4):
		for col in range(5):
			var cell = img.get_region(Rect2i(xs[col],ys[row],xs[col+1]-xs[col],ys[row+1]-ys[row]))
			var b = cell.get_used_rect()
			if b.size.y < 80 or b.position.x == 0 or b.end.x >= cell.get_width():
				push_error("Clipped Brown frame")
				quit(1)
				return
			frames.append(cell.get_region(b))
			max_h = maxi(max_h,b.size.y)
			max_w = maxi(max_w,b.size.x)
	var ratio = minf(80.0/max_h,58.0/max_w)
	var atlas = Image.create_empty(320,384,false,Image.FORMAT_RGBA8)
	var standing = Image.create_empty(256,96,false,Image.FORMAT_RGBA8)
	for i in range(20):
		var frame: Image = frames[i]
		var size = Vector2i(roundi(frame.get_width()*ratio),roundi(frame.get_height()*ratio))
		frame.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		var row = int(i/5)
		var col = i%5
		atlas.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i(col*64+32-int(size.x/2),row*96+92-size.y))
		if col == 2: standing.blit_rect(atlas,Rect2i(col*64,row*96,64,96),Vector2i(row*64,0))
	var out = "res://assets/characters/brown/"
	DirAccess.make_dir_recursive_absolute(out)
	var ok = atlas.save_png(out+"walk_v1.png") == OK and standing.save_png(out+"idle_v1.png") == OK
	var meta = FileAccess.open(out+"model_v1.json",FileAccess.WRITE)
	meta.store_string(JSON.stringify({"source_sha256":FileAccess.get_sha256(source),"frame_size":[64,96],"anchor":[32,92],"height_limit":80,"scale":ratio,"rows":["front","back","right","left"],"columns":5,"idle_column":2,"x_cuts":xs,"y_cuts":ys,"status":"brown_model_review"},"\t"))
	quit(0 if ok else 1)
