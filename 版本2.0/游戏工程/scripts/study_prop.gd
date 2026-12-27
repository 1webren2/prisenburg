extends StaticBody2D

var atlas = "castle"
var region = Rect2(0,0,32,32)
var art_scale = 2.0
var depth = preload("res://scripts/world_projection.gd").DEPTH
var footprint = Vector2(64,32)
var display_name = ""
var sprite: Sprite2D
var collider: CollisionShape2D
var show_footprint = false

func _ready():
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/environment/lpc/%s.png" % atlas)
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(art_scale,art_scale/depth)
	sprite.position = Vector2(-region.size.x*art_scale/2,-region.size.y*art_scale/depth)
	add_child(sprite)
	if footprint.x > 0 and footprint.y > 0:
		collider = CollisionShape2D.new()
		var rectangle = RectangleShape2D.new()
		rectangle.size = footprint
		collider.shape = rectangle
		collider.position = Vector2(0,-footprint.y/2)
		add_child(collider)

func add_detail(sheet: String,rect: Rect2,offset: Vector2,scale_factor = 2.0):
	var item = Sprite2D.new()
	item.texture = load("res://assets/environment/lpc/%s.png" % sheet)
	item.region_enabled = true
	item.region_rect = rect
	item.centered = false
	item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	item.scale = Vector2(scale_factor,scale_factor/depth)
	item.position = Vector2(offset.x,offset.y/depth)
	add_child(item)

func _draw():
	if show_footprint and footprint.x > 0:
		draw_rect(Rect2(-footprint.x/2,-footprint.y,footprint.x,footprint.y),Color(0.2,1,0.8,0.8),false,1.0)
