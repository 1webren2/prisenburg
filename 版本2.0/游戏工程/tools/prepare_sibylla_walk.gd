extends SceneTree
var version = 4

func _initialize():
	if "--v5" in OS.get_cmdline_user_args(): version = 5
	for key in ["everyday","vest","servant"]:
		if not prepare(key):
			quit(1)
			return
	quit(0)

func prepare(key: String) -> bool:
	var path = ProjectSettings.globalize_path("res://").path_join("../美术源文件/西比拉/西比拉_%s_四方向_v%s.png" % [key,version]).simplify_path()
	var image = Image.load_from_file(path)
	if image == null: return false
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c = image.get_pixel(x,y)
			c.a = 1.0 if c.a >= 0.7 else 0.0
			image.set_pixel(x,y,c if c.a > 0 else Color.TRANSPARENT)
	var ys = [0]
	for k in range(1,4):
		var target = image.get_height()*k/4
		var span = image.get_height()/12
		var best = 0
		var best_start = 0
		var run = 0
		var start = 0
		for y in range(target-span,target+span):
			var empty = true
			for x in range(image.get_width()):
				if image.get_pixel(x,y).a > 0:
					empty = false
					break
			if empty:
				if run == 0: start = y
				run += 1
				if run > best:
					best = run
					best_start = start
			else: run = 0
		if best < 2:
			push_error("No safe separator: " + key + " row" + str(k))
			return false
		ys.append(best_start+best/2)
	ys.append(image.get_height())
	var frames = []
	var max_height = 0
	var max_width = 0
	# 人物在生成图里并非等分列：按已核对的留白切，避免邻帧残片进入裁切框。
	var xs = [0,405,690,1086]
	if image.get_width() != 1086:
		push_error("Unexpected source width; review column bounds")
		return false
	for row in range(4):
		for col in range(3):
			var x0 = xs[col]
			var x1 = xs[col+1]
			var cell = image.get_region(Rect2i(x0,ys[row],x1-x0,ys[row+1]-ys[row]))
			# 生成源的边缘有孤立透明噪点；仅以有连续体量的行列确定裁切框。
			var rect = solid_bounds(cell)
			if rect.size.y == 0 or rect.position.x == 0 or rect.end.x == cell.get_width() or (row > 0 and rect.position.y == 0) or (row < 3 and rect.end.y == cell.get_height()):
				push_error("Clipped or missing figure: " + key)
				return false
			frames.append(cell.get_region(rect))
			max_height = maxi(max_height,rect.size.y)
			max_width = maxi(max_width,rect.size.x)
	var ratio = minf(86.0/max_height,60.0/max_width)
	var atlas = Image.create_empty(192,384,false,Image.FORMAT_RGBA8)
	for i in range(12):
		var frame = frames[i]
		var size = Vector2i(roundi(frame.get_width()*ratio),roundi(frame.get_height()*ratio))
		frame.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		atlas.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i((i%3)*64+32-size.x/2,(i/3)*96+92-size.y))
	var err = atlas.save_png("res://assets/characters/sibylla/walk_%s_v%s.png" % [key,version])
	var f = FileAccess.open("res://assets/characters/sibylla/walk_%s_v%s.json" % [key,version],FileAccess.WRITE)
	f.store_string(JSON.stringify({"source_sha256":FileAccess.get_sha256(path),"row_boundaries":ys,"frame_size":[64,96],"anchor":[32,92],"rows":["front","back","right","left"],"columns":["step_a","idle","step_b"],"shared_scale":ratio,"status":"motion_draft_needs_art_review"},"\t"))
	print("SIBYLLA WALK: ",key," source=",image.get_size()," rows=",ys," scale=",ratio," result=",err)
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
	if right < left or bottom < top: return Rect2i()
	return Rect2i(left,top,right-left+1,bottom-top+1)
