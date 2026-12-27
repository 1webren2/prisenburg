extends Node2D
var host
func _draw():
	if host.level==0: host.draw_exterior(self)
	else: host.draw_floor(self)
