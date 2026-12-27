extends "res://tools/prepare_new_npcs.gd"
var asset_version = 2
func _initialize():
	for spec in [["haier","海尔",66],["isabelle","伊莎贝尔",58]]:
		if not make_standing(spec):
			quit(1)
			return
	quit(0)
func make_standing(spec: Array) -> bool:
	var path = ProjectSettings.globalize_path("res://../美术源文件/%s/%s_儿童站立四向_v%s.png" % [spec[1],spec[0],asset_version]).simplify_path()
	var image = Image.load_from_file(path)
	if not image: return false
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c = image.get_pixel(x,y)
			image.set_pixel(x,y,Color(c.r,c.g,c.b,1) if c.a >= 0.7 else Color.TRANSPARENT)
	var xs = cuts(image,4,true)
	if xs.is_empty():
		push_error("Standing source gutters need review: "+spec[0])
		return false
	var frames = []
	var max_h = 0
	var max_w = 0
	for i in range(4):
		var cell = image.get_region(Rect2i(xs[i],0,xs[i+1]-xs[i],image.get_height()))
		var rect = bounds(cell)
		if rect.size.y < 40 or rect.position.x == 0 or rect.end.x >= cell.get_width():
			push_error("Incomplete standing pose: "+spec[0]+str(i))
			return false
		frames.append(cell.get_region(rect))
		max_h = maxi(max_h,rect.size.y)
		max_w = maxi(max_w,rect.size.x)
	var ratio = minf(float(spec[2])/max_h,58.0/max_w)
	var atlas = Image.create_empty(256,96,false,Image.FORMAT_RGBA8)
	for i in range(4):
		var frame = frames[i]
		var size = Vector2i(roundi(frame.get_width()*ratio),roundi(frame.get_height()*ratio))
		frame.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		atlas.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i(i*64+32-size.x/2,92-size.y))
	var out = "res://assets/characters/%s" % spec[0]
	DirAccess.make_dir_recursive_absolute(out)
	var err = atlas.save_png(out+"/standing_child_v%s.png" % asset_version)
	var meta = FileAccess.open(out+"/standing_child_v%s.json" % asset_version,FileAccess.WRITE)
	meta.store_string(JSON.stringify({"source_sha256":FileAccess.get_sha256(path),"frame_size":[64,96],"anchor":[32,92],"views":["front","back","right","left"],"target_height_trial":spec[2],"scale":ratio,"cuts":xs,"status":"child_standing_proportion_trial_not_walking"},"\t"))
	print("CHILD STANDING: ",spec[0]," source=",image.get_size()," height=",spec[2]," result=",err)
	return err == OK
