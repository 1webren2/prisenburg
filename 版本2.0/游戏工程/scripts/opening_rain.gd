extends Control

var clock=0.0
var frozen=false
const DROP_COUNT=230

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(delta):
	if not frozen: clock+=delta
	queue_redraw()

func _draw():
	if size.x<1 or size.y<1: return
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.15,0.21,0.29,0.12))
	for i in range(DROP_COUNT):
		var layer=i%3
		var speed=190+layer*90
		var x=fposmod(i*137.0-clock*(42+layer*12),size.x+40)-20
		var y=fposmod(i*83.0+clock*speed,size.y+32)-16
		var length=5+layer*3
		draw_line(Vector2(floorf(x),floorf(y)),Vector2(floorf(x)-2,floorf(y)+length),Color(0.72,0.79,0.84,0.16+layer*0.07),1,false)
	for i in range(30):
		var t=fposmod(clock*1.4+i*0.37,1.0)
		if t>0.35: continue
		var x=fposmod(i*173.0,size.x)
		var y=size.y*0.49+fposmod(i*29.0,size.y*0.25)
		draw_rect(Rect2(floorf(x)-2,floorf(y),4,1),Color(0.72,0.80,0.83,(0.35-t)*0.55))
