extends "res://tools/prepare_new_npcs.gd"
func _initialize():
	var manifest=[]
	var out="res://assets/characters/generic_npcs_style_v2/"
	DirAccess.make_dir_recursive_absolute(out)
	for spec in [["maid_dark","女佣·深裙"],["gate_chain","门楼守卫"],["maid_blue","女佣·蓝裙"],["kitchen_helper","厨房帮工"],["yard_servant","庭院勤务"],["mercenary_leather","皮甲佣兵"],["pantry_worker","食品库勤务"],["robe_attendant","长袍服装候选"]]:
		var source=ProjectSettings.globalize_path("res://../美术源文件/通用NPC/%s_风格修订_v2.png"%spec[0]).simplify_path()
		var img=Image.load_from_file(source)
		if not img:
			quit(1)
			return
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var c=img.get_pixel(x,y)
				img.set_pixel(x,y,Color(c.r,c.g,c.b,1) if c.a>=0.7 else Color.TRANSPARENT)
		var xs=cuts(img,5,true)
		var ys=cuts(img,4,false)
		if xs.is_empty() or ys.is_empty():
			quit(1)
			return
		var frames=[]
		var max_h=0
		var max_w=0
		for row in range(4):
			for col in range(5):
				var cell=img.get_region(Rect2i(xs[col],ys[row],xs[col+1]-xs[col],ys[row+1]-ys[row]))
				var b=cell.get_used_rect()
				if b.size.y<80 or b.position.x==0 or b.end.x>=cell.get_width():
					push_error("clipped NPC style source")
					quit(1)
					return
				frames.append(cell.get_region(b))
				max_h=maxi(max_h,b.size.y)
				max_w=maxi(max_w,b.size.x)
		var ratio=minf(80.0/max_h,58.0/max_w)
		var walk=Image.create_empty(320,384,false,Image.FORMAT_RGBA8)
		var idle=Image.create_empty(256,96,false,Image.FORMAT_RGBA8)
		for i in range(20):
			var frame:Image=frames[i]
			var size=Vector2i(roundi(frame.get_width()*ratio),roundi(frame.get_height()*ratio))
			frame.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
			var row=int(i/5)
			var col=i%5
			walk.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i(col*64+32-int(size.x/2),row*96+92-size.y))
			if col==2: idle.blit_rect(walk,Rect2i(128,row*96,64,96),Vector2i(row*64,0))
		if walk.save_png(out+spec[0]+"_walk.png")!=OK or idle.save_png(out+spec[0]+"_idle.png")!=OK:
			quit(1)
			return
		manifest.append({"id":spec[0],"name":spec[1],"walk":out+spec[0]+"_walk.png","idle":out+spec[0]+"_idle.png","columns":5,"source_sha256":FileAccess.get_sha256(source),"frame_size":[64,96],"anchor":[32,92],"scale":ratio,"x_cuts":xs,"y_cuts":ys,"license":"CC-BY-SA-3.0","status":"style_revision_needs_visual_review"})
		print("NPC STYLE V2: ",spec[0])
	var file=FileAccess.open(out+"manifest.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest,"\t"))
	quit(0)
