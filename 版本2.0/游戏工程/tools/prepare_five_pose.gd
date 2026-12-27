extends SceneTree

func _initialize():
	for key in ["aubrey","everyday","vest","servant"]:
		if not prepare(key):
			quit(1)
			return
	quit(0)

func prepare(key: String) -> bool:
	var folder = "奥布里" if key == "aubrey" else "西比拉"
	var source = ProjectSettings.globalize_path("res://../美术源文件/%s/%s_行走过渡_v7.png" % [folder,key]).simplify_path()
	var original_path = "res://assets/characters/aubrey/model_v2.png" if key == "aubrey" else "res://assets/characters/sibylla/walk_%s_v6.png" % key
	var output = "res://assets/characters/aubrey/model_v3" if key == "aubrey" else "res://assets/characters/sibylla/walk_%s_v7" % key
	var image = Image.load_from_file(source)
	if not image: return false
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c = image.get_pixel(x,y)
			image.set_pixel(x,y,Color(c.r,c.g,c.b,1) if c.a >= 0.7 else Color.TRANSPARENT)
	var old = load(original_path).get_image()
	var ys = [0]
	for boundary in range(1,4):
		var target = image.get_height()*boundary/4
		var span = image.get_height()/12
		var longest = 0
		var best = 0
		var run = 0
		for y in range(target-span,target+span):
			var count = 0
			for x in range(image.get_width()):
				if image.get_pixel(x,y).a > 0: count += 1
			if count < 8:
				run += 1
				if run > longest:
					longest = run
					best = y-run/2
			else: run = 0
		if longest < 3:
			push_error("Missing row gutter: "+key)
			return false
		ys.append(best)
	ys.append(image.get_height())
	var atlas = Image.create_empty(320,384,false,Image.FORMAT_RGBA8)
	var frames = []
	var max_height = 0
	var max_width = 0
	for row in range(4):
		for col in range(2):
			var start = Vector2i(col*image.get_width()/2,ys[row])
			var end = Vector2i((col+1)*image.get_width()/2,ys[row+1])
			var cell = image.get_region(Rect2i(start,end-start))
			var rect = solid_bounds(cell)
			if rect.size.y < 40 or rect.position.x == 0 or rect.position.y == 0 or rect.end.x >= cell.get_width() or rect.end.y >= cell.get_height():
				push_error("Review generated gutters: "+key+" "+str(row)+"/"+str(col)+" cell="+str(cell.get_size())+" rect="+str(rect)+" source="+str(image.get_size()))
				return false
			frames.append(cell.get_region(rect))
			max_height = maxi(max_height,rect.size.y)
			max_width = maxi(max_width,rect.size.x)
	var ratio = minf(86.0/max_height,60.0/max_width)
	for row in range(4):
		for col in range(3): atlas.blit_rect(old,Rect2i(col*64,row*96,64,96),Vector2i(col*128,row*96))
		for col in range(2):
			var frame = frames[row*2+col]
			var size = Vector2i(roundi(frame.get_width()*ratio),roundi(frame.get_height()*ratio))
			frame.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
			atlas.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i((col*2+1)*64+32-size.x/2,row*96+92-size.y))
	var err = atlas.save_png(output+".png")
	var meta = FileAccess.open(output+".json",FileAccess.WRITE)
	meta.store_string(JSON.stringify({"source_sha256":FileAccess.get_sha256(source),"row_boundaries":ys,"original":original_path,"original_columns":[0,2,4],"new_columns":[1,3],"frame_size":[64,96],"idle":2,"anchor":[32,92],"order":[0,1,2,3,4,3,2,1],"shared_scale":ratio,"status":"five_unique_pose_trial"},"\t"))
	print("FIVE POSES: ",key," source=",image.get_size()," scale=",ratio," result=",err)
	return err == OK

func solid_bounds(image: Image) -> Rect2i:
	var left = image.get_width()
	var right = -1
	var top = image.get_height()
	var bottom = -1
	for x in range(image.get_width()):
		var count = 0
		for y in range(image.get_height()):
			if image.get_pixel(x,y).a > 0: count += 1
		if count >= 8:
			left = mini(left,x)
			right = maxi(right,x)
	for y in range(image.get_height()):
		var count = 0
		for x in range(image.get_width()):
			if image.get_pixel(x,y).a > 0: count += 1
		if count >= 8:
			top = mini(top,y)
			bottom = maxi(bottom,y)
	return Rect2i(left,top,right-left+1,bottom-top+1) if right >= left and bottom >= top else Rect2i()
