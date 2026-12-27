extends StaticBody2D
var depth=0.65
const SHEET=preload("res://assets/environment/structure_sample_v8/structure_sheet.png")
var source=Rect2()
var pixel_scale=0.4
var footprint=Vector2(60,30)
var sprite: Sprite2D
var study_material: ShaderMaterial

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	sprite=Sprite2D.new();sprite.texture=SHEET;sprite.region_enabled=true;sprite.region_rect=source
	sprite.centered=false;sprite.material=study_material;add_child(sprite)
	set_projection(depth)
	if footprint.x>0:
		var body=CollisionShape2D.new();var shape=RectangleShape2D.new();shape.size=footprint
		body.shape=shape;body.position.y=-footprint.y/2;add_child(body)

func set_projection(value: float):
	depth=value
	if sprite:
		sprite.position=Vector2(-source.size.x*pixel_scale/2,-source.size.y*pixel_scale/depth)
		sprite.scale=Vector2(pixel_scale,pixel_scale/depth)
	queue_redraw()

func _draw():
	if footprint==Vector2.ZERO:
		var supports=[Rect2(50,450,78,12),Rect2(225,450,60,14),Rect2(385,477,70,16)] if source.position.x<100 else [Rect2(559,451,110,14),Rect2(862,451,115,14)]
		for support in supports:
			var left=(support.position.x-source.position.x-source.size.x/2)*pixel_scale
			var y=(support.end.y-source.end.y)*pixel_scale/depth
			for layer in range(3):
				draw_rect(Rect2(left-layer,y-2+layer,support.size.x*pixel_scale+layer*2,(4+layer*2)/depth),Color(0.10,0.12,0.10,0.12-layer*0.025))
		return
	# Broad short diffuse shadow + concentrated contact band, on the floor.
	for layer in range(3):
		var points=PackedVector2Array()
		var r=Vector2(maxf(20,footprint.x)*0.6+layer*3,maxf(10,footprint.y)*0.45+layer*2)
		for i in range(20): points.append(Vector2(6,-footprint.y*0.2+4)+Vector2(cos(i*TAU/20),sin(i*TAU/20))*r)
		draw_colored_polygon(points,Color(0.05,0.08,0.09,0.07))
	var contact=PackedVector2Array()
	for i in range(20): contact.append(Vector2(0,-1)+Vector2(cos(i*TAU/20)*footprint.x*0.42,sin(i*TAU/20)*5))
	draw_colored_polygon(contact,Color(0.08,0.10,0.08,0.25))
