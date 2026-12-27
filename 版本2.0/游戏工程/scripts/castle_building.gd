extends StaticBody2D
const D=preload("res://scripts/world_projection.gd").DEPTH
var texture: Texture2D
var region: Rect2
var span=400.0
var footprint=Vector2(400,150)
var sprite: Sprite2D
func _ready():
	sprite=Sprite2D.new();sprite.texture=texture;sprite.region_enabled=true;sprite.region_rect=region;sprite.centered=false
	var factor=span/region.size.x
	sprite.position=Vector2(-span/2,-region.size.y*factor/D)
	sprite.scale=Vector2(factor,factor/D)
	var m=ShaderMaterial.new();m.shader=preload("res://assets/environment/structure_sample_v8/cutout.gdshader");sprite.material=m
	add_child(sprite)
	if footprint.x>0:
		var body=CollisionShape2D.new();var shape=RectangleShape2D.new();shape.size=footprint
		body.shape=shape;body.position.y=-footprint.y/2;add_child(body)
func _draw():
	draw_rect(Rect2(-span/2,-7,span,12),Color(0.04,0.06,0.05,0.22))
