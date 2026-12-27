extends SceneTree
const ROOT = "res://../美术源文件/第三方/LPC_NPC_候选/"
const OUT = "res://assets/characters/generic_npcs/"
const W = "lpc_entry/lpc_entry/png/walkcycle/"
func _initialize():
	var specs = [
		["maid_dark","勤务女佣·深裙",true,["Clothes00/Clothes00/LongHairBack_brunette.png","lpcfemalelight.png","Clothes00/Clothes00/LongBoots_dark.png","Clothes00/Clothes00/TightDress_black.png","Aprons/Aprons/Apron_female_white.png","Clothes00/Clothes00/LongHair_brunette.png"]],
		["maid_blue","勤务女佣·蓝裙",true,["Clothes00/Clothes00/LongHairBack_black.png","lpcfemalelight.png","Clothes00/Clothes00/LongBoots_dark.png","Clothes00/Clothes00/TightDress_lightblue.png","Aprons/Aprons/Apron_female.png","Clothes00/Clothes00/LongHair_black.png"]],
		["kitchen_helper","厨房帮工",false,[W+"BODY_male.png",W+"FEET_shoes_brown.png",W+"LEGS_pants_greenish.png",W+"TORSO_leather_armor_shirt_white.png","Aprons/Aprons/Apron_male_white.png","Clothes01/Clothes01/HalfMessy_brunette.png"]],
		["yard_servant","庭院勤务仆役",false,[W+"BODY_male.png",W+"FEET_shoes_brown.png","Clothes01/Clothes01/Pants_brown.png",W+"TORSO_robe_shirt_brown.png",W+"BELT_leather.png","Clothes01/Clothes01/HalfMessy_black.png"]],
		["mercenary_leather","佣兵·皮甲",false,[W+"BODY_male.png",W+"FEET_shoes_brown.png",W+"LEGS_pants_greenish.png",W+"TORSO_leather_armor_shirt_white.png",W+"TORSO_leather_armor_torso.png",W+"TORSO_leather_armor_shoulders.png",W+"TORSO_leather_armor_bracers.png",W+"BELT_leather.png",W+"HEAD_leather_armor_hat.png"]],
		["gate_chain","门楼守卫·锁甲",false,[W+"BODY_male.png",W+"FEET_shoes_brown.png",W+"LEGS_pants_greenish.png",W+"TORSO_chain_armor_torso.png",W+"BELT_leather.png",W+"HEAD_chain_armor_hood.png",W+"HEAD_chain_armor_helmet.png"]],
		["pantry_worker","食品库勤务仆役",false,[W+"BODY_male.png",W+"FEET_shoes_brown.png","Clothes01/Clothes01/Pants_black.png",W+"TORSO_leather_armor_shirt_white.png","Aprons/Aprons/Apron_male.png","Clothes01/Clothes01/HalfMessy_gold.png"]],
		["robe_attendant","药师服装候选",false,[W+"BODY_male.png",W+"FEET_shoes_brown.png",W+"LEGS_robe_skirt.png",W+"TORSO_robe_shirt_brown.png",W+"BELT_rope.png",W+"HEAD_robe_hood.png"]]
	]
	DirAccess.make_dir_recursive_absolute(OUT)
	var manifest = []
	for spec in specs:
		var layers: Array = []
		for path in spec[3]:
			var img = Image.load_from_file(ProjectSettings.globalize_path(ROOT+path).simplify_path())
			if not img:
				quit(1)
				return
			layers.append(img)
		var frames = []
		var bounds = Rect2i()
		for row in [2,0,3,1]: # LPC up,left,down,right -> game front,back,right,left
			for col in range(9):
				var cell = Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
				for img in layers:
					var source_row = row if img.get_height() == 256 else 8+row
					cell.blend_rect(img,Rect2i(col*64,source_row*64,64,64),Vector2i.ZERO)
				var b = cell.get_used_rect()
				bounds = b if frames.is_empty() else bounds.merge(b)
				frames.append(cell)
		# 宽肩皮甲可使用到62像素，避免为多留空边把成人整体缩成少年。
		var ratio = minf(80.0/bounds.size.y,62.0/bounds.size.x)
		var size = Vector2i(roundi(bounds.size.x*ratio),roundi(bounds.size.y*ratio))
		var walk = Image.create_empty(512,384,false,Image.FORMAT_RGBA8)
		var idle = Image.create_empty(256,96,false,Image.FORMAT_RGBA8)
		for row in range(4):
			for col in range(9):
				var frame: Image = frames[row*9+col].get_region(bounds)
				frame.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
				var b = frame.get_used_rect()
				var at = Vector2i(32-int(size.x/2),92-b.end.y)
				if col == 0: idle.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i(row*64,0)+at)
				else: walk.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i((col-1)*64,row*96)+at)
		if walk.save_png(OUT+spec[0]+"_walk.png") != OK or idle.save_png(OUT+spec[0]+"_idle.png") != OK:
			quit(1)
			return
		var sources=[]
		for path in spec[3]: sources.append({"file":path,"sha256":FileAccess.get_sha256(ProjectSettings.globalize_path(ROOT+path).simplify_path())})
		manifest.append({"id":spec[0],"name":spec[1],"walk":OUT+spec[0]+"_walk.png","idle":OUT+spec[0]+"_idle.png","license":"CC-BY-SA-3.0","sources":sources,"frame_size":[64,96],"columns":8,"anchor":[32,92],"scale":ratio,"native_bounds":[bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y],"status":"existing_asset_candidate_not_named_character_final"})
		print("NPC PACK: ",spec[0])
	var file=FileAccess.open(OUT+"manifest.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest,"\t"))
	quit(0)
