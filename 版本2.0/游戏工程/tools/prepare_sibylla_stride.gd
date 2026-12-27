extends "res://tools/prepare_new_npcs.gd"
func _initialize():
	var source="res://../美术源文件/西比拉/sibylla_前后六拍步态_v9.png"
	var img=Image.load_from_file(ProjectSettings.globalize_path(source))
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c=img.get_pixel(x,y)
			img.set_pixel(x,y,Color(c.r,c.g,c.b,1) if c.a>=0.9 else Color.TRANSPARENT)
	var xs=cuts(img,6,true)
	var ys=cuts(img,2,false)
	if xs.is_empty() or ys.is_empty(): quit(1); return
	var frames=[]
	var max_h=0
	var max_w=0
	for row in range(2):
		for col in range(6):
			var cell=img.get_region(Rect2i(xs[col],ys[row],xs[col+1]-xs[col],ys[row+1]-ys[row]))
			var b=bounds(cell)
			frames.append(cell.get_region(b))
			max_h=maxi(max_h,b.size.y)
			max_w=maxi(max_w,b.size.x)
	var ratio=minf(84.0/max_h,56.0/max_w)
	var result=Image.create_empty(384,192,false,Image.FORMAT_RGBA8)
	for i in range(12):
		var frame:Image=frames[i]
		frame.resize(roundi(frame.get_width()*ratio),roundi(frame.get_height()*ratio),Image.INTERPOLATE_NEAREST)
		result.blit_rect(frame,Rect2i(Vector2i.ZERO,frame.get_size()),Vector2i(i%6*64+32-frame.get_width()/2,i/6*96+8))
	result.save_png("res://assets/characters/sibylla/walk_vertical_v9.png")
	var f=FileAccess.open("res://assets/characters/sibylla/walk_vertical_v9.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"source":source,"sha256":FileAccess.get_sha256(source),"scale":ratio,"x_cuts":xs,"y_cuts":ys,"head_top":8,"order":[0,1,2,3,4,5],"idle":"retained v7/v8 planted idle"},"\t"))
	print("Sibylla vertical gait packed")
	quit()
