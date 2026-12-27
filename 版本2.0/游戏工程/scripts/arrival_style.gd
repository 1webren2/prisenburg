extends RefCounted

# Shared, scene-local material rules. No global shader or renderer change.
const STONE=[Color("586466"),Color("606c6c"),Color("667171"),Color("6c7775")]
const MORTAR=Color("485557")
const STONE_EDGE=Color("7e8781")
const WOOD=Color("594039")
const WOOD_LIGHT=Color("77584a")
const WOOD_DARK=Color("332d2d")
const GOLD=Color("a08a60")
const CLOTH=Color("50373a")
const D=preload("res://scripts/world_projection.gd").DEPTH
const MASONRY=preload("res://assets/environment/arrival/castle.png")

static func floor_tiles(canvas: CanvasItem,rect: Rect2,indoors: bool):
	var colors=[Color("7e8075"),Color("777c73"),Color("828478")] if indoors else [Color("657574"),Color("697976"),Color("6c7b77")]
	canvas.draw_rect(rect,Color("566462"))
	var row=0
	for y in range(int(rect.position.y),int(rect.end.y),40):
		for x in range(int(rect.position.x)-24*(row%2),int(rect.end.x),48):
			var left=maxf(x,rect.position.x)
			var right=minf(x+47,rect.end.x)
			if right<=left: continue
			var bottom=minf(y+39,rect.end.y)
			var shade=colors[(int(x/48)+row*7+30)%3]
			canvas.draw_rect(Rect2(left,y,right-left,bottom-y),shade)
			canvas.draw_line(Vector2(left+1,y+1),Vector2(right-1,y+1),shade.lightened(0.055),1)
			canvas.draw_line(Vector2(left+1,bottom-1),Vector2(right-1,bottom-1),shade.darkened(0.12),1.0/D)
			if right-left>6: canvas.draw_rect(Rect2(left+5,y+8,minf(14,right-left-5),4),shade.lightened(0.035))
			if right-left>13: canvas.draw_rect(Rect2(left+12,y+26,minf(18,right-left-12),3),shade.darkened(0.035))
			if (row+int(x/48))%5==0:
				canvas.draw_line(Vector2(left+8,y+23),Vector2(minf(right-3,left+20),y+23),shade.darkened(0.035),1)
		row+=1

static func wall(canvas: CanvasItem,rect: Rect2,vertical_scale=1.0/D):
	preload("res://scripts/castle_masonry.gd").draw_wall(canvas,rect,vertical_scale)

static func rug(canvas: CanvasItem,rect: Rect2):
	canvas.draw_rect(rect,Color("342c2e"))
	var inside=rect.grow(-4)
	canvas.draw_rect(inside,CLOTH)
	canvas.draw_rect(inside,Color("887456"),false,2)
	canvas.draw_rect(inside.grow(-5),Color("6c5350"),false,1)
	for y in range(int(rect.position.y+18),int(rect.end.y-10),30):
		for x in range(int(rect.position.x+18),int(rect.end.x-10),32):
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(x,y-3),Vector2(x+4,y),Vector2(x,y+3),Vector2(x-4,y)]),Color("624849"))
