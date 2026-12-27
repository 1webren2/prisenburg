extends RefCounted
const Style=preload("res://scripts/arrival_style.gd")
const D=preload("res://scripts/world_projection.gd").DEPTH
const HEIGHT_PX=72.0
const THICKNESS=28.0
const NORTH=390.0
const SOUTH=1120.0

static func draw_enclosure(c: CanvasItem):
	# Walls running north/south expose their TOPS to this camera, not a
	# front-elevation brick texture pasted vertically along the whole path.
	var raised=HEIGHT_PX/D
	for x in [68.0,1056.0]:
		c.draw_rect(Rect2(x+4,NORTH,THICKNESS+8,SOUTH-NORTH),Color(0.05,0.08,0.08,0.25))
		c.draw_rect(Rect2(x,NORTH-raised,THICKNESS,SOUTH-NORTH),Color("7e887b"))
		c.draw_line(Vector2(x,NORTH-raised),Vector2(x,SOUTH-raised),Color("a6ac96"),2)
		c.draw_line(Vector2(x+THICKNESS,NORTH-raised),Vector2(x+THICKNESS,SOUTH-raised),Color("475750"),3)
		for y in range(int(NORTH-raised),int(SOUTH-raised),40):
			c.draw_line(Vector2(x,y),Vector2(x+THICKNESS,y),Color("626f65"),1)
		# Only the southern cut end presents a vertical cross-section.
		Style.wall(c,Rect2(x,SOUTH-raised,THICKNESS,raised))
		c.draw_rect(Rect2(x-2,SOUTH-raised,THICKNESS+4,5),Color("9ca28d"))
	# Return wall joins the west perimeter to the main domestic range.
	Style.wall(c,Rect2(96,NORTH-raised,164,raised))
	c.draw_rect(Rect2(68,NORTH-raised-18,192,18),Color("939a87"))
	c.draw_rect(Rect2(68,NORTH-raised-18,192,3),Color("b0b39a"))
