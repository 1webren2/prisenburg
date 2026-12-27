extends Node2D
const D=preload("res://scripts/world_projection.gd").DEPTH
var kind="writing"
func box(x: float,y: float,w: float,h: float,color: String):
	draw_rect(Rect2(x,y/D,w,h/D),Color(color))
func _draw():
	match kind:
		"open_book":
			box(-20,-10,40,19,"493b30");box(-18,-12,17,18,"d6c6a4");box(1,-12,17,18,"c5b68f")
			box(-1,-12,2,19,"776147")
			for y in [-8,-4,0]:
				box(-15,y,11,1,"9b8c70");box(4,y,11,1,"96866a")
		"writing":
			box(-20,-5,36,3,"342a25");box(-19,-9,34,5,"bea97f");box(-17,-9,30,2,"e0d0aa")
			for y in [-7,-5]: box(-13,y,20,0.7,"a49478")
			box(22,-10,8,8,"29373b");box(23,-11,6,2,"b3a17a")
			draw_line(Vector2(26,-10/D),Vector2(32,-26/D),Color("d5c6a0"),1)
		"wax_tablet":
			box(-14,-9,28,17,"463323")
			box(-13,-9,26,2,"a38057")
			box(-12,-6,24,11,"706254")
			box(-10,-5,20,9,"8d7760")
			for token in [Vector2i(-8,-2),Vector2i(-4,-2),Vector2i(1,-2),Vector2i(6,-2),Vector2i(-7,1),Vector2i(-3,1)]:
				box(token.x,token.y,2,1,"4e4136")
		"candle":
			detail_ellipse(Vector2(0,0),Vector2(6,2/D),Color("857253"))
			box(-2,-4,4,4,"ab8d57")
			box(-2,-16,4,12,"d9c5a2")
			box(-1,-16,2,10,"f1dec1")
			draw_colored_polygon(PackedVector2Array([Vector2(0,-25/D),Vector2(3,-20/D),Vector2(2,-16/D),Vector2(-2,-16/D),Vector2(-2,-20/D)]),Color("dda759"))
			box(-1,-20,2,3,"ffdf90")
		"books":
			for i in range(3):
				box(-17+i*2,-4-i*7,34,7,["55483d","354d53","704d42"][i])
				box(-12+i*2,-3-i*7,27,3,"c6b58d")
		"washstand":
			for x in [-23,18]: box(x,-34,5,34,"554536")
			box(-26,-38,52,6,"886c4b");box(-24,-38,48,2,"b1966b")
			detail_ellipse(Vector2(0,-41/D),Vector2(18,5/D),Color("b0b4a1"))
			detail_ellipse(Vector2(0,-43/D),Vector2(16,4/D),Color("4a6568"))
			box(11,-35,12,20,"c7bea4");box(12,-33,3,18,"e2d5b8")
		"lantern":
			box(-3,-43,6,10,"514731");box(-9,-34,18,27,"514b3b")
			box(-6,-31,12,20,"aa8548");box(-3,-28,6,15,"d4b56c")
			for x in [-8,-1,6]: box(x,-33,2,26,"5f5740")
			box(-11,-9,22,4,"413d32")
func detail_ellipse(center: Vector2,radius: Vector2,color: Color):
	var points=PackedVector2Array()
	for i in range(24): points.append(center+Vector2(cos(i*TAU/24),sin(i*TAU/24))*radius)
	draw_colored_polygon(points,color)
static func put(parent: Node,style: String,at: Vector2):
	var item=load("res://scripts/opening_room_details.gd").new()
	item.kind=style;item.position=at;parent.add_child(item);return item
