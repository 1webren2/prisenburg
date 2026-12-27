extends "res://scripts/study_floor.gd"
func _draw():
	if area_id == "classroom":
		tiled_floor(Rect2(48,180,960,480),castle,Rect2(96,0,32,32))
		wallpaper(48,960,180,false)
		for rect in [Rect2(24,180,24,480),Rect2(1008,180,24,480),Rect2(48,650,608,20),Rect2(848,650,160,20)]:
			draw_rect(rect,Color("4b3431"))
			draw_rect(rect,Color("ba9c67"),false,3)
		# 黑板是布局试验中的简单几何物件，不冒充新增成品美术。
		draw_rect(Rect2(560,30,300,130),Color("514333"))
		draw_rect(Rect2(570,40,280,110),Color("283c38"))
	else:
		tiled_floor(Rect2(48,360,960,360),interior,Rect2(0,128,32,32))
		for spec in [[48,112],[352,304],[848,160]]: wallpaper(spec[0],spec[1],360,true)
		for rect in [Rect2(32,360,16,360),Rect2(1008,360,16,360),Rect2(48,720,960,12)]:
			draw_rect(rect,Color("493331"))
			draw_rect(rect,Color("b49363"),false,2)
