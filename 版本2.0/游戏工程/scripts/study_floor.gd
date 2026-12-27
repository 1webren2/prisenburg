extends Node2D

var area_id = "study"
var castle = preload("res://assets/environment/lpc/castle.png")
var interior = preload("res://assets/environment/lpc/interior.png")
const DEPTH = preload("res://scripts/world_projection.gd").DEPTH

func _draw():
	if area_id == "study": draw_study()
	else: draw_corridor()

func tiled_floor(rect: Rect2,sheet: Texture2D,source: Rect2):
	for y in range(int(rect.position.y),int(rect.end.y),64):
		for x in range(int(rect.position.x),int(rect.end.x),64):
			var size = Vector2(minf(64,rect.end.x-x),minf(64,rect.end.y-y))
			draw_texture_rect_region(sheet,Rect2(Vector2(x,y),size),Rect2(source.position,size/2))

func wallpaper(x: float,width: float,base: float,tall: bool):
	var total_height = 208.0 if tall else 128.0
	draw_rect(Rect2(x,base-total_height/DEPTH,width,total_height/DEPTH),Color("30313a"))
	var cursor = x
	while cursor < x+width:
		var w = minf(192,x+width-cursor)
		if tall:
			for offset in [192,128]:
				draw_texture_rect_region(castle,Rect2(cursor,base-offset/DEPTH,w,64/DEPTH),Rect2(0,64,w/2,32))
			draw_texture_rect_region(castle,Rect2(cursor,base-64/DEPTH,w,64/DEPTH),Rect2(0,96,w/2,32))
		else:
			draw_texture_rect_region(castle,Rect2(cursor,base-128/DEPTH,w,128/DEPTH),Rect2(0,64,w/2,64))
		cursor += w
	draw_rect(Rect2(x,base-total_height/DEPTH,width,8/DEPTH),Color("c7bd9b"))
	draw_rect(Rect2(x,base-4,width,4),Color("b49363"))

func draw_study():
	tiled_floor(Rect2(48,180,960,480),castle,Rect2(96,0,32,32))
	draw_texture_rect_region(castle,Rect2(306,260,288,288),Rect2(0,128,96,96))
	wallpaper(48,960,180,false)
	# 完整后墙和两侧厚墙；朝向玩家的墙采用低剖面，以保留视野。
	for rect in [Rect2(24,180,24,480),Rect2(1008,180,24,480),Rect2(48,650,608,20),Rect2(848,650,160,20)]:
		draw_rect(rect,Color("4b3431"))
		draw_rect(rect,Color("ba9c67"),false,3)

func draw_corridor():
	tiled_floor(Rect2(48,360,960,360),interior,Rect2(0,128,32,32))
	draw_rect(Rect2(88,454,880,180),Color("642e32"))
	draw_rect(Rect2(96,462,864,164),Color("986d44"),false,4)
	draw_rect(Rect2(104,470,848,148),Color("352f37"),false,2)
	wallpaper(48,608,360,true)
	wallpaper(848,160,360,true)
	for rect in [Rect2(32,360,16,360),Rect2(1008,360,16,360),Rect2(48,720,960,12)]:
		draw_rect(rect,Color("493331"))
		draw_rect(rect,Color("b49363"),false,2)
