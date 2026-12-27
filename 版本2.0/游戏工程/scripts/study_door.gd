extends StaticBody2D

signal settled
const WIDTH = 192.0
const HEIGHT = 192.0
const DEPTH = preload("res://scripts/world_projection.gd").DEPTH
var texture = preload("res://assets/environment/lpc/castle.png")
var collider: CollisionShape2D
var leaves: Array[CollisionPolygon2D] = []
var is_open = false
var busy = false
var animation: Tween
var show_backdrop = true
var backdrop: Polygon2D
var open_fraction = 0.0:
	set(value):
		open_fraction = value
		queue_redraw()

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	backdrop = Polygon2D.new()
	backdrop.z_index = -8
	backdrop.color = Color("111016")
	backdrop.visible = show_backdrop
	var shoulder = -HEIGHT/DEPTH+48/DEPTH
	var outline = PackedVector2Array([Vector2(-96,0),Vector2(-96,shoulder)])
	for i in range(17):
		var a = PI+PI*i/16
		outline.append(Vector2(96*cos(a),shoulder+48*sin(a)/DEPTH))
	outline.append(Vector2(96,0))
	backdrop.polygon = outline
	add_child(backdrop)
	collider = CollisionShape2D.new()
	var rectangle = RectangleShape2D.new()
	rectangle.size = Vector2(WIDTH,20)
	collider.shape = rectangle
	add_child(collider)
	for i in range(2):
		var leaf = CollisionPolygon2D.new()
		leaf.disabled = true
		add_child(leaf)
		leaves.append(leaf)

func set_open(value: bool,animated = true):
	if animation: animation.kill()
	is_open = value
	if not value: collider.set_deferred("disabled",false)
	if not animated:
		open_fraction = 1.0 if value else 0.0
		finish()
		return
	busy = true
	animation = create_tween()
	animation.tween_property(self,"open_fraction",1.0 if value else 0.0,0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	animation.tween_callback(finish)

func finish():
	busy = false
	collider.set_deferred("disabled",is_open)
	for i in range(2):
		var hinge = Vector2(-96 if i == 0 else 96,0)
		var free = free_edge(i)
		var normal = (free-hinge).orthogonal().normalized()*4
		leaves[i].set_deferred("polygon",PackedVector2Array([hinge+normal,free+normal,free-normal,hinge-normal]))
		leaves[i].set_deferred("disabled",not is_open)
	settled.emit()

func free_edge(side: int) -> Vector2:
	var angle = open_fraction*deg_to_rad(75)
	var sign_x = 1 if side == 0 else -1
	return Vector2((-96 if side == 0 else 96)+sign_x*96*cos(angle),-24*sin(angle))

func _draw():
	var height = HEIGHT/DEPTH
	# 门洞暗部单独位于人物后方，不能把走过门槛的角色涂黑。
	for side in range(2):
		var hinge = Vector2(-96 if side == 0 else 96,0)
		var free = free_edge(side)
		var points = PackedVector2Array([hinge-Vector2(0,height),free-Vector2(0,height),free,hinge]) if side == 0 else PackedVector2Array([free-Vector2(0,height),hinge-Vector2(0,height),hinge,free])
		var source = Rect2(96+side*32,416,32,64)
		var uv = PackedVector2Array([source.position,source.position+Vector2(32,0),source.end,source.position+Vector2(0,64)])
		for j in range(4): uv[j] /= texture.get_size()
		draw_polygon(points,PackedColorArray([Color.WHITE]),uv,texture)
		if open_fraction > 0.05: draw_line(free-Vector2(0,height),free,Color("a37a48"),2)
	# 门楣覆盖内收门扇顶端，保持墙面遮挡。
	draw_rect(Rect2(-160,-212/DEPTH,320,20/DEPTH),Color("d6d0b3"))
	draw_rect(Rect2(-160,-212/DEPTH,320,3/DEPTH),Color("8b7a55"))
