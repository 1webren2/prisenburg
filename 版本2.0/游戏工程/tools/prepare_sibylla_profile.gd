extends SceneTree

# 技术裁切：只替换侧身六格，正背面逐字节保留 v5，不以缩窄旧图伪造转身。
func _initialize():
	for key in ["everyday","vest","servant"]:
		if not prepare(key):
			quit(1)
			return
	quit(0)

func prepare(key: String) -> bool:
	var source = ProjectSettings.globalize_path("res://../美术源文件/西比拉/西比拉_%s_侧身_v6.png" % key).simplify_path()
	var image = Image.load_from_file(source)
	if not image: return false
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c = image.get_pixel(x,y)
			image.set_pixel(x,y,Color(c.r,c.g,c.b,1) if c.a >= 0.7 else Color.TRANSPARENT)
	var frames = []
	var max_height = 0
	var max_width = 0
	for row in range(2):
		for col in range(3):
			var start = Vector2i(col*image.get_width()/3,row*image.get_height()/2)
			var end = Vector2i((col+1)*image.get_width()/3,(row+1)*image.get_height()/2)
			var cell = image.get_region(Rect2i(start,end-start))
			var rect = cell.get_used_rect()
			if rect.size.y < 50 or rect.position.x == 0 or rect.position.y == 0 or rect.end.x == cell.get_width() or rect.end.y == cell.get_height():
				push_error("Review profile gutter: "+key+" row"+str(row)+" col"+str(col))
				return false
			frames.append(cell.get_region(rect))
			max_height = maxi(max_height,rect.size.y)
			max_width = maxi(max_width,rect.size.x)
	var atlas = Image.load_from_file("res://assets/characters/sibylla/walk_%s_v5.png" % key)
	var ratio = minf(86.0/max_height,60.0/max_width)
	atlas.fill_rect(Rect2i(0,192,192,192),Color.TRANSPARENT)
	for i in range(6):
		var frame = frames[i]
		var size = Vector2i(roundi(frame.get_width()*ratio),roundi(frame.get_height()*ratio))
		frame.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		atlas.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i((i%3)*64+32-size.x/2,(i/3+2)*96+92-size.y))
	var error = atlas.save_png("res://assets/characters/sibylla/walk_%s_v6.png" % key)
	var meta = FileAccess.open("res://assets/characters/sibylla/walk_%s_v6.json" % key,FileAccess.WRITE)
	meta.store_string(JSON.stringify({"source_sha256":FileAccess.get_sha256(source),"front_back_source":"walk_%s_v5.png" % key,"frame_size":[64,96],"anchor":[32,92],"rows":["front","back","right","left"],"columns":["step_a","idle","step_b"],"side_shared_scale":ratio,"status":"profile_revision_requires_visual_review"},"\t"))
	print("PROFILE: ",key," source=",image.get_size()," scale=",ratio," result=",error)
	return error == OK
