extends SceneTree

func _initialize():
	var source_path = ProjectSettings.globalize_path("res://").path_join("../美术源文件/奥布里/奥布里_基础四方向行走_20261101_v1.png").simplify_path()
	var version = 2 if "--v2" in OS.get_cmdline_user_args() else 1
	if version == 2:
		source_path = ProjectSettings.globalize_path("res://").path_join("../美术源文件/奥布里/奥布里_行走细修_20261101_v2.png").simplify_path()
	var image = Image.load_from_file(source_path)
	if image == null or image.get_size() != Vector2i(1086,1448):
		push_error("Unexpected model sheet dimensions")
		quit(1)
		return
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c = image.get_pixel(x,y)
			c.a = 1.0 if c.a >= 0.7 else 0.0
			image.set_pixel(x,y,c if c.a > 0 else Color.TRANSPARENT)
	var ys = [0,382,744,1092,1448]
	if version == 2:
		ys = [0]
		for boundary in [362,724,1086]:
			var best_start = 0
			var best_length = 0
			var run_start = 0
			var run_length = 0
			for y in range(boundary-45,boundary+46):
				var empty = true
				for x in range(image.get_width()):
					if image.get_pixel(x,y).a > 0:
						empty = false
						break
				if empty:
					if run_length == 0: run_start = y
					run_length += 1
					if run_length > best_length:
						best_start = run_start
						best_length = run_length
				else: run_length = 0
			if best_length < 2:
				push_error("No safe empty separator near row boundary")
				quit(1)
				return
			ys.append(best_start+best_length/2)
		ys.append(1448)
	var frames = []
	var max_height = 0
	for row in range(4):
		for col in range(3):
			var cell = image.get_region(Rect2i(col*362,ys[row],362,ys[row+1]-ys[row]))
			var rect = cell.get_used_rect()
			if rect.size.y == 0 or rect.position.y == 0 or rect.end.y >= cell.get_height():
				push_error("Empty or clipped source cell %s/%s" % [row,col])
				quit(1)
				return
			frames.append(cell.get_region(rect))
			max_height = maxi(max_height,rect.size.y)
	var ratio = 86.0/max_height
	var atlas = Image.create_empty(192,384,false,Image.FORMAT_RGBA8)
	for i in range(12):
		var frame = frames[i]
		var size = Vector2i(roundi(frame.get_width()*ratio),roundi(frame.get_height()*ratio))
		if size.x > 60:
			push_error("Frame too wide")
			quit(1)
			return
		frame.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		atlas.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i((i%3)*64+32-size.x/2,(i/3)*96+92-size.y))
	var err = atlas.save_png("res://assets/characters/aubrey/model_v%s.png" % version)
	var record = {"status":"base_model_motion_draft_not_final_limp", "source_sha256":FileAccess.get_sha256(source_path),"frame_size":[64,96],"rows":["front","back","right","left"],"columns":["step_a","idle","step_b"],"anchor":[32,92],"shared_scale":ratio,"alpha_threshold":0.7,"note":"Common scale; cropped frames bottom aligned. Gait and cane timing require artistic review."}
	record["row_boundaries"] = ys
	var f = FileAccess.open("res://assets/characters/aubrey/model_v%s.json" % version,FileAccess.WRITE)
	f.store_string(JSON.stringify(record,"\t")+"\n")
	print("MODEL PREP: 12 frames, shared scale=",ratio,"; result=",err)
	quit(0 if err == OK else 1)
