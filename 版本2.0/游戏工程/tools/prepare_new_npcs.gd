extends SceneTree
func _initialize():
	for spec in [["haier","海尔",80],["isabelle","伊莎贝尔",72]]:
		if not prepare(spec):
			quit(1)
			return
	quit(0)
func cuts(image: Image,count: int,horizontal: bool) -> Array:
	var size = image.get_width() if horizontal else image.get_height()
	var cross = image.get_height() if horizontal else image.get_width()
	var result = [0]
	for part in range(1,count):
		var target = size*part/count
		var longest = 0
		var best = 0
		var run = 0
		for at in range(target-size/(count*3),target+size/(count*3)):
			var solid = 0
			for n in range(cross):
				if image.get_pixel(at,n).a > 0 if horizontal else image.get_pixel(n,at).a > 0: solid += 1
			if solid < 8:
				run += 1
				if run > longest:
					longest = run
					best = at-run/2
			else: run = 0
		if longest < 3: return []
		result.append(best)
	result.append(size)
	return result
func bounds(image: Image) -> Rect2i:
	var left = image.get_width()
	var right = -1
	var top = image.get_height()
	var bottom = -1
	for x in range(image.get_width()):
		var n = 0
		for y in range(image.get_height()):
			if image.get_pixel(x,y).a > 0: n += 1
		if n >= 5:
			left = mini(left,x)
			right = maxi(right,x)
	for y in range(image.get_height()):
		var n = 0
		for x in range(image.get_width()):
			if image.get_pixel(x,y).a > 0: n += 1
		if n >= 5:
			top = mini(top,y)
			bottom = maxi(bottom,y)
	return Rect2i(left,top,right-left+1,bottom-top+1) if right >= left and bottom >= top else Rect2i()
func prepare(spec: Array) -> bool:
	var source = ProjectSettings.globalize_path("res://../美术源文件/%s/%s_四方向五姿势_v1.png" % [spec[1],spec[0]]).simplify_path()
	var image = Image.load_from_file(source)
	if not image: return false
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c = image.get_pixel(x,y)
			image.set_pixel(x,y,Color(c.r,c.g,c.b,1) if c.a >= 0.7 else Color.TRANSPARENT)
	var xs = cuts(image,5,true)
	var ys = cuts(image,4,false)
	if xs.is_empty() or ys.is_empty():
		push_error("Source gutters need review: "+spec[0])
		return false
	var frames = []
	var max_h = 0
	var max_w = 0
	for row in range(4):
		for col in range(5):
			var cell = image.get_region(Rect2i(xs[col],ys[row],xs[col+1]-xs[col],ys[row+1]-ys[row]))
			var rect = bounds(cell)
			if rect.size.y < 40 or rect.position.x == 0 or rect.end.x >= cell.get_width() or rect.position.y == 0 or rect.end.y >= cell.get_height():
				push_error("Clipped NPC pose: "+spec[0]+str(row)+"/"+str(col)+" "+str(rect))
				return false
			frames.append(cell.get_region(rect))
			max_h = maxi(max_h,rect.size.y)
			max_w = maxi(max_w,rect.size.x)
	var ratio = minf(float(spec[2])/max_h,58.0/max_w)
	var atlas = Image.create_empty(320,384,false,Image.FORMAT_RGBA8)
	for i in range(20):
		var frame = frames[i]
		var size = Vector2i(roundi(frame.get_width()*ratio),roundi(frame.get_height()*ratio))
		frame.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		atlas.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i((i%5)*64+32-size.x/2,(i/5)*96+92-size.y))
	var out = "res://assets/characters/%s" % spec[0]
	DirAccess.make_dir_recursive_absolute(out)
	var err = atlas.save_png(out+"/walk_v1.png")
	var meta = FileAccess.open(out+"/walk_v1.json",FileAccess.WRITE)
	meta.store_string(JSON.stringify({"source_sha256":FileAccess.get_sha256(source),"frame_size":[64,96],"anchor":[32,92],"rows":["front","back","right","left"],"idle":2,"columns":5,"target_height_trial":spec[2],"scale":ratio,"x_cuts":xs,"y_cuts":ys,"status":"new_character_trial_needs_author_review"},"\t"))
	print("NEW NPC: ",spec[0]," source=",image.get_size()," scale=",ratio," result=",err)
	return err == OK
