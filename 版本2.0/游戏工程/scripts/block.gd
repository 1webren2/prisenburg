extends StaticBody2D

var footprint = Vector2(140, 76)
var height = 70.0
var depth = 0.65
var tint = Color("57646b")
var side_view = false
var shape: CollisionShape2D

func _ready():
	shape = CollisionShape2D.new()
	var rectangle = RectangleShape2D.new()
	rectangle.size = footprint
	shape.shape = rectangle
	shape.position = Vector2(0, -footprint.y / 2)
	add_child(shape)

func set_projection(value: float, lateral: bool):
	depth = value
	side_view = lateral
	if shape:
		shape.set_deferred("disabled", lateral)
	queue_redraw()

func _draw():
	var w = footprint.x / 2
	var d = footprint.y
	var h = height / depth
	draw_rect(Rect2(-w, -h, footprint.x, h), tint.darkened(0.40))
	draw_rect(Rect2(-w, -h - d, footprint.x, d), tint)
	draw_rect(Rect2(-w, -h - d, footprint.x, d), tint.lightened(0.22), false, 1)
	draw_line(Vector2(-w,-h),Vector2(w,-h),tint.lightened(0.3),2)
	if not side_view:
		draw_rect(Rect2(-w, -d, footprint.x, d), Color(0.5, 0.85, 0.8, 0.20), false, 1)
