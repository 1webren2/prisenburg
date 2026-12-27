extends StaticBody2D
signal settled
const D = preload("res://scripts/world_projection.gd").DEPTH
var fraction = 0.0:
	set(value):
		fraction = value
		queue_redraw()
var busy = false
var collider: CollisionShape2D
var castle = preload("res://assets/environment/arrival/castle.png")

func _ready():
	z_index = -5
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	collider = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(192,360)
	collider.shape = shape
	collider.position.y = 180
	add_child(collider)

func lower(animated = true):
	if fraction == 1.0 or busy: return
	if not animated:
		fraction = 1.0
		finish()
		return
	busy = true
	var tween = create_tween()
	tween.tween_property(self,"fraction",1.0,1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(finish)

func finish():
	busy = false
	collider.set_deferred("disabled",true)
	settled.emit()

func _draw():
	var angle = (1-fraction)*PI/2
	var end = 360*cos(angle)-220*sin(angle)/D
	var points = PackedVector2Array([Vector2(-96,0),Vector2(96,0),Vector2(96,end),Vector2(-96,end)])
	var source = Rect2(32,224,96,96)
	var uv = PackedVector2Array([source.position,source.position+Vector2(96,0),source.end,source.position+Vector2(0,96)])
	for i in range(4): uv[i] /= castle.get_size()
	draw_polygon(points,PackedColorArray([Color("d0bc9c")]),uv,castle)
	for x in [-88,88]:
		draw_line(Vector2(x,-180/D),Vector2(x,end),Color("a9a18d"),3)
