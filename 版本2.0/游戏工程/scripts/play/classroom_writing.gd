extends Node2D

const D = preload("res://scripts/world_projection.gd").DEPTH
const FONT = preload("res://assets/ui/fonts/NotoSansSC.ttf")
const CATEGORIES = ["家人", "老师", "仆从"]
const TITLES = ["哥哥　兄长", "小姐　老师", "先生　管家"]
var terms = 0
var wall_board = false
var order = [0,1,2]
var by_row = true

func set_terms(value: int):
	if terms == value:return
	terms = value
	queue_redraw()

func _draw():
	# Work in screen pixels and cancel the room's depth compression once.
	draw_set_transform(Vector2.ZERO,0,Vector2(1,1/D))
	if wall_board:
		draw_rect(Rect2(-64,-57,132,59),Color("434336"))
		draw_rect(Rect2(-66,-60,132,58),Color("695039"))
		draw_rect(Rect2(-64,-59,128,2),Color("ae8f65"))
		draw_rect(Rect2(-61,-55,122,48),Color("4c5148"))
		for y in [-52,-38,-24]:
			draw_line(Vector2(-59,y),Vector2(59,y),Color("55574b"))
		draw_rect(Rect2(-68,-9,136,6),Color("a78a62"))
		draw_rect(Rect2(-64,-3,128,2),Color("544332"))
		for x in [-59,58]:draw_rect(Rect2(x,-52,2,2),Color("987c58"))
		return
	draw_rect(Rect2(-30,-24,60,31),Color("3e3028"))
	draw_rect(Rect2(-29,-25,58,29),Color("9c784e"))
	draw_rect(Rect2(-26,-23,52,24),Color("594936"))
	for i in range(3):
		var y = -15+7*i
		if terms > (i*2 if by_row else i):
			draw_string(FONT,Vector2(-23,y),CATEGORIES[order[i]],HORIZONTAL_ALIGNMENT_LEFT,-1,6,Color("dbc19c"))
		if terms > (i*2+1 if by_row else i+3):
			draw_string(FONT,Vector2(-7,y),TITLES[order[i]],HORIZONTAL_ALIGNMENT_LEFT,-1,5,Color("b59b77"))
