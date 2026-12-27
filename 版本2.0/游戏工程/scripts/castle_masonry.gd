extends RefCounted
const D=preload("res://scripts/world_projection.gd").DEPTH
const TEXTURE=preload("res://assets/environment/castle_v1/architecture.png")
const COLORS=[Color("77796d"),Color("818175"),Color("71766c"),Color("87867a"),Color("7c8073")]

static func draw_wall(c: CanvasItem,rect: Rect2,vertical_scale=1.0/D):
	# Draw from one matched material patch, clipped exactly to each wall.
	# The physical stone scale stays constant on courtyard and hall walls.
	var tile=Vector2(160,48*vertical_scale)
	var y=rect.position.y
	while y<rect.end.y:
		var x=rect.position.x
		while x<rect.end.x:
			var size=Vector2(minf(tile.x,rect.end.x-x),minf(tile.y,rect.end.y-y))
			c.draw_texture_rect_region(TEXTURE,Rect2(Vector2(x,y),size),Rect2(552,776,size.x,size.y/vertical_scale))
			x+=tile.x
		y+=tile.y
