extends SceneTree

const ROOT="res://assets/characters/sibylla/"
const OUTPUT=ROOT+"walk_vertical_vest_v1.png"
const CELL=Vector2i(64,96)
const HEM_SWAY=[-1,-1,0,1,1,0]
const LIFT=[0,1,1,0,1,1]

func _initialize():
	var costume=load(ROOT+"walk_vest_v7.png").get_image()
	var back=load(ROOT+"idle_back_vest_v8.png").get_image()
	var stride=load(ROOT+"walk_vertical_v17.png").get_image()
	var sheet=Image.create_empty(384,192,false,Image.FORMAT_RGBA8)
	for row in range(2):
		var idle=costume.get_region(Rect2i(128,0,64,96)) if row==0 else back
		for index in range(6):
			var frame=Image.create_empty(64,96,false,Image.FORMAT_RGBA8)
			# Preserve the teacher's head, sleeves and bodice. Keep the sway
			# at the hem and the head motion to one pixel during passing.
			for y in range(87):
				var fold=roundi(HEM_SWAY[index]*clampf((y-57)/25.0,0,1))
				frame.blit_rect(idle,Rect2i(0,y,64,1),Vector2i(fold,y-LIFT[index]))
			var contact=stride.get_region(Rect2i(index*64,row*96,64,96))
			# Keep both contacts connected to the hem in the same cell.
			# The neutral boot colors already match the teacher's shoes.
			frame.blend_rect(contact,Rect2i(17,85,30,11),Vector2i(17,85))
			sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,CELL),Vector2i(index*64,row*96))
	var result=sheet.save_png(OUTPUT)
	quit(0 if result==OK else 1)
