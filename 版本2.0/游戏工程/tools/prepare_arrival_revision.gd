extends "res://tools/prepare_new_npcs.gd"
func _initialize():
	var source = "res://../美术源文件/布朗/brown_肥胖体型_v2.png"
	var image = Image.load_from_file(ProjectSettings.globalize_path(source))
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c = image.get_pixel(x,y)
			image.set_pixel(x,y,Color(c.r,c.g,c.b,1) if c.a>=0.98 else Color.TRANSPARENT)
	var xs = cuts(image,5,true)
	var ys = cuts(image,4,false)
	if xs.is_empty() or ys.is_empty():
		push_error("Review source gutters")
		quit(1)
		return
	var frames = []
	var max_h = 0
	var max_w = 0
	for row in range(4):
		for col in range(5):
			var cell = image.get_region(Rect2i(xs[col],ys[row],xs[col+1]-xs[col],ys[row+1]-ys[row]))
			var b = bounds(cell)
			frames.append(cell.get_region(b))
			max_h = maxi(max_h,b.size.y)
			max_w = maxi(max_w,b.size.x)
	var ratio = minf(90.0/max_h,62.0/max_w)
	var walk = Image.create_empty(320,384,false,Image.FORMAT_RGBA8)
	var idle = Image.create_empty(256,96,false,Image.FORMAT_RGBA8)
	for i in range(20):
		var cell: Image = frames[i]
		cell.resize(roundi(cell.get_width()*ratio),roundi(cell.get_height()*ratio),Image.INTERPOLATE_NEAREST)
		# Head-aligned packing, not a different fit-to-height per frame.
		walk.blit_rect(cell,Rect2i(Vector2i.ZERO,cell.get_size()),Vector2i(i%5*64+32-cell.get_width()/2,i/5*96+2))
		if i%5==2: idle.blit_rect(walk,Rect2i(128,i/5*96,64,96),Vector2i(i/5*64,0))
	walk.save_png("res://assets/characters/brown/walk_v2.png")
	idle.save_png("res://assets/characters/brown/idle_v2.png")
	var meta = FileAccess.open("res://assets/characters/brown/model_v2.json",FileAccess.WRITE)
	meta.store_string(JSON.stringify({"source":source,"sha256":FileAccess.get_sha256(source),"scale":ratio,"head_top":2,"height_limit":90,"x_cuts":xs,"y_cuts":ys},"\t"))
	var cart = Image.load_from_file(ProjectSettings.globalize_path("res://../美术源文件/马车/covered_carriage_v1.png"))
	cart = cart.get_region(cart.get_used_rect())
	cart.resize(256,roundi(cart.get_height()*256.0/cart.get_width()),Image.INTERPOLATE_NEAREST)
	cart.save_png("res://assets/environment/arrival/carriage.png")
	print("Arrival assets prepared")
	quit()
