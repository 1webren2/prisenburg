extends Node2D
# 几何量度人台，不是人物像素美术；用于先审阅年龄与体型差。
var body_height = 66
var facing = 0
var is_haier = true
var structure = true
func _draw():
	var top = 92-body_height
	var head_h = 24 if is_haier else 25
	var head_w = 22
	var shoulder_w = 18 if is_haier else 16
	var side = facing in [2,3]
	var torso_h = 22 if is_haier else 17
	var neck_y = top+head_h
	var hip_y = neck_y+torso_h
	var hair = Color("253242") if is_haier else Color("c9b18a")
	var dress = Color("424852") if is_haier else Color("7086a5")
	# 肢体按底模长度搭建；色块只提示白衬衣/灰裙与蓝披风的角色身份。
	draw_circle(Vector2(32,top+11),11,hair)
	draw_rect(Rect2(32-head_w/2,top+11,head_w,head_h-11),hair)
	if facing != 1:
		var face_w = 12 if side else 16
		var face_x = 32+(1 if facing == 2 else -1)*3 if side else 32
		draw_rect(Rect2(face_x-face_w/2,top+7,face_w,head_h-9),Color("e6c6ab"))
	var width = 11 if side else shoulder_w
	draw_rect(Rect2(32-width/2,neck_y,width,torso_h),Color("d9dedb"))
	draw_rect(Rect2(32-width/2,neck_y+5,width,torso_h-5),dress)
	if not side:
		for sign_x in [-1,1]:
			var x = 32+sign_x*(shoulder_w/2+2)
			draw_rect(Rect2(x-2,neck_y+2,4,torso_h-3),Color("d9dedb"))
	else: draw_rect(Rect2(30,neck_y+2,4,torso_h-3),Color("d9dedb"))
	for sign_x in [-1,1]:
		var x = 32+sign_x*4
		draw_rect(Rect2(x-2,hip_y,4,90-hip_y),Color("9da8b2"))
		draw_rect(Rect2(x-3,90,6,2),Color("222933"))
	if not structure:
		draw_colored_polygon(PackedVector2Array([Vector2(32-width/2,neck_y+8),Vector2(32+width/2,neck_y+8),Vector2(32+width/2+5,86),Vector2(32-width/2-5,86)]),dress)
	if structure:
		var line = Color("eac97f")
		for y in [top,neck_y,hip_y,92]: draw_line(Vector2(15,y),Vector2(49,y),line,0.5)
		draw_line(Vector2(32,top),Vector2(32,92),Color("eac97f88"),0.5)
