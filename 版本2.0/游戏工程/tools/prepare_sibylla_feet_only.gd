extends "res://tools/prepare_new_npcs.gd"
func _initialize():
	var normal="--normal-feet" in OS.get_cmdline_user_args()
	var body_motion="--body-motion" in OS.get_cmdline_user_args()
	var connected="--connected-ankles" in OS.get_cmdline_user_args()
	if connected: body_motion=true
	if body_motion: normal=true
	var version="v13" if connected else ("v12" if body_motion else ("v11" if normal else "v10"))
	var original=load("res://assets/characters/sibylla/walk_everyday_v7.png").get_image()
	var back=load("res://assets/characters/sibylla/idle_back_everyday_v8.png").get_image()
	var source=ProjectSettings.globalize_path("res://../美术源文件/西比拉/sibylla_正常脚步_v11.png" if normal else "res://../美术源文件/西比拉/sibylla_靴子局部_v10.png")
	var boots=Image.load_from_file(source)
	for y in range(boots.get_height()):
		for x in range(boots.get_width()):
			var c=boots.get_pixel(x,y)
			boots.set_pixel(x,y,Color(c.r,c.g,c.b,1) if c.a>=0.9 else Color.TRANSPARENT)
	var xs=cuts(boots,6,true)
	var ys=cuts(boots,2,false)
	if xs.is_empty() or ys.is_empty(): quit(1); return
	var out=Image.create_empty(384,192,false,Image.FORMAT_RGBA8)
	for row in range(2):
		var idle=original.get_region(Rect2i(128,0,64,96)) if row==0 else back
		for col in range(6):
			var body=idle
			if body_motion:
				# Restore original contact/passing upper-body motion, with no fit,
				# stretching, synthetic sway, or newly drawn character pixels.
				var key=[0,0,2,4,4,2][col]
				var frame=original.get_region(Rect2i(key*64,row*96,64,96))
				var reference=idle.get_region(Rect2i(0,0,64,36)).get_used_rect()
				var head=frame.get_region(Rect2i(0,0,64,36)).get_used_rect()
				var offset=Vector2i(roundi(reference.get_center().x-head.get_center().x),reference.position.y-head.position.y)
				body=Image.create_empty(64,96,false,Image.FORMAT_RGBA8)
				body.blit_rect(frame,Rect2i(0,0,64,96),offset)
				# Keep the face and crown from idle so source pose differences do
				# not turn the walk cycle into rapid blinking/head deformation.
				body.blit_rect(idle,Rect2i(0,0,64,40),Vector2i.ZERO)
			out.blit_rect(body,Rect2i(0,0,64,88 if connected else 86),Vector2i(col*64,row*96))
			var cell=boots.get_region(Rect2i(xs[col],ys[row],xs[col+1]-xs[col],ys[row+1]-ys[row]))
			cell=cell.get_region(bounds(cell))
			cell.resize(24,6,Image.INTERPOLATE_NEAREST)
			if connected:
				# Alpha overlay must keep the original ankle band (y86/87).
				# A replacement blit erases it wherever the raised boot is clear.
				out.blend_rect(cell,Rect2i(0,0,24,6),Vector2i(col*64+20,row*96+86))
			else:
				out.blit_rect(cell,Rect2i(0,0,24,6),Vector2i(col*64+20,row*96+86))
	out.save_png("res://assets/characters/sibylla/walk_vertical_%s.png"%version)
	var f=FileAccess.open("res://assets/characters/sibylla/walk_vertical_%s.json"%version,FileAccess.WRITE)
	f.store_string(JSON.stringify({"source_foot_patch_sha256":FileAccess.get_sha256(source),"body_source":"walk_everyday_v7.png" if body_motion else "original idle","body_columns":[0,0,2,4,4,2] if body_motion else [2,2,2,2,2,2],"foot_region":[20,86,24,6],"body_scale":1,"head_registration":"integer translation only","order":[0,1,2,3,4,5]},"\t"))
	print("Feet-only atlas: original body pixels retained")
	quit()
