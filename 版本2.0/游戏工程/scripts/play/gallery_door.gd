extends "res://scripts/arrival_authored_portal.gd"

const Mat=preload("res://scripts/great_hall_material.gd")

func _draw():
	if draw_backdrop:draw_interior()
	var r:float=width/2
	var spring:float=HEIGHT-r
	for side in range(2):
		var start:float=-r if side==0 else 0
		for i in range(5):
			var a:float=start+i*r/5+0.5
			var b:float=start+(i+1)*r/5-0.5
			var za:=spring+sqrt(maxf(0,r*r-a*a))
			var zb:=spring+sqrt(maxf(0,r*r-b*b))
			var board:=PackedVector2Array([project(a,1,side),project(b,1,side),project(b,zb,side),project(a,za,side)])
			for shape in clipped(board):
				var uv:=PackedVector2Array()
				for p in shape:uv.append(Vector2(-p.y*D/HEIGHT,(p.x+r)/width))
				draw_polygon(shape,PackedColorArray([Color("bc9472").darkened(i%3*0.07)]),uv,Mat.OAK)
		for h in [23,83]:
			var band:=PackedVector2Array([project(start+1,h,side),project(start+r-1,h,side),project(start+r-1,h+5,side),project(start+1,h+5,side)])
			for face in clipped(band):draw_colored_polygon(face,Color("282420"))
			for dx in [5,19,34]:
				var rivet:=project(start+dx,h+2.5,side)
				if Geometry2D.is_point_in_polygon(rivet,opening()):draw_circle(rivet,1.3,Color("b18d59"))
		var lock:=project(-7 if side==0 else 7,51,side)
		draw_set_transform(lock,0,Vector2(1,1/D))
		draw_circle(Vector2.ZERO,4,Color("28201b"))
		draw_arc(Vector2(0,3),3,0,TAU,14,Color("c59e61"),1.5)
		draw_set_transform(Vector2.ZERO)
		var x:float=-r-11 if side==0 else r
		for i in range(5):
			Mat.cover(self,Rect2(x,-spring*(i+1)/5/D,11,spring/5/D-1),Mat.SANDSTONE,Vector2(13,38),Color("dfd1b9"))
	for i in range(17):
		var a:=PI+i*PI/17
		var b:=a+PI/17-0.012
		var outer:=r+(16 if i==8 else 12)
		var points:=PackedVector2Array()
		for v in [Vector2.from_angle(a)*r,Vector2.from_angle(b)*r,Vector2.from_angle(b)*outer,Vector2.from_angle(a)*outer]:
			points.append(Vector2(v.x,(v.y-spring)/D))
		draw_polygon(points,PackedColorArray([Color("d6c8ac").darkened(i%3*0.045)]),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),Mat.SANDSTONE)
	Mat.cover(self,Rect2(-r-12,0,width+24,5/D),Mat.SANDSTONE,Vector2(110,14),Color("d8c6ac"))
