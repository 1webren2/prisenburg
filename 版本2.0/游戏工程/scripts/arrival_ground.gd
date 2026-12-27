extends Node2D
const D = preload("res://scripts/world_projection.gd").DEPTH
var interior = false
var castle = preload("res://assets/environment/arrival/castle.png")
var forest = preload("res://assets/environment/arrival/forest.png")
var floor_sheet = preload("res://assets/environment/lpc/interior.png")
var dirt = preload("res://assets/environment/arrival/dirt.png")
var paving = preload("res://assets/environment/arrival/castlefloors_outside.png")

func tile(rect: Rect2, sheet: Texture2D, source: Rect2, tint = Color.WHITE):
	for y in range(int(rect.position.y),int(rect.end.y),64):
		for x in range(int(rect.position.x),int(rect.end.x),64):
			var size = Vector2(minf(64,rect.end.x-x),minf(64,rect.end.y-y))
			draw_texture_rect_region(sheet,Rect2(Vector2(x,y),size),Rect2(source.position,size/2),tint)

func _draw():
	if interior:
		tile(Rect2(352,220,1088,840),paving,Rect2(32,32,32,32),Color("a7a29a"))
		draw_rect(Rect2(376,240,1040,136),Color("5e493d"))
		draw_rect(Rect2(376,376,1040,8),Color("ad9973"))
		draw_rect(Rect2(820,410,152,590),Color("663b3c"))
		draw_rect(Rect2(830,416,132,576),Color("aa8957"),false,3)
		for rect in [Rect2(320,220,32,840),Rect2(1440,220,32,840),Rect2(352,1060,448,16),Rect2(992,1060,448,16)]:
			draw_rect(rect,Color("65645b"))
			draw_rect(rect,Color("aaa18a"),false,3)
		return
	tile(Rect2(64,100,1664,2976),forest,Rect2(0,0,32,32),Color("7f8971"))
	# Straight and bent sections share a stable projected ground grid.
	for rect in [Rect2(768,2240,256,480),Rect2(832,2656,320,352)]:
		draw_rect(rect.grow(12),Color("535b43"))
		tile(rect,dirt,Rect2(32,96,32,32),Color("908c7b"))
		# Speckled dirt edge overlays soften a hard rectangular road boundary.
		for y in range(int(rect.position.y),int(rect.end.y),64):
			draw_texture_rect_region(dirt,Rect2(rect.position.x-32,y,64,64),Rect2(0,96,32,32),Color("908c7b"))
			draw_texture_rect_region(dirt,Rect2(rect.end.x-32,y,64,64),Rect2(64,96,32,32),Color("908c7b"))
	tile(Rect2(208,768,1376,1092),paving,Rect2(32,32,32,32),Color("98998e"))
	draw_rect(Rect2(788,788,216,1000),Color(0.27,0.26,0.23,0.18))
	# The ditch's water/dry condition is a provisional design, not novel canon.
	draw_rect(Rect2(64,1880,1664,336),Color("302e29"))
	for x in range(64,1728,64):
		draw_rect(Rect2(x,1880,64,28),Color("736953"))
		draw_rect(Rect2(x+8,2188,48,28),Color("827256"))
	for i in range(55):
		var x = 240+(i*317)%1280
		var y = 820+(i*173)%910
		if x > 752 and x < 1040: continue
		draw_texture_rect_region(forest,Rect2(x,y,32,32),Rect2(0,96,16,16),Color("8d917c"))
