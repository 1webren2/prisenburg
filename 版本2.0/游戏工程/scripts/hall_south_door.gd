extends "res://scripts/arrival_authored_portal.gd"

const Plan=preload("res://scripts/hall_floor_plan.gd")
static var View := preload("res://scripts/great_hall_view.gd").new()
const Mat=preload("res://scripts/great_hall_material.gd")
const LEAF_HEIGHT=43.0

func _init():
	width=Plan.DOOR_WIDTH
	HEIGHT=Plan.DOOR_HEIGHT

func opening() -> PackedVector2Array:
	var rim:=PackedVector2Array()
	for x in [-width/2,width/2]:
		rim.append(View.at_height(Vector2(x,0),LEAF_HEIGHT))
	rim.append(Vector2(width/2,27))
	rim.append(Vector2(-width/2,27))
	return rim

func _draw():
	var half: float=width/2.0
	View.block(self,Rect2(-half,-7,width,31),0,2,Mat.SANDSTONE,Color("cec0a9"))
	for side in [-1,1]:
		var hinge:=Vector2(side*half,0)
		var tip:=hinge+Vector2(-side*(half-2)*cos(open_fraction*1.49),-sin(open_fraction*1.49)*63)
		for i in range(7):
			var left:=hinge.lerp(tip,i/7.0)
			var right:=hinge.lerp(tip,(i+1)/7.0)
			View.face(self,PackedVector2Array([View.at_height(left,LEAF_HEIGHT),View.at_height(right,LEAF_HEIGHT),right,left]),Mat.OAK,Color("b4a295").darkened((i%3)*0.08))
			draw_line(View.at_height(left,LEAF_HEIGHT),left,Color("49362a"),1.3)
		for rise in [12.0,31.0]:
			draw_line(View.at_height(hinge,rise),View.at_height(tip,rise),Color("383634"),3.0)
			for t in [0.16,0.58,0.91]:
				draw_circle(View.at_height(hinge.lerp(tip,t),rise),1.2,Color("978776"))
		draw_line(View.at_height(hinge,LEAF_HEIGHT),View.at_height(tip,LEAF_HEIGHT),Color("a58b69"),2.2)
		draw_circle(View.at_height(hinge.lerp(tip,0.80),24),2.5,Color("c5a676"))
		var x:=hinge.x-14 if side<0 else hinge.x
		View.block(self,Rect2(x,-6,14,27),0,45,Mat.ASHLAR,Color("b8ad9a"))
		View.block(self,Rect2(x-2,-8,18,31),44,49,Mat.SANDSTONE,Color("c6b8a2"))
