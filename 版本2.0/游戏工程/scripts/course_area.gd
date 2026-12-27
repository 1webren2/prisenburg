extends "res://scripts/study_area.gd"
var course_door
func _ready():
	y_sort_enabled = true
	var floor_art = load("res://scripts/course_floor.gd").new()
	floor_art.area_id = area_id
	floor_art.z_index = -10
	add_child(floor_art)
	if area_id == "classroom":
		doorway = Vector2(752,660)
		actor_bounds = Rect2(76,204,904,504)
		for rect in [Rect2(32,164,16,560),Rect2(1008,164,16,560),Rect2(32,164,992,16),Rect2(48,650,608,20),Rect2(848,650,160,20)]: wall(rect)
		add_prop("lesson_plan","教师桌 · 课程安排","castle",Rect2(88,560,48,24),Vector2(450,300),Vector2(132,68),3)
		add_prop("materials","材料柜","interior",Rect2(0,192,32,64),Vector2(144,288),Vector2(64,48),2)
		for col in range(3):
			for row in range(2):
				var key = "student_work" if col == 0 and row == 0 else "desk_%s_%s" % [col,row]
				add_prop(key,"习作桌" if key == "student_work" else "课桌","castle",Rect2(88,560,48,24),Vector2(320+col*200,440+row*120),Vector2(120,58),2.5)
	else:
		doorway = Vector2(752,360)
		actor_bounds = Rect2(76,320,904,376)
		for rect in [Rect2(32,300,16,436),Rect2(1008,300,16,436),Rect2(32,720,992,16),Rect2(48,350,112,20),Rect2(352,350,304,20),Rect2(848,350,160,20)]: wall(rect)
		course_door = Door.new()
		course_door.position = Vector2(256,360)
		add_child(course_door)
		for x in [128,384]: add_prop("course_pillar%s" % x,"教室门框","castle",Rect2(224,96,32,96),Vector2(x,370),Vector2(64,24),2)
	door = Door.new()
	door.show_backdrop = area_id != "classroom"
	door.position = doorway
	add_child(door)
	for x in [624,880]: add_prop("pillar%s" % x,"门框","castle",Rect2(224,96,32,96),Vector2(x,doorway.y+10),Vector2(64,24),2)
