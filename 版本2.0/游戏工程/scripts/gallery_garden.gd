extends RefCounted
const D=preload("res://scripts/world_projection.gd").DEPTH
const Path=preload("res://scripts/gallery_garden_path.gd")
const GARDEN_LEFT=770.0

static func ellipse(c: CanvasItem,at: Vector2,rx: float,ry: float,color: Color):
	var points=PackedVector2Array()
	for i in range(18): points.append(at+Vector2(cos(i*TAU/18)*rx,sin(i*TAU/18)*ry))
	c.draw_colored_polygon(points,color)

static func bed_edge(y: float,right_bed: bool) -> float:
	return Path.center(y)+Path.HALF_WIDTH+Path.KERB+18 if right_bed else 804.0

static func draw_garden(c: CanvasItem):
	# Shared lawn and a narrow masonry margin meet the gallery's actual edge.
	c.draw_rect(Rect2(750,-300,500,2400),Color("3b5042"))
	c.draw_rect(Rect2(750,300,20,1400),Color("777b69"))
	c.draw_rect(Rect2(750,300,3,1400),Color("525e4e"))
	for y in range(300,1700,30): c.draw_line(Vector2(754,y),Vector2(769,y),Color("525f4f"),1)
	for row in range(-12,95):
		var y=row*22.0
		for right_bed in [false,true]:
			var left=bed_edge(y,right_bed)
			var right=1240.0 if right_bed else Path.center(y)-Path.HALF_WIDTH-Path.KERB-18
			var next_left=bed_edge(y+22,right_bed)
			var next_right=1240.0 if right_bed else Path.center(y+22)-Path.HALF_WIDTH-Path.KERB-18
			var q=PackedVector2Array([Vector2(left,y),Vector2(right,y),Vector2(next_right,y+22),Vector2(next_left,y+22)])
			c.draw_colored_polygon(q,Color("3c4436"))
			c.draw_line(Vector2(left-2,y),Vector2(next_left-2,y+22),Color("66735a"),3)
			c.draw_line(Vector2(right+2,y),Vector2(next_right+2,y+22),Color("607155"),3)
			for i in range(7):
				var x=left+4+posmod(row*19+i*23,maxi(1,int(right-left-8)))
				c.draw_rect(Rect2(x,y+posmod(i*7+row,20),3,2),Color("4b5240"))
	Path.draw_path(c)
	# Layered perennial clumps, staggered rather than identical isolated balls.
	for row in range(-3,19):
		var y=160+row*110.0+sin(row*1.73)*29
		for side in range(2):
			var center_x=Path.center(y)
			var x=center_x-89 if side==0 else center_x+106
			x+=posmod(row*17+side*11,17)-8
			var at=Vector2(x,y+side*27)
			plant(c,at,27+posmod(row*7+side,4)*3,row*3+side)
			if posmod(row+side,3)!=0:
				plant(c,at+Vector2(20,20+posmod(row*13,26)),14+posmod(row,3)*3,row*7+side+2)
			if side==1 and posmod(row,3)!=1:
				plant(c,at+Vector2(55,-12+posmod(row*11,30)),25+posmod(row,3)*5,row+5)

static func plant(c: CanvasItem,at: Vector2,radius: float,seed: int):
	ellipse(c,at+Vector2(3,4),radius*1.10,10,Color(0.08,0.14,0.10,0.22))
	var crown=at-Vector2(0,radius*0.65/D)
	var outline=PackedVector2Array()
	for i in range(18):
		var a=i*TAU/18
		var r=radius*(0.88+posmod(i*7+seed,5)*0.035)
		outline.append((crown+Vector2(cos(a)*r,sin(a)*r*0.45/D)).snapped(Vector2(2,2)))
	c.draw_colored_polygon(outline,Color("2c4434"))
	for leaf in range(32):
		var angle=leaf*2.399+seed
		var r=sqrt(float(leaf)/32)*radius*0.82
		var v=Vector2(cos(angle)*r,sin(angle)*r*0.42/D)
		var xy=(crown+v).snapped(Vector2(2,2))
		var color=Color("586e4b") if v.y<0 else Color("3c573d")
		if leaf%4==0: color=color.lightened(0.08)
		c.draw_rect(Rect2(xy,Vector2(5,3/D)),color)
		c.draw_rect(Rect2(xy+Vector2(-1,2/D),Vector2(3,2/D)),color.darkened(0.14))
		if posmod(seed,3)==0 and leaf%5==0:
			c.draw_rect(Rect2(xy,Vector2(3,2/D)),Color("b39b8f") if seed%2 else Color("c0b49b"))
			c.draw_rect(Rect2(xy+Vector2(1,-1/D),Vector2(2,1/D)),Color("d3c3a5"))
