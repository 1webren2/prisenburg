extends "res://tools/prepare_new_npcs.gd"

func _initialize():
	for spec in [["haier","海尔",66],["isabelle","伊莎贝尔",58]]:
		if not pack_child(spec):
			quit(1)
			return
	quit(0)

func pixel_source(path: String) -> Image:
	var img = Image.load_from_file(path)
	if not img: return null
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c = img.get_pixel(x,y)
			img.set_pixel(x,y,Color(c.r,c.g,c.b,1) if c.a >= 0.7 else Color.TRANSPARENT)
	return img

func pack_child(spec: Array) -> bool:
	var source = ProjectSettings.globalize_path("res://../美术源文件/%s/%s_儿童四向行走_v4.png" % [spec[1],spec[0]]).simplify_path()
	var img = pixel_source(source)
	if not img: return false
	var xs = cuts(img,5,true)
	var ys = cuts(img,4,false)
	if xs.is_empty() or ys.is_empty(): return false
	var correction: Image
	var cx: Array = []
	var cy: Array = []
	var correction_path = ""
	if spec[0] == "haier":
		correction_path = ProjectSettings.globalize_path("res://../美术源文件/海尔/haier_儿童行走侧帧修订_v4.png").simplify_path()
		correction = pixel_source(correction_path)
		cx = cuts(correction,5,true)
		cy = cuts(correction,4,false)
	var frames: Array = []
	var max_h = 0
	for row in range(4):
		for col in range(5):
			var cell = img.get_region(Rect2i(xs[col],ys[row],xs[col+1]-xs[col],ys[row+1]-ys[row]))
			if spec[0] == "haier" and row == 2 and col == 4:
				cell = correction.get_region(Rect2i(cx[col],cy[row],cx[col+1]-cx[col],cy[row+1]-cy[row]))
			var b = cell.get_used_rect()
			if b.size.y < 80 or b.position.x == 0 or b.end.x >= cell.get_width():
				push_error("Clipped frame %s %s/%s" % [spec[0],row,col])
				return false
			frames.append(cell.get_region(b))
			max_h = maxi(max_h,b.size.y)
	var ratio = float(spec[2])/max_h
	var atlas = Image.create_empty(320,384,false,Image.FORMAT_RGBA8)
	var standing_path = "res://assets/characters/%s/standing_child_v3.png" % spec[0]
	var standing = Image.load_from_file(ProjectSettings.globalize_path(standing_path))
	for i in range(20):
		var row = int(i/5)
		var col = i%5
		if col == 2:
			atlas.blit_rect(standing,Rect2i(row*64,0,64,96),Vector2i(col*64,row*96))
			continue
		var frame: Image = frames[i]
		var size = Vector2i(roundi(frame.get_width()*ratio),roundi(frame.get_height()*ratio))
		if size.x >= 62: return false
		frame.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		atlas.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i(col*64+32-int(size.x/2),row*96+92-size.y))
	var out = "res://assets/characters/%s/walk_child_v4" % spec[0]
	if atlas.save_png(out+".png") != OK: return false
	var meta = FileAccess.open(out+".json",FileAccess.WRITE)
	meta.store_string(JSON.stringify({"source_sha256":FileAccess.get_sha256(source),"correction_sha256":FileAccess.get_sha256(correction_path) if not correction_path.is_empty() else "","correction_cell":[2,4] if spec[0] == "haier" else [],"frame_size":[64,96],"anchor":[32,92],"rows":["front","back","right","left"],"columns":5,"idle_source":standing_path,"idle_column":2,"target_height":spec[2],"scale":ratio,"x_cuts":xs,"y_cuts":ys,"status":"child_walk_v4_in_game_review"},"\t"))
	print("CHILD WALK V4: ",spec[0]," height=",spec[2]," source=",img.get_size())
	return true
