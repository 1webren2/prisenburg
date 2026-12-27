extends Node2D

static var View := preload("res://scripts/great_hall_view.gd").new()
const Mat=preload("res://scripts/great_hall_material.gd")

var width=104.0
var depth=244.0
var height=46.0
var bench=false

func ground_rect() -> Rect2:
	return Rect2(-width/2,-depth,width,depth)

func _draw():
	draw_furniture(self,ground_rect(),height,bench)

static func draw_furniture(canvas: CanvasItem, ground: Rect2, height: float, bench: bool):
	var width:=ground.size.x
	var depth:=ground.size.y
	var rim:=4.0 if bench else 6.0
	var leg:=4.0 if bench else 7.0
	Mat.pool(canvas,ground.get_center()+Vector2(7,10),ground.size/2+Vector2(20,25),Color(0.02,0.02,0.02,0.72))
	var caps:=Color("b6a28d") if bench else Color("d1b69e")
	var support:=Color("978373")
	var crosswise:=width>depth
	var posts:=[ground.position.x+4,ground.end.x-leg-4]
	if crosswise:
		posts.insert(1,-leg/2)
		View.block(canvas,Rect2(ground.position.x+5,-depth/2-3,width-10,6),8,13,Mat.OAK,support)
		for x in posts:
			View.block(canvas,Rect2(x,-depth+10,leg,depth-16),9,13,Mat.OAK,support)
	else:
		View.block(canvas,Rect2(-leg/2,-depth+15,leg,depth-30),8,13,Mat.OAK,support)
	for y in [-depth+10.0,-15.0]:
		if not crosswise:
			View.block(canvas,Rect2(ground.position.x+3,y,width-6,7),9,13,Mat.OAK,support)
		for x in posts:
			var post:=Rect2(x,y,leg,9)
			View.block(canvas,post,0,height-rim,Mat.OAK,support)
			View.block(canvas,post.grow(1),1,4,Mat.OAK,Color("c1a081"))
			if not bench:
				View.block(canvas,post.grow(1),height-16,height-13,Mat.OAK,Color("b79b75"))
	if not bench:
		View.block(canvas,ground.grow(-4),height-13,height-rim,Mat.OAK,Color("80674f"))
	View.block(canvas,ground,height-rim,height,Mat.OAK,caps,Vector2(210,290))
	var lift:=View.at_height(Vector2.ZERO,height)
	canvas.draw_rect(Rect2(ground.position+lift,ground.size).grow(-1),Color(0.82,0.68,0.48,0.41),false,1.3)
	for x in [ground.position.x+4,ground.end.x-4]:
		for y in [ground.position.y+5,ground.end.y-5]:
			canvas.draw_circle(lift+Vector2(x,y),1.2,Color("a4804f"))
	if bench:return
	var cloth:=Rect2(lift+Vector2(-12,-depth+5),Vector2(24,depth-54)) if depth>width else Rect2(ground.position+lift+Vector2(4,39),Vector2(width-8,13))
	Mat.cover(canvas,cloth,Mat.DAMASK,Vector2(75,75),Color("bbad90"))
	canvas.draw_rect(cloth.grow(-1),Color("a18558"),false,0.9)
	var axis:=Vector2.RIGHT if crosswise else Vector2.DOWN
	var across:=axis.orthogonal()
	var length:=cloth.size.x if crosswise else cloth.size.y
	for i in range(-int(length/44),int(length/44)+1):
		var center:=cloth.get_center()+axis*21*i
		var motif:=PackedVector2Array([center-axis*5,center+across*3,center+axis*5,center-across*3,center-axis*5])
		canvas.draw_polyline(motif,Color("ad9059"),0.8)

